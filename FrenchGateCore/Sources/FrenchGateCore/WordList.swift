import Foundation

public enum Gender: Sendable { case masculine, feminine, both }

/// What a list needs to know about a word besides its meaning.
public struct WordFacts: Sendable {
    /// What the word is about, such as "Food and drink". The main one comes first.
    public let topics: [String]
    /// Only nouns have one. A plural has the gender of its singular.
    public let gender: Gender?
    /// Only for a word taught in the plural, whether or not the app teaches the singular too.
    let singular: String?
}

extension Entry {
    /// `nil` for the user's own words.
    public var facts: WordFacts? { WordList.facts[answers(in: .french)[0]] }
}

/// Puts words in order and in groups.
public enum WordList {
    public enum Order: String, CaseIterable, Sendable {
        case newest = "Newest first", alphabetical = "A to Z"
    }
    public enum Grouping: String, CaseIterable, Sendable {
        case none = "Not grouped", gender = "By gender", topic = "By topic"
    }

    public struct Group: Identifiable, Sendable {
        /// Empty if the words aren't grouped.
        public let title: String
        public let words: [Entry]
        public var id: String { title }
    }

    /// - Parameter words: newest first.
    public static func arrange(_ words: [Entry], order: Order, by grouping: Grouping) -> [Group] {
        let sorted = pluralsBesideSingulars(order == .newest ? words : words.map { ($0, sortKey($0)) }.sorted { $0.1.lexicographicallyPrecedes($1.1) }.map { $0.0 })
        // A word with several topics stands under each of them.
        let placed = sorted.flatMap { word in titles(of: word, by: grouping).map { (title: $0, word: word) } }
        let groups = Dictionary(grouping: placed) { $0.title }
        let inOrder = switch grouping {
        case .none: [""]
        case .gender: ["Masculine nouns", "Feminine nouns", "Nouns that can be both", "Other words"]
        case .topic: topics + [ownWords]
        }
        return inOrder.compactMap { title in groups[title].map { found in Group(title: title, words: found.map { $0.word }) } }
    }

    private static func titles(of word: Entry, by grouping: Grouping) -> [String] {
        switch grouping {
        case .none: [""]
        case .topic: word.facts?.topics ?? [ownWords]
        case .gender:
            switch word.facts?.gender {
            case .masculine: ["Masculine nouns"]
            case .feminine: ["Feminine nouns"]
            case .both: ["Nouns that can be both"]
            case nil: ["Other words"]
            }
        }
    }

    private static let ownWords = "Your own words"

    private static func pluralsBesideSingulars(_ words: [Entry]) -> [Entry] {
        let present = Set(words.map { $0.answers(in: .french)[0] })
        let plurals = Dictionary(grouping: words.filter { $0.facts?.singular.map(present.contains) ?? false }) { $0.facts!.singular! }
        guard !plurals.isEmpty else { return words }
        let moved = Set(plurals.values.joined().map(\.id))
        return words.filter { !moved.contains($0.id) }.flatMap { [$0] + (plurals[$0.answers(in: .french)[0]] ?? []) }
    }

    /// As in a dictionary: accents, articles and the "se" of reflexive verbs don't count, and a plural is found under its singular.
    static func sortKey(_ word: Entry) -> [String] {
        let french = word.answers(in: .french)[0]
        let plain = AnswerChecker.fold(word.facts?.singular ?? french).lowercased().replacingOccurrences(of: "œ", with: "oe")
        let start = ["l'", "s'", "le ", "la ", "les ", "un ", "une ", "se "].first(where: plain.hasPrefix) ?? ""
        return [String(plain.dropFirst(start.count)), word.facts?.singular == nil ? "0" : "1", french]
    }

    /// Every topic in alphabetical order.
    public static let topics = Set(facts.values.flatMap(\.topics)).sorted()

    /// By the word as it is shown. Each line: `French|topic;topic|gender|singular`.
    static let facts: [String: WordFacts] = Dictionary(TatoebaContent.lines(of: "words").filter { !$0.hasPrefix("#") }.map { line in
        let fields = line.components(separatedBy: "|")
        let gender: Gender? = fields.count > 2 ? ["m": .masculine, "f": .feminine, "mf": .both][fields[2]] : nil
        return (fields[0], WordFacts(topics: fields[1].components(separatedBy: ";"), gender: gender, singular: fields.count > 3 ? fields[3] : nil))
    }, uniquingKeysWith: { first, _ in first })
}
