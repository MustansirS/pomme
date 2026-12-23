import Foundation

/// A French sentence cut into pieces that can be moved: "N'aimes-tu pas ?" is `n' aimes -tu pas ?`.
struct SentenceTokens: Hashable {
    var words: [String]

    private static let subjects = ["je", "tu", "il", "elle", "on", "nous", "vous", "ils", "elles", "ce"]
    private static let whole: Set<String> = ["aujourd'hui", "quelqu'un", "quelqu'une", "presqu'île"]

    init(words: [String]) { self.words = words }

    init(_ text: String) {
        words = []
        let plain = text.replacing("\u{2019}", with: "'")
        for chunk in plain.split(separator: " ").map(String.init) {
            var rest = chunk
            var ending: [String] = []
            while let last = rest.last, ".,?!;:…".contains(last), rest.count > 1 {
                ending.insert(String(last), at: 0)
                rest.removeLast()
            }
            words += Self.pieces(rest) + ending
        }
        // The first word only has a capital because it comes first, unless it is a name.
        if let first = words.first, Self.isGrammarWord(first.lowercased()) || (words.count > 1 && words[1].hasPrefix("-")) { words[0] = first.lowercased() }
    }

    private static func pieces(_ chunk: String) -> [String] {
        var result: [String] = []
        var rest = Substring(chunk)
        while !whole.contains(rest.lowercased()), let mark = rest.firstIndex(of: "'"), rest.index(after: mark) < rest.endIndex {
            result.append(String(rest[...mark]))
            rest = rest[rest.index(after: mark)...]
        }
        // Only a subject placed after its verb is cut off; "grand-mère" and "donne-moi" stay whole.
        for subject in subjects where rest.lowercased().hasSuffix("-\(subject)") {
            let verb = rest.dropLast(subject.count + 1)
            return result + [String(verb.hasSuffix("-t") ? verb.dropLast(2) : verb), "-\(subject)"]
        }
        return result + [String(rest)]
    }

    /// Words that are never names, so they lose their capital away from the start.
    static func isGrammarWord(_ word: String) -> Bool {
        grammarWords.contains(word) || word.hasSuffix("'")
    }
    private static let grammarWords = Set("""
        je tu il elle on nous vous ils elles ce ça cela ceci le la les un une des du de ne me te se lui leur y en est
        mon ma mes ton ta tes son sa ses notre nos votre vos leurs cet cette ces
        où quand comment pourquoi combien que quel quelle quels quelles qui à avec pour depuis dans sur chez
        hier demain aujourd'hui maintenant personne rien tout tous toutes si il
        chaque quelque quelques quelqu'un quelqu'une plusieurs certains certaines même parce lorsque puisque peut-être
        """.split(whereSeparator: \.isWhitespace).map(String.init))

    static func startsWithVowel(_ word: String) -> Bool {
        let folded = AnswerChecker.fold(word).lowercased()
        guard let first = folded.first else { return false }
        if first == "h" { return !["hai", "hau", "hur", "heu", "hon", "hor", "hon", "huit", "hero", "hollan", "hongr", "hamster", "handicap", "haricot", "hasard"].contains(where: folded.hasPrefix) || folded.hasPrefix("heure") }
        if first == "y" { return folded == "y" }
        if folded.hasPrefix("oui") || folded.hasPrefix("onz") { return false }
        return "aeiouœ".contains(first)
    }

    private static let shortened = ["je": "j'", "me": "m'", "te": "t'", "se": "s'", "ne": "n'", "le": "l'", "la": "l'", "de": "d'",
                                    "que": "qu'", "lorsque": "lorsqu'", "puisque": "puisqu'"]
    private static let lengthened = Dictionary(uniqueKeysWithValues: shortened.filter { $0.key != "la" }.map { ($1, $0) })

    /// Shortens or restores "je", "ne", "que" and so on at `index`, to suit the word after it.
    mutating func fit(at index: Int) {
        guard words.indices.contains(index), words.indices.contains(index + 1) else { return }
        let word = words[index].lowercased(), next = words[index + 1]
        if word == "ce" || word == "c'" {
            words[index] = next.first.map { "eéê".contains($0) } == true ? "c'" : "ce"
        } else if Self.startsWithVowel(next), let short = Self.shortened[word] {
            words[index] = short
        } else if !Self.startsWithVowel(next), word != "l'", let long = Self.lengthened[word] {
            words[index] = long
        }
    }

    var text: String {
        var result = ""
        for word in words {
            let sticks = result.isEmpty || result.hasSuffix("'") || word.hasPrefix("-") || [".", ",", "…"].contains(word)
            if !sticks { result += " " }
            if ["-il", "-elle", "-on"].contains(word), let last = result.last, "aeéc".contains(last) { result += "-t" }
            result += word
        }
        return result.prefix(1).uppercased() + result.dropFirst()
    }
}

/// Which verb, tense and person a written form can be.
enum FormIndex {
    struct Reading: Hashable {
        let verb: String
        let tense: Tense
        let row: Int
    }

    /// Common in the sentences, but not taught as verbs of their own.
    private static let extra = """
        adorer détester mentir fumer jouer voler blesser porter prouver plaisanter vérifier trahir piquer tirer coûter
        rouler skier peindre éteindre rejeter mériter bouger emprunter nager danser chanter crier pleurer rire sourire
        tourner garder arrêter
        """.split(whereSeparator: \.isWhitespace).map(String.init)

    private static let tables: [String: VerbForms] = {
        let taught = VerbCatalog.verbs.map { ($0.bare, $0.forms) }
        return Dictionary(taught + extra.map { ($0, VerbForms.make($0).forms) }, uniquingKeysWith: { first, _ in first })
    }()

    /// The passé simple is left out: it is bookish, and looks like the présent of many verbs.
    private static let tenses: [Tense] = [.present, .imperfect, .future, .conditional, .subjunctive]

    static let readings: [String: [Reading]] = {
        var result: [String: [Reading]] = [:]
        for (verb, forms) in tables {
            for tense in tenses {
                for (row, form) in (forms.simple(tense) ?? []).enumerated() where !form.isEmpty && (!forms.isImpersonal || row == 2) { result[form, default: []].append(Reading(verb: verb, tense: tense, row: row)) }
            }
        }
        return result
    }()

    static func form(of verb: String, _ tense: Tense, row: Int) -> String? { tables[verb]?.simple(tense)?[row] }

    static let infinitives = Set(tables.keys)
    static let participles = Set(tables.values.map(\.pastParticiple))
    /// Every form of every verb, so that a typo is not confused with another form.
    static let allForms: Set<String> = Set(VerbCatalog.verbs.flatMap { verb in
        verb.allForms.flatMap { form in form == verb.pastParticiple ? [form, form + "e", form + "s", form + "es"] : [form] }
    })

    static func has(_ form: String, row: Int) -> Bool { readings[form.lowercased()]?.contains { $0.row == row } == true }

    /// The same verb and tense for another person, or `nil` when more than one is possible.
    static func move(_ form: String, from row: Int, to other: Int, afterQue: Bool) -> String? {
        let all = (readings[form.lowercased()] ?? []).filter { $0.row == row }
        func results(_ readings: [Reading]) -> Set<String> { Set(readings.compactMap { tables[$0.verb]?.simple($0.tense)?[other] }) }
        let options = results(all)
        if options.count == 1 { return options.first }
        // "tu parles" is also a subjunctive, but only after "que".
        let plain = results(all.filter { $0.tense != .subjunctive })
        return !afterQue && plain.count == 1 ? plain.first : nil
    }
}
