import Foundation

/// The kinds of word one can sort, for choosing what to be tested on.
public enum WordKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case nouns, verbs, adjectives, other

    public var id: Self { self }
    public var name: String { rawValue.capitalized }
}

extension Entry {
    public var wordKind: WordKind {
        let french = answers(in: .french)[0], words = french.split(separator: " ")
        // An expression such as "l'échapper belle" only looks like a noun.
        if let facts { if facts.gender != nil { return .nouns } }
        else if section == .nouns || french.hasPrefix("l'") || words.count > 1 && ["le", "la", "les", "un", "une", "des"].contains(words[0]) { return .nouns }
        if section == .verbs || answers(in: .english)[0].hasPrefix("to ") { return .verbs }
        let isAdjective = Self.adjectiveTopics.contains(topic) && (words.count == 1 || Self.longAdjectives.contains(french)) && !Self.notAdjectives.contains(french)
        return isAdjective ? .adjectives : .other
    }

    /// Topics whose single words are adjectives, once nouns and verbs are taken out, except for a few.
    private static let adjectiveTopics: Set = [
        "Describing things", "Clothes and shopping", "Feelings", "Environment", "Relationships and character", "Ideas and arguments",
        "Shades of meaning", "Body and health",
    ]
    private static let longAdjectives: Set = ["bon marché", "bien élevé"]
    private static let notAdjectives: Set = ["davantage", "néanmoins", "d'emblée", "nonobstant"]
}

/// A test of words the user has marked as known. Each is asked once, and a miss takes the mark away.
public enum KnownWordTest {
    static let id = UUID(uuidString: "0E9B3C52-61D4-4C0B-8E5E-7A4C2F6D1B90")!

    /// - Parameters:
    ///   - kinds: which kinds to ask; empty means all of them.
    ///   - levels: words of which levels to ask; empty means all of them.
    ///   - topic: what the words are about; `nil` means anything.
    public static func type(kinds: Set<WordKind>, levels: Set<Level> = [], topic: String? = nil, count: Int, direction: SessionType.Direction) -> SessionType {
        SessionType(name: "Words you know") {
            $0.id = id
            $0.wordCount = count
            $0.direction = direction
            $0.repeatMissedWords = false
            $0.unlocksApps = false
            let chosen = Set(kinds.map(\.rawValue) + levels.map(\.name) + [topic].compactMap { $0 })
            $0.topics = chosen.isEmpty ? nil : chosen
        }
    }

    /// Whether a word is of the chosen kinds, levels and topic.
    public static func asks(_ word: Entry, in type: SessionType) -> Bool {
        let chosen = type.topics ?? [], kinds = chosen.intersection(WordKind.allCases.map(\.rawValue))
        let levels = chosen.intersection(Level.allCases.map(\.name)), topics = chosen.subtracting(kinds).subtracting(levels)
        return (kinds.isEmpty || kinds.contains(word.wordKind.rawValue)) && (levels.isEmpty || levels.contains((word.level ?? .a1).name))
            && (topics.isEmpty || !topics.isDisjoint(with: word.facts?.topics ?? []))
    }

    /// The words that have gone longest without a question come first, so that tests work through all of them.
    public static func entries(for type: SessionType, marks: [String: WordMark], using generator: inout some RandomNumberGenerator) -> [Entry] {
        inOrder(for: type, marks: marks).prefix(type.wordCount).shuffled(using: &generator)
    }

    /// Every known word of the chosen kinds, levels and topic, the one longest without a question first.
    public static func inOrder(for type: SessionType, marks: [String: WordMark]) -> [Entry] {
        marks.filter(\.value.isKnown).sorted { ($0.value.checkDue, $0.key) < ($1.value.checkDue, $1.key) }
            .compactMap { Catalog.wordToKnow($0.key) }
            .filter { asks($0, in: type) }
    }
}

extension SessionType {
    public var testsKnownWords: Bool { id == KnownWordTest.id }
}
