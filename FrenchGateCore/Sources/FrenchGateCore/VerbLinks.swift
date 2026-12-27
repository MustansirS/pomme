import Foundation

/// What follows a verb: "à", "de" or nothing, and what that does to its meaning.
public struct VerbLinks: Identifiable, Sendable {
    /// One way to go on after the verb.
    public struct Use: Hashable, Sendable {
        public struct Piece: Hashable, Sendable {
            public let text: String
            /// "à", "de" and the like, as opposed to the words around it.
            public let isLink: Bool
        }

        /// Such as "penser ", "à", " quelqu'un".
        public let pieces: [Piece]
        public let meaning: String
        public var text: String { pieces.map(\.text).joined() }
        var links: [String] { pieces.filter(\.isLink).map { ["d'": "de"][$0.text] ?? $0.text } }
    }

    public let infinitive: String
    public let uses: [Use]
    public let tip: String?
    public var id: String { infinitive }

    /// The linking words, each once. A dash stands for nothing, for a verb that can also do without.
    var links: [String] {
        var seen = Set<String>()
        let words = uses.flatMap(\.links).filter { seen.insert($0).inserted }
        return words.isEmpty ? [] : (uses.contains { $0.links.isEmpty } ? ["–"] : []) + words
    }

    /// To put after the verb, as in "(à / de)". `nil` when nothing ever goes in between.
    public var inBrackets: String? { links.isEmpty ? nil : "(\(links.joined(separator: " / ")))" }

    /// Whether what follows changes the meaning, or the verb takes two linking words at once.
    public var needsExplaining: Bool { uses.count > 1 || links.count > 1 }

    // MARK: Finding them

    public static let instruction = "À, de or nothing?"
    /// Shared with the same exercises among the prepositions.
    static let skill = "Prepositions: Verbs with à or de"

    /// For a verb as the app shows it. "Assister à" is found under "assister".
    public static func of(_ french: String) -> VerbLinks? {
        byInfinitive[french] ?? [" à", " de"].first(where: french.hasSuffix).flatMap { byInfinitive[String(french.dropLast($0.count))] }
    }

    /// The verb that an exercise is about. In a sentence, only one that needs explaining and is followed by one of its linking words.
    /// - Parameter answer: the right answer nearest to the user's.
    public static func of(_ exercise: Exercise, answer: String) -> VerbLinks? {
        if exercise.isTranslatedSentence { return inSentence(exercise.answerLanguage == .french ? answer : exercise.prompt) }
        let parts = exercise.id.components(separatedBy: "/")
        if parts[0] == "verb" || parts[0] == "word" { return of(parts[1]) }
        return exercise.choices.isEmpty ? nil : inSentence(exercise.answerToSay())
    }

    static func inSentence(_ french: String) -> VerbLinks? {
        let words = Spoken.words(french)
        for (index, word) in words.enumerated() {
            guard let verbs = byForm[word], index == 0 || !nounMarkers.contains(words[index - 1]) else { continue }
            guard let next = words[(index + 1)...].first(where: { !between.contains($0) }) else { continue }
            let link = contracted[next] ?? next
            if let verb = verbs.first(where: { $0.links.contains(link) }) { return verb }
        }
        return nil
    }

    private static let contracted = ["au": "à", "aux": "à", "du": "de", "d": "de"]
    /// After one of these, "demande" and "manque" are nouns.
    private static let nounMarkers: Set = ["le", "la", "l", "les", "un", "une", "des", "du", "au", "aux", "ce", "cette", "ces",
        "mon", "ma", "mes", "ton", "ta", "tes", "son", "sa", "ses", "notre", "nos", "votre", "vos", "leur", "leurs"]
    private static let between: Set = ["pas", "plus", "jamais", "souvent", "toujours", "encore", "déjà", "beaucoup", "bien", "trop", "tout", "vraiment",
        "moi", "toi", "lui", "nous", "vous", "leur"]

    private static let byForm: [String: [VerbLinks]] = {
        var result: [String: [VerbLinks]] = [:]
        for verb in all where verb.needsExplaining && !verb.infinitive.contains(where: { " '".contains($0) }) {
            let conjugated = Verb(verb.infinitive, english: [], level: .a1, usesEtre: false), participle = conjugated.pastParticiple
            for form in conjugated.allForms.union(["e", "s", "es"].map { participle + $0 }) { result[form, default: []].append(verb) }
        }
        return result
    }()

    // MARK: Reading them

    static let all = parsed.verbs
    private static let byInfinitive = Dictionary(uniqueKeysWithValues: all.map { ($0.infinitive, $0) })

    static func entries(_ kinds: Set<Verb.Kind>, level: Level) -> [Entry] {
        parsed.entries.filter { $0.entry.level! <= level && $0.verb.belongs(to: kinds) }.map(\.entry)
    }

    /// "Avoir besoin" goes with "avoir". Verbs that the app doesn't conjugate are sorted by their ending.
    private static func plainVerb(_ infinitive: String) -> Verb {
        let words = infinitive.split(separator: " ").map(String.init)
        return Verb(words[0] == "se" ? words[0] + " " + words[1] : words[0], english: [], level: .a1, usesEtre: false)
    }

    /// See the top of the file for what its lines mean.
    private static let parsed: (verbs: [VerbLinks], entries: [(verb: Verb, entry: Entry)]) = {
        var verbs: [VerbLinks] = [], entries: [(verb: Verb, entry: Entry)] = []
        for line in TatoebaContent.lines(of: "verb_links") where !line.hasPrefix("#") {
            if line.hasPrefix("! ") {
                let last = verbs.removeLast()
                verbs.append(VerbLinks(infinitive: last.infinitive, uses: last.uses, tip: String(line.dropFirst(2))))
            } else if line.hasPrefix("> ") {
                let fields = line.dropFirst(2).components(separatedBy: "|"), infinitive = verbs.last!.infinitive
                let id = "verb/\(infinitive)/link/\(fields[1])"
                entries.append((plainVerb(infinitive), Entry(
                    id: id, section: .verbs, topic: instruction, level: ContentParser.level(fields[0]),
                    content: .drill(Exercise(
                        id: id, instruction: instruction, prompt: fields[1], detail: fields[2], answer: fields[3], accepted: [fields[3]],
                        answerLanguage: .french, precision: .form)),
                    skills: [skill])))
            } else {
                let fields = line.components(separatedBy: "|")
                verbs.append(VerbLinks(infinitive: fields[0], uses: fields.dropFirst().map { field in
                    let sides = field.components(separatedBy: "=")
                    let pieces = sides[0].components(separatedBy: "*").enumerated().map { Use.Piece(text: $1, isLink: !$0.isMultiple(of: 2)) }
                    return Use(pieces: pieces.filter { !$0.text.isEmpty }, meaning: sides[1])
                }, tip: nil))
            }
        }
        return (verbs, entries)
    }()
}

extension Exercise {
    /// The answers to tap instead of typing one. Usually there are none.
    public var choices: [String] { prompt.contains("___") && instruction.hasPrefix("À, de") ? ["à", "de", "rien"] : [] }

    /// The whole sentence, with the word that went into the gap in the middle. Only for questions with choices.
    public var completed: (before: String, link: String, after: String) {
        let parts = prompt.replacing(/\ *\([^)]*\)/, with: "").components(separatedBy: "___")
        guard accepted[0] == "rien" else { return (parts[0], accepted[0], parts[1]) }
        return (parts[0], "", parts[1].trimmingCharacters(in: .whitespaces))
    }
}
