import Foundation

/// One question, ready to show and check.
public struct Exercise: Codable, Hashable, Identifiable, Sendable {
    /// How exact the answer must be, whatever the session's own rules say.
    public enum Precision: String, Codable, Sendable {
        case normal
        /// The exact form is the point, so a typo is never forgiven.
        case form
        /// As `form`, and a missing accent would make a different form ("parle" for "parlé").
        case accents
    }

    /// The same as its entry's, so progress is shared between directions.
    public let id: String
    public let instruction: String
    public let prompt: String
    /// Small text under the prompt, such as a translation.
    public var detail: String?
    /// The answer as shown to the user.
    public let answer: String
    public let accepted: [String]
    public let answerLanguage: Language
    /// Explained after answering.
    public var note: String?
    public var precision = Precision.normal
    public var isSentence = false
}

/// Something to learn. The app remembers progress for each entry by its `id`.
public struct Entry: Hashable, Identifiable, Sendable {
    public enum Content: Hashable, Sendable {
        case translation(french: [String], english: [String], isSentence: Bool)
        case drill(Exercise)
    }

    public let id: String
    public let section: Section
    /// What the user can switch on and off within a section.
    public let topic: String
    /// `nil` for the user's own words, which belong to every level.
    public let level: Level?
    public let content: Content
    public var note: String?
    /// What answering this says something about, the main one first.
    public var skills: [String]
    /// New entries take turns between strands.
    public var strand: String
    /// Shown with the question when answering in French.
    public var hint: String?

    public init(id: String, section: Section, topic: String, level: Level?, content: Content, note: String? = nil, skills: [String]? = nil, strand: String? = nil, hint: String? = nil) {
        self.id = id
        self.section = section
        self.topic = topic
        self.level = level
        self.content = content
        self.note = note
        // Grammar topics are skills in their own right; elsewhere the section makes the name clear.
        self.skills = skills ?? [section == .grammar ? topic : "\(section.title): \(topic)"]
        self.strand = strand ?? topic
        self.hint = hint
    }

    public init(word: Word, topic: String) {
        self.init(id: "word/\(word.id.uuidString)", section: .vocabulary, topic: topic, level: nil,
                  content: .translation(french: word.french, english: word.english, isSentence: false), skills: [])
    }

    public func answers(in language: Language) -> [String] {
        switch content {
        case let .translation(french, english, _): language == .french ? french : english
        case let .drill(exercise): exercise.answerLanguage == language ? exercise.accepted : []
        }
    }

    public func exercise(toFrench: Bool) -> Exercise {
        switch content {
        case let .drill(exercise):
            return exercise
        case let .translation(french, english, isSentence):
            // One version of a sentence is enough to read; a word shows all its meanings.
            func shown(_ texts: [String]) -> String { isSentence ? texts[0] : texts.joined(separator: " / ") }
            let accepted = toFrench ? (isSentence ? french : WordGender.withOthers(french)) : english
            return Exercise(
                id: id,
                instruction: toFrench ? "Translate into French" : "Translate into English",
                prompt: shown(toFrench ? english : french),
                detail: toFrench ? hint : nil,
                answer: shown(toFrench ? french : english), accepted: accepted,
                answerLanguage: toFrench ? .french : .english, note: note, isSentence: isSentence)
        }
    }
}
