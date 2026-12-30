import Foundation

/// Everything the app can ask, before progress is taken into account.
public enum Catalog {
    /// The highest level with content of its own in every section.
    public static let levels: [Level] = [.a1, .a2, .b1, .b2, .c1]

    /// What a session can draw on.
    /// - Parameters:
    ///   - ownWords: words from the user's own lists; they belong to Vocabulary.
    ///   - looksAhead: also what the next level adds, for the rare harder question. Verbs keep the tenses of `level`.
    public static func entries(for type: SessionType, level: Level, ownWords: [Entry] = [], looksAhead: Bool = false) -> [Entry] {
        let limit = looksAhead ? levels.first { $0 > level } ?? level : level
        if type.section == .mixed {
            return Section.withContent.filter(type.mixedSections.contains).flatMap {
                entries(in: $0, verbs: type.verbs, level: level, limit: limit, ownWords: ownWords)
            }
        }
        let all = entries(in: type.section, verbs: type.verbs, level: level, limit: limit, ownWords: ownWords)
        // Verbs have their own, finer controls.
        guard type.section != .verbs, let topics = type.topics else { return all }
        return all.filter { topics.contains($0.topic) }
    }

    /// Topics with something to offer at this level, in a sensible order.
    public static func topics(in section: Section, level: Level) -> [String] {
        var seen = Set<String>()
        return builtIn(section).filter { $0.level ?? .a1 <= level }.map(\.topic).filter { seen.insert($0).inserted }
    }

    private static func entries(in section: Section, verbs: VerbOptions, level: Level, limit: Level, ownWords: [Entry]) -> [Entry] {
        if section == .verbs { return VerbCatalog.entries(verbs, level: level, limit: limit) }
        return builtIn(section).filter { $0.level ?? .a1 <= limit } + (section == .vocabulary ? ownWords : [])
    }

    static func builtIn(_ section: Section) -> [Entry] {
        switch section {
        case .vocabulary: VocabularyContent.entries
        case .nouns: NounContent.entries
        case .prepositions: PrepositionContent.entries
        case .adverbs: AdverbContent.entries
        case .cognates: CognateContent.entries
        case .grammar: GrammarContent.entries + ArticleRules.entries
        case .sentences: SentenceContent.entries
        case .verbs, .mixed: []
        }
    }

    /// The skills behind any built-in exercise, whatever the current level or options.
    static func skills(forExercise id: String) -> [String] {
        id.hasPrefix("verb/") ? VerbCatalog.skills(forExercise: id) : skillsByID[id] ?? []
    }

    private static let skillsByID = Dictionary(
        Section.withContent.flatMap(builtIn).map { ($0.id, $0.skills) }, uniquingKeysWith: { first, _ in first })

    /// Where a built-in exercise comes from. A word taught in two sections belongs to the first.
    public static func section(ofExercise id: String) -> Section? {
        id.hasPrefix("verb/") ? .verbs : sectionByID[id]
    }

    /// How hard a built-in exercise is. See `EntrySelector.difficulty`.
    public static func level(ofExercise id: String) -> Level? {
        if id.contains("/link/") { return VerbLinks.level(ofExercise: id) }
        return id.hasPrefix("verb/") ? VerbCatalog.verb(ofExercise: id)?.level : levelByID[id]
    }

    private static let levelByID = Dictionary(
        Section.withContent.flatMap(builtIn).map { ($0.id, $0.level ?? .a1) }, uniquingKeysWith: { first, _ in first })

    private static let sectionByID = Dictionary(
        Section.withContent.flatMap(builtIn).map { ($0.id, $0.section) }, uniquingKeysWith: { first, _ in first })

    /// Only for words taught in Cognates and faux amis, even if another section has them too.
    public static func cognateKind(ofExercise id: String) -> CognateKind? { cognateKinds[id] }

    private static let cognateKinds = Dictionary(
        CognateContent.entries.map { ($0.id, $0.topic == CognateContent.falseFriendTopic ? CognateKind.falseFriend : .cognate) },
        uniquingKeysWith: { first, _ in first })

    /// The words that the widget shows, each once.
    public static let wordsToKnow: [Entry] = {
        var ids = Set<String>()
        return (VocabularyContent.entries + NounContent.entries).filter {
            if case .translation = $0.content { ids.insert($0.id).inserted } else { false }
        }
    }()

    /// What the word sort shows: the same words, and verbs by their infinitive.
    public static let wordsToSort: [Entry] = {
        let taught = Set(wordsToKnow.flatMap { $0.answers(in: .french) })
        return wordsToKnow + VerbCatalog.verbs.filter { !taught.contains($0.infinitive) }.map(VerbCatalog.infinitive)
    }()

    public static func wordToKnow(_ id: String) -> Entry? { wordsByID[id] }

    private static let wordsByID = Dictionary(wordsToSort.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

    /// Every word on its own, so that a forgiven typo never spells a different one.
    public static let words: [Entry] = [Section.vocabulary, .nouns, .cognates, .adverbs].flatMap(builtIn).filter {
        if case .translation = $0.content { true } else { false }
    } + VerbCatalog.verbs.map(VerbCatalog.infinitive)
}
