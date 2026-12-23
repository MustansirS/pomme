import Foundation

public enum Language: String, Codable, Sendable {
    case french, english
}

/// A vocabulary entry. Each side can hold several correct answers.
public struct Word: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var french: [String]
    public var english: [String]

    public init(id: UUID = UUID(), french: [String], english: [String]) {
        self.id = id
        self.french = french
        self.english = english
    }

    /// Splits each side on "/", so "car / automobile" gives two answers.
    public init(id: UUID = UUID(), french: String, english: String) {
        self.init(id: id, french: Self.split(french), english: Self.split(english))
    }

    public static func split(_ text: String) -> [String] {
        text.split(separator: "/")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    public func answers(in language: Language) -> [String] {
        language == .french ? french : english
    }
}

public enum Level: Int, Codable, CaseIterable, Comparable, Identifiable, Sendable {
    case a1 = 1, a2, b1, b2, c1, c2

    public var id: Self { self }
    public var name: String { ["A1", "A2", "B1", "B2", "C1", "C2"][rawValue - 1] }
    public init?(name: some StringProtocol) {
        guard let match = Self.allCases.first(where: { $0.name == name }) else { return nil }
        self = match
    }
    public static func < (a: Level, b: Level) -> Bool { a.rawValue < b.rawValue }
}

public enum Section: String, Codable, CaseIterable, Identifiable, Sendable {
    case vocabulary, verbs, nouns, prepositions, adverbs, cognates, grammar, sentences, mixed

    public var id: Self { self }
    public var title: String {
        self == .cognates ? "Cognates and faux amis" : rawValue.capitalized
    }
    /// Sections that hold their own exercises, rather than combining others.
    public static let withContent = allCases.filter { $0 != .mixed }
}

/// A named, saved set of session options, such as "Quick 5".
public struct SessionType: Identifiable, Codable, Hashable, Sendable {
    public enum Direction: String, Codable, CaseIterable, Sendable {
        case englishToFrench, frenchToEnglish, mixed
    }

    /// What a session leans towards when it chooses exercises.
    public enum Focus: String, Codable, CaseIterable, Identifiable, Sendable {
        case balanced, weakSpots, newMaterial, reviews
        public var id: Self { self }
        public var name: String {
            switch self {
            case .balanced: "Balanced"
            case .weakSpots: "My weak spots"
            case .newMaterial: "New material"
            case .reviews: "Reviews first"
            }
        }
        /// The share of a session kept for due reviews and for weak skills. The rest is new.
        var shares: (due: Double, weak: Double) {
            switch self {
            case .balanced: (0.5, 0.3)
            case .weakSpots: (0.2, 0.8)
            case .newMaterial: (0.2, 0.1)
            case .reviews: (1, 0)
            }
        }
    }

    public static let wordCountRange = 1...50
    public static let unlockMinutesRange = 5...120

    public var id = UUID()
    public var name: String
    public var section: Section
    public var wordCount = 10 { didSet { wordCount = wordCount.clamped(to: Self.wordCountRange) } }
    /// Used by translation exercises. Fill-in exercises have a fixed direction.
    public var direction = Direction.englishToFrench
    public var checking = CheckingRules()
    public var repeatMissedWords = true
    public var unlockMinutes = 15 { didSet { unlockMinutes = unlockMinutes.clamped(to: Self.unlockMinutesRange) } }
    /// When false this is practice only: finishing it earns no app time.
    public var unlocksApps = true
    public var focus = Focus.balanced
    /// `nil` means every topic in the section.
    public var topics: Set<String>?
    public var verbs = VerbOptions()
    /// The sections combined when `section` is `.mixed`.
    public var mixedSections = Set(Section.withContent)

    public init(name: String = "Standard", section: Section = .vocabulary, _ change: (inout SessionType) -> Void = { _ in }) {
        self.name = name
        self.section = section
        change(&self)
    }

    /// Options added in a later version of the app take their defaults, so saved sessions keep loading.
    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func read<T: Decodable>(_ key: CodingKeys, _ fallback: T) throws -> T {
            try c.decodeIfPresent(T.self, forKey: key) ?? fallback
        }
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        section = try c.decode(Section.self, forKey: .section)
        wordCount = try read(.wordCount, wordCount).clamped(to: Self.wordCountRange)
        direction = try read(.direction, direction)
        checking = try read(.checking, checking)
        repeatMissedWords = try read(.repeatMissedWords, repeatMissedWords)
        unlockMinutes = try read(.unlockMinutes, unlockMinutes).clamped(to: Self.unlockMinutesRange)
        unlocksApps = try read(.unlocksApps, unlocksApps)
        focus = try read(.focus, focus)
        topics = try c.decodeIfPresent(Set<String>.self, forKey: .topics)
        verbs = try read(.verbs, verbs)
        mixedSections = try read(.mixedSections, mixedSections)
    }
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
