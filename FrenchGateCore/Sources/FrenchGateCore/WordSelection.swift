import Foundation

/// What the app remembers about one word. No record means the word is new.
public struct ReviewRecord: Codable, Hashable, Sendable {
    /// Days until the next review after reaching each step. A miss returns to step 0.
    static let intervalsInDays: [Double] = [0, 1, 3, 7, 14, 30, 60]
    static let retryDelay: TimeInterval = 10 * 60
    static let learnedStep = 3

    public private(set) var step: Int
    public private(set) var due: Date
    public private(set) var lastSeen: Date

    public init(step: Int, due: Date, lastSeen: Date) {
        self.step = step.clamped(to: 0...(Self.intervalsInDays.count - 1))
        self.due = due
        self.lastSeen = lastSeen
    }

    public var isLearned: Bool { step >= Self.learnedStep }

    /// The record after a session. `correct` means right on the first try.
    public static func updated(_ old: ReviewRecord?, correct: Bool, at now: Date) -> ReviewRecord {
        guard correct else {
            return ReviewRecord(step: 0, due: now + retryDelay, lastSeen: now)
        }
        // Seen early to fill a session: that is no evidence of longer memory, so keep the schedule.
        if let old, old.due > now {
            return ReviewRecord(step: old.step, due: old.due, lastSeen: now)
        }
        let step = min((old?.step ?? 0) + 1, intervalsInDays.count - 1)
        return ReviewRecord(step: step, due: now + intervalsInDays[step] * 86_400, lastSeen: now)
    }
}

/// Where everything practised so far stands, for showing to the user.
public struct LearningProgress: Hashable, Sendable {
    /// Missed last time.
    public private(set) var toRetry = 0
    /// Right at least once since the last miss, but not yet often enough to be learned.
    public private(set) var onTheWay = 0
    public private(set) var learned = 0
    /// Ready to be asked again now.
    public private(set) var due = 0

    public var practised: Int { toRetry + onTheWay + learned }

    /// - Parameter known: how many more were practised and are now words the user knows. They count as learned and are never due.
    public init(records: some Sequence<ReviewRecord> = [ReviewRecord](), known: Int = 0, now: Date = Date()) {
        learned = known
        for record in records {
            if record.isLearned { learned += 1 } else if record.step > 0 { onTheWay += 1 } else { toRetry += 1 }
            if record.due <= now { due += 1 }
        }
    }
}

public enum EntrySelector {
    /// Shares the session between due reviews, weak skills and new material, as `focus` says.
    /// If one of them runs short, the others fill its places, then the least recently seen.
    /// Words the user marked as known stay out, except for one check question now and then,
    /// or when nothing else is left.
    /// The chosen entries come back in random order. A small pool gives a shorter session.
    /// - Parameter level: the user's own. New material is a mix around it.
    /// - Parameter levels: how well each level goes, which decides the mix. It also limits what is above the user's level, reviews included.
    public static func select(
        _ count: Int,
        from entries: [Entry],
        level: Level = .c2,
        levels: LevelReport = LevelReport(),
        records: [String: ReviewRecord],
        skills: SkillReport = SkillReport(),
        focus: SessionType.Focus = .balanced,
        marks: [String: WordMark] = [:],
        now: Date,
        using generator: inout some RandomNumberGenerator
    ) -> [Entry] {
        var ids = Set<String>()
        let everything = entries.filter { ids.insert($0.id).inserted }
        let known = everything.filter { marks[$0.id]?.isKnown == true }.sorted { marks[$0.id]!.checkDue < marks[$1.id]!.checkDue }
        let pool = everything.filter { marks[$0.id]?.isKnown != true }
        let checks = known.filter { marks[$0.id]!.checkDue <= now }

        let seen = pool.compactMap { entry in records[entry.id].map { (entry: entry, record: $0) } }
        let due = seen.filter { $0.record.due <= now }.sorted { $0.record.due < $1.record.due }.map(\.entry)
        let early = seen.filter { $0.record.due > now }.sorted { $0.record.lastSeen < $1.record.lastSeen }.map(\.entry)
        let unseen = pool.filter { records[$0.id] == nil }

        // Weak skills take turns, weakest first. Fresh examples come before ones already seen.
        let weakSkills = skills.skills(.weak).map(\.skill)
        let weak = weakSkills.isEmpty ? [] : roundRobin(weakSkills.map { skill in
            inOrder(unseen.filter { $0.skills.contains(skill) }, level, levels, using: &generator) + early.filter { $0.skills.contains(skill) }
        })
        // What is already strong can wait: its reviews keep it alive.
        let isStrong = { (entry: Entry) in entry.skills.first.map { skills.standing($0) == .strong } ?? false }
        let new = inOrder(unseen.filter { !isStrong($0) }, level, levels, using: &generator) + inOrder(unseen.filter(isStrong), level, levels, using: &generator)

        // What the user said they don't know, the longest waiting first.
        let asked = unseen.filter { marks[$0.id] != nil }.sorted { marks[$0.id]!.date < marks[$1.id]!.date }

        let count = max(0, count)
        var chosen: [Entry] = [], taken = Set<String>()
        let share = Level(rawValue: level.rawValue + 1).map { above in Set(pool.map(\.section)).map { levels.shares($0, around: level)[above] ?? 0 }.max() ?? 0 } ?? 0
        var harder = Int((Double(count) * share).rounded(.up))
        func take(_ limit: Int, from source: [Entry]) {
            var left = min(limit, count - chosen.count)
            for entry in source where left > 0 && !taken.contains(entry.id) {
                if difficulty(entry) > level {
                    guard harder > 0 else { continue }
                    harder -= 1
                }
                taken.insert(entry.id)
                chosen.append(entry)
                left -= 1
            }
        }
        let dueShare = Int((Double(count) * focus.shares.due).rounded(.up))
        let weakShare = Int((Double(count) * focus.shares.weak).rounded(.up))
        take(1, from: checks)
        take(dueShare, from: due)
        take(weakShare, from: weak)
        // Up to half of what reviews and weak skills leave.
        take((count - chosen.count + 1) / 2, from: asked)
        take(count - dueShare - weakShare, from: new)
        for source in [due, weak, new, early, known] { take(count, from: source) }
        return chosen.shuffled(using: &generator)
    }

