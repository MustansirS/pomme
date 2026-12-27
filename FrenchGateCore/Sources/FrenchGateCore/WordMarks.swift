import Foundation

/// What the user says about a word, kept apart from what practice shows.
public struct WordMark: Codable, Hashable, Sendable {
    static let firstCheck: TimeInterval = 14 * 86_400, laterChecks: TimeInterval = 60 * 86_400

    /// `false` means the user said they don't know it.
    public let isKnown: Bool
    public let date: Date
    /// When a known word may come back as a check question.
    public private(set) var checkDue: Date
    /// Whether the mark comes from practice or from going through the known words, rather than from sorting.
    public let fromPractice: Bool

    public init(isKnown: Bool, date: Date, checkDue: Date? = nil, fromPractice: Bool = false) {
        self.isKnown = isKnown
        self.date = date
        self.fromPractice = fromPractice
        self.checkDue = checkDue ?? date + Self.firstCheck
    }

    /// The mark after an exercise was asked in a session. `correct` means right on the first try: that makes a word known.
    /// A miss removes a "known" mark.
    /// - Parameter isWord: whether the exercise asks for a single word. Nothing else can become known.
    public static func updated(_ old: WordMark?, isWord: Bool, correct: Bool, at now: Date) -> WordMark? {
        guard var mark = old, mark.isKnown else { return isWord && correct ? WordMark(isKnown: true, date: now, fromPractice: true) : old }
        guard correct else { return nil }
        mark.checkDue = now + laterChecks
        return mark
    }

    /// The mark after the user looked at a known word again and said whether they still remember it.
    /// Forgetting one doesn't make the word sort easier.
    public static func recalled(_ old: WordMark?, remembers: Bool, at now: Date) -> WordMark? {
        remembers ? updated(old, isWord: true, correct: true, at: now) : WordMark(isKnown: false, date: now, fromPractice: true)
    }
}

/// Offers words to sort into known and not known.
public enum WordSorter {
    /// How many answers at a level decide whether it is too easy, and how many of them count as most or few.
    static let window = 8, most = 6, few = 2

    /// The level to show now: the user's own, then harder while they know most words, and back down if they know few.
    /// Words known from practice don't count: the ones missed there leave no mark, so it would only ever go up.
    public static func level(from start: Level, marks: [String: WordMark]) -> Level {
        let answers = marks.filter { !$0.value.fromPractice }.compactMap { id, mark in Catalog.wordToKnow(id)?.level.map { (level: $0, id: id, mark: mark) } }
            .sorted { ($0.mark.date, $0.id) < ($1.mark.date, $1.id) }
        let top = Catalog.levels.last!
        var level = min(start, top), recent: [Bool] = []
        for answer in answers where answer.level == level {
            recent = (recent + [answer.mark.isKnown]).suffix(window)
            guard recent.count == window else { continue }
            let known = recent.filter { $0 }.count
            if known >= most, level < top {
                level = Level(rawValue: level.rawValue + 1)!
                recent = []
            } else if known <= few, level > start {
                level = Level(rawValue: level.rawValue - 1)!
                recent = []
            }
        }
        return level
    }

    /// A word not yet sorted or practised. Every second one comes from the easier levels, while they last.
    /// When a level runs out, harder words come first, then easier ones.
    public static func next(
        level: Level, marks: [String: WordMark], records: [String: ReviewRecord], using generator: inout some RandomNumberGenerator
    ) -> Entry? {
        let left = Dictionary(grouping: Catalog.wordsToSort.filter { marks[$0.id] == nil && records[$0.id] == nil }) { $0.level ?? .a1 }
        let easier = left.filter { $0.key < level }.values.joined()
        if !marks.count.isMultiple(of: 2), let word = Array(easier).randomElement(using: &generator) { return word }
        let order = left.keys.filter { $0 >= level }.sorted() + left.keys.filter { $0 < level }.sorted(by: >)
        return order.first.flatMap { left[$0]?.randomElement(using: &generator) }
    }

    /// The words of one level not yet sorted or practised, for a user who chose that level.
    public static func unsorted(at level: Level, marks: [String: WordMark], records: [String: ReviewRecord]) -> [Entry] {
        Catalog.wordsToSort.filter { $0.level ?? .a1 == level && marks[$0.id] == nil && records[$0.id] == nil }
    }

    /// Why a level has nothing left to sort. Only someone who knows all its words is told so.
    public static func finishedNote(for level: Level, marks: [String: WordMark], records: [String: ReviewRecord]) -> String {
        let toLearn = LearningWords.list(level: level, marks: marks, records: records).count
        return toLearn == 0
            ? "You already know all the words in our word bank that you should probably know at this level."
            : "You've sorted all the \(level.name) words in our word bank. You are still learning \(toLearn) of them."
    }
}
