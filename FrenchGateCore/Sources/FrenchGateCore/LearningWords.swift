import Foundation

/// The words the user is still learning: said not to be known, or met in an exercise, and neither known nor learned since.
public enum LearningWords {
    static let id = UUID(uuidString: "5D0C1F7A-93B2-4E58-A6C4-2B7E81D3F046")!

    /// Practice of these words only.
    /// - Parameter level: whose words to ask; `nil` means every level.
    public static func type(level: Level?) -> SessionType {
        SessionType(name: "Words you're learning") {
            $0.id = id
            $0.direction = .mixed
            $0.unlocksApps = false
            $0.topics = level.map { [$0.name] }
        }
    }

    /// The latest first.
    public static func list(level: Level? = nil, marks: [String: WordMark], records: [String: ReviewRecord]) -> [Entry] {
        let latest = { (id: String) in max(marks[id]?.date ?? .distantPast, records[id]?.lastSeen ?? .distantPast) }
        return Catalog.wordsToSort.filter { word in
            (marks[word.id] != nil || records[word.id] != nil) && marks[word.id]?.isKnown != true && records[word.id]?.isLearned != true
                && (level == nil || word.level ?? .a1 == level)
        }
        .map { (word: $0, date: latest($0.id)) }.sorted { ($0.date, $0.word.id) > ($1.date, $1.word.id) }.map(\.word)
    }

    /// Those not practised for longest come first, so that every word gets its turn.
    public static func entries(
        for type: SessionType, marks: [String: WordMark], records: [String: ReviewRecord], using generator: inout some RandomNumberGenerator
    ) -> [Entry] {
        list(level: type.topics?.first.flatMap(Level.init(name:)), marks: marks, records: records)
            .map { (word: $0, date: records[$0.id]?.lastSeen ?? .distantPast) }.sorted { ($0.date, $0.word.id) < ($1.date, $1.word.id) }
            .prefix(type.wordCount).map(\.word).shuffled(using: &generator)
    }
}

extension SessionType {
    public var practisesLearningWords: Bool { id == LearningWords.id }
}
