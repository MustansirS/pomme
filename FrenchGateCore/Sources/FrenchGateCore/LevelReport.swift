import Foundation

/// How well questions of each level go the first time they are asked, and so how much of each level to ask next.
/// Every section is judged on its own: someone can be B1 in vocabulary and A2 in conjugations.
public struct LevelReport: Sendable {
    /// Only the latest questions of a level count, because people improve.
    static let window = 20
    /// Every level starts from this score, so a few answers cannot swing it.
    static let startingScore = 0.75, startingWeight = 4.0

    private struct Tally { let right: Int, count: Int }
    private let tallies: [Section: [Level: Tally]]
    /// The same for how the latest different questions went when they last came up, which also counts what was learned since the first time.
    private let current: [Section: [Level: Tally]]

    public init(answers: [AnswerRecord] = []) {
        // Later answers to the same question say how well it was remembered, not how hard its level is.
        let sorted = answers.sorted { $0.date < $1.date }
        tallies = Self.tallies(sorted).mapValues { $0.mapValues { Self.tally($0.suffix(Self.window)) } }
        current = Self.tallies(sorted.reversed()).mapValues { $0.mapValues { Self.tally($0.prefix(Self.window)) } }
    }

    /// Whether the first answer to each question was right, by level.
    private static func tallies(_ answers: [AnswerRecord]) -> [Section: [Level: [Bool]]] {
        var ids = Set<String>(), results: [Section: [Level: [Bool]]] = [:]
        for answer in answers where ids.insert(answer.exerciseID).inserted {
            guard let section = Catalog.section(ofExercise: answer.exerciseID), let level = Catalog.level(ofExercise: answer.exerciseID) else { continue }
            results[section, default: [:]][level, default: []].append(answer.correct)
        }
        return results
    }

    private static func tally(_ results: ArraySlice<Bool>) -> Tally { Tally(right: results.count { $0 }, count: results.count) }

    /// Whether it is time for the level above `own`. `nil` at the highest level.
    public func advice(at own: Level) -> LevelAdvice? {
        guard let next = Catalog.levels.first(where: { $0 > own }) else { return nil }
        let sections = Section.withContent.compactMap { section in
            current[section]?[own].map { LevelAdvice.Result(section: section, right: $0.right, count: $0.count) }
        }
        return LevelAdvice(level: own, next: next, sections: sections)
    }

    /// From 0 to 1.
    func score(_ section: Section, _ level: Level) -> Double {
        let tally = tallies[section]?[level] ?? Tally(right: 0, count: 0)
        return (Double(tally.right) + Self.startingScore * Self.startingWeight) / (Double(tally.count) + Self.startingWeight)
    }

    /// How many in 100 were right, for showing to the user. `nil` after too few answers.
    public func percentRight(_ section: Section, _ level: Level) -> Int? {
        guard let tally = tallies[section]?[level], tally.count >= 5 else { return nil }
        return Int((Double(tally.right) / Double(tally.count) * 100).rounded())
    }

    /// "15% A1, 30% A2, 50% B1, 5% B2"
    public func mix(_ section: Section, around own: Level) -> String {
        let shares = shares(section, around: own).filter { $0.key <= Catalog.levels.last! }, all = shares.values.reduce(0, +)
        return shares.sorted { $0.key < $1.key }.map { (level: $0.key, percent: Int(($0.value / all * 100).rounded())) }
            .filter { $0.percent > 0 }.map { "\($0.percent)% \($0.level.name)" }.joined(separator: ", ")
    }

    /// The share of new questions for each level up to the one above `own`. They add up to 1.
    /// The aim is that most answers are right, but not all: easier levels fade as they go well, and return if they don't.
    func shares(_ section: Section, around own: Level) -> [Level: Double] {
        let limits = Limits.of(section), below = Level.allCases.filter { $0 < own }
        // The nearest level matters most, each one further down half as much.
        let nearness = { (level: Level) in pow(0.5, Double(own.rawValue - level.rawValue)) }
        let all = below.map(nearness).reduce(0, +)
        let easierScore = below.isEmpty ? Self.startingScore : below.map { nearness($0) * score(section, $0) }.reduce(0, +) / all
        let ownScore = score(section, own)

        var easier = 0.0
        if !below.isEmpty {
            easier = Self.between(easierScore, (0.5, 0.6), (0.75, 0.45), (0.9, limits.leastEasier))
            // Someone who struggles at their own level needs more of the easier ones, even when those go well.
            easier = min(easier + max(0, 0.7 - ownScore), 0.7)
        }
        let harder = Self.between(min(ownScore, easierScore), (0.6, 0), (0.75, limits.usualHarder), (0.9, limits.mostHarder))

        // Of the easier levels, the ones that go badly get more.
        let need = { (level: Level) in nearness(level) * (1.1 - score(section, level)) }
        let needs = below.map(need).reduce(0, +)
        var shares = [own: 1 - easier - harder]
        for level in below { shares[level] = easier * need(level) / needs }
        if let above = Level(rawValue: own.rawValue + 1) { shares[above] = harder }
        return shares
    }

    private struct Limits {
        /// However well the easier levels go.
        let leastEasier: Double
        let usualHarder: Double, mostHarder: Double

        static func of(_ section: Section) -> Limits {
            switch section {
            // One unknown word is easy to pick up.
            case .vocabulary, .cognates: Limits(leastEasier: 0.15, usualHarder: 0.05, mostHarder: 0.15)
            // The commonest verbs are the most irregular, so knowing some of their forms says little about the others.
            case .verbs: Limits(leastEasier: 0.3, usualHarder: 0.05, mostHarder: 0.1)
            // One question can need several things not learned yet.
            case .grammar, .sentences: Limits(leastEasier: 0.15, usualHarder: 0.02, mostHarder: 0.04)
            case .nouns, .prepositions, .adverbs, .mixed: Limits(leastEasier: 0.15, usualHarder: 0.05, mostHarder: 0.1)
            }
        }
    }

    /// Goes in straight lines from point to point, and stays level beyond them.
    private static func between(_ x: Double, _ a: (x: Double, y: Double), _ b: (x: Double, y: Double), _ c: (x: Double, y: Double)) -> Double {
        let (from, to) = x < b.x ? (a, b) : (b, c)
        let way = ((x - from.x) / (to.x - from.x)).clamped(to: 0...1)
        return from.y + (to.y - from.y) * way
    }
}
