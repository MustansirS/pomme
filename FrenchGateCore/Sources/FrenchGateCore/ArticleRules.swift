import Foundation

/// A text with some of its words picked out.
public struct MarkedText: Hashable, Sendable {
    public struct Piece: Hashable, Sendable {
        public let text: String
        public let isMarked: Bool
    }

    public let pieces: [Piece]
    public var text: String { pieces.map(\.text).joined() }

    /// - Parameter source: the words to pick out stand between stars.
    init(_ source: String) {
        pieces = source.components(separatedBy: "*").enumerated().map { Piece(text: $1, isMarked: !$0.isMultiple(of: 2)) }.filter { !$0.text.isEmpty }
    }
}

/// One reason why "de" or "à" stands alone or joins an article.
public struct ArticleRule: Identifiable, Hashable, Sendable {
    public struct Example: Hashable, Sendable {
        public let french: MarkedText
        public let english: String
    }

    public let topic: String
    public let title: String
    public let text: MarkedText
    public internal(set) var example: Example
    /// Nearly the same, but another rule is at work.
    public internal(set) var contrast: Example
    public var id: String { "\(topic)/\(title)" }

    /// The rule that decides this question, or `nil` for questions about something else.
    public static func of(_ exercise: Exercise) -> ArticleRule? { ArticleRules.byQuestion[exercise.id] }
}

/// "De" or "du", "à" or "au"?
public enum ArticleRules {
    public struct Topic: Identifiable, Hashable, Sendable {
        public let name: String
        /// The idea in short.
        public let summary: MarkedText
        public internal(set) var rules: [ArticleRule]
        public var id: String { name }
    }

    public static let topics = parsed.topics
    static let entries = parsed.entries
    fileprivate static let byQuestion = parsed.rules

    /// The answers to tap. Before a vowel there are others, so that they give nothing away.
    fileprivate static func choices(for exercise: Exercise) -> [String] {
        guard let isDe = ["Just de": true, "Just à": false][exercise.instruction.prefix { $0 != "," }],
              let next = exercise.prompt.components(separatedBy: "___ ").last?.first else { return [] }
        let isVowel = "aeiouh".contains(AnswerChecker.fold(String(next)).lowercased())
        return isDe ? (isVowel ? ["d'", "de l'", "des"] : ["de", "du", "de la", "des"]) : (isVowel ? ["à", "à l'", "aux"] : ["à", "au", "à la", "aux"])
    }

    /// See the top of the file for what its lines mean.
    private static let parsed: (topics: [Topic], entries: [Entry], rules: [String: ArticleRule]) = {
        var topics: [Topic] = [], entries: [Entry] = [], ruleTitles: [String: String] = [:], instruction = ""
        for line in TatoebaContent.lines(of: "article_rules") where !line.hasPrefix("#") {
            let fields = line.dropFirst(2).components(separatedBy: "|"), topic = topics.count - 1
            switch line.first {
            case "@":
                topics.append(Topic(name: fields[0], summary: MarkedText(fields[2]), rules: []))
                instruction = fields[1]
            case "=":
                let empty = ArticleRule.Example(french: MarkedText(""), english: "")
                topics[topic].rules.append(ArticleRule(topic: topics[topic].name, title: fields[0], text: MarkedText(fields[1]), example: empty, contrast: empty))
            case "+", "-":
                let example = ArticleRule.Example(french: MarkedText(fields[0]), english: fields[1]), rule = topics[topic].rules.count - 1
                if line.first == "+" { topics[topic].rules[rule].example = example } else { topics[topic].rules[rule].contrast = example }
            default:
                let name = topics[topic].name, id = "grammar/\(name)/\(fields[1])", accepted = Word.split(fields[3])
                ruleTitles[id] = topics[topic].rules.last!.id
                entries.append(Entry(id: id, section: .grammar, topic: name, level: ContentParser.level(fields[0]), content: .drill(Exercise(
                    id: id, instruction: instruction, prompt: fields[1], detail: fields[2], answer: fields[3], accepted: accepted,
                    answerLanguage: .french, precision: .accents))))
            }
        }
        let rules = Dictionary(uniqueKeysWithValues: topics.flatMap(\.rules).map { ($0.id, $0) })
        return (topics, entries, ruleTitles.compactMapValues { rules[$0] })
    }()
}

extension Exercise {
    /// Whether the question is about "à", "de" or nothing after a verb.
    var asksForVerbLink: Bool { prompt.contains("___") && instruction.hasPrefix("À, de") }

    /// The answers to tap instead of typing one. Usually there are none.
    public var choices: [String] { asksForVerbLink ? ["à", "de", "rien"] : ArticleRules.choices(for: self) }

    /// The whole sentence, with the word that went into the gap in the middle. Only for questions with choices.
    /// - Parameter answer: which one, if there are several right ones.
    public func completed(with answer: String? = nil) -> (before: String, link: String, after: String) {
        let parts = prompt.replacing(/\ *\([^)]*\)/, with: "").components(separatedBy: "___")
        let link = answer.flatMap { accepted.contains($0) ? $0 : nil } ?? accepted[0]
        let after = parts[1].drop { $0 == " " }
        if link == "rien" { return (parts[0], "", String(after)) }
        return (parts[0], link, link.hasSuffix("'") ? String(after) : parts[1])
    }
}

extension SessionType {
    public static var deOrDu: SessionType {
        SessionType(name: "De or du, à or au?", section: .grammar) { $0.topics = Set(ArticleRules.topics.map(\.name)) }
    }
}