    /// A verb counts by its own level, even in a harder tense: "que j'aie" is still practice of "avoir".
    /// What follows a verb has a level of its own: "tenir" is easy, "tenir à" less so.
    /// The user's own words have no level and always fit.
    static func difficulty(_ entry: Entry) -> Level {
        let verb = entry.id.contains("/link/") ? nil : VerbCatalog.verb(ofExercise: entry.id)
        return verb?.level ?? entry.level ?? .a1
    }

    /// A mix of levels, taking turns between sections and strands,
    /// so 5,000 conjugations cannot crowd out 80 participles.
    private static func inOrder(_ entries: [Entry], _ level: Level, _ report: LevelReport, using generator: inout some RandomNumberGenerator) -> [Entry] {
        let sections = Dictionary(grouping: entries, by: \.section).values.map { section in
            let shares = report.shares(section[0].section, around: level)
            // The essential verbs have a share of their own, because every level brings new tenses of them.
            let essential = section.filter(VerbCatalog.isEssential), other = section.filter { !VerbCatalog.isEssential($0) }
            var parts = Dictionary(grouping: other) { $0.level == nil ? level : difficulty($0) }.sorted { $0.key < $1.key }.map { part in
                // A level with no share still comes last, for when nothing else is left.
                (share: max(shares[part.key] ?? 0, 1e-9), entries: inTurns(part.value, using: &generator))
            }
            if parts.isEmpty { return inTurns(essential, using: &generator) }
            if !essential.isEmpty {
                parts.append((parts.reduce(0) { $0 + $1.share } * VerbCatalog.essentialShare, inTurns(essential, using: &generator)))
            }
            return mixed(parts, using: &generator)
        }
        return takeTurns(sections, using: &generator)
    }

    /// In random order, but with every strand in turn.
    private static func inTurns(_ entries: [Entry], using generator: inout some RandomNumberGenerator) -> [Entry] {
        takeTurns(Dictionary(grouping: entries, by: \.strand).values.map { shuffled($0, using: &generator) }, using: &generator)
    }

    /// Draws each next one from a part picked by its share.
    private static func mixed(_ parts: [(share: Double, entries: [Entry])], using generator: inout some RandomNumberGenerator) -> [Entry] {
        var left = parts.map { (weight: $0.share, entries: $0.entries[...]) }
        var result: [Entry] = []
        while !left.isEmpty {
            var place = Double.random(in: 0..<left.reduce(0) { $0 + $1.weight }, using: &generator)
            let index = left.firstIndex { part in
                place -= part.weight
                return place < 0
            } ?? left.count - 1
            result.append(left[index].entries.removeFirst())
            if left[index].entries.isEmpty { left.remove(at: index) }
        }
        return result
    }

    /// In random order, with the most useful verbs more often near the front.
    private static func shuffled(_ entries: [Entry], using generator: inout some RandomNumberGenerator) -> [Entry] {
        guard entries.first?.section == .verbs else { return entries.shuffled(using: &generator) }
        return entries.map { entry in
            let weight = VerbCatalog.verb(ofExercise: entry.id).map(VerbCatalog.weight) ?? 1
            return (entry, -log(Double.random(in: 0..<1, using: &generator)) / weight)
        }.sorted { $0.1 < $1.1 }.map { $0.0 }
    }

    private static func takeTurns(_ groups: [[Entry]], using generator: inout some RandomNumberGenerator) -> [Entry] {
        roundRobin(groups.shuffled(using: &generator))
    }

    private static func roundRobin(_ groups: [[Entry]]) -> [Entry] {
        (0..<(groups.map(\.count).max() ?? 0)).flatMap { turn in
            groups.compactMap { turn < $0.count ? $0[turn] : nil }
        }
    }
}
