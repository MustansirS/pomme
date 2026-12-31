import Foundation

/// Another correct way to give an answer, worked out from the ones written in the sentence lists.
public struct Variant: Hashable, Sendable {
    public enum Style: Int, Comparable, Sendable {
        case standard
        /// Correct in everyday French: "Tu habites où ?"
        case casual
        /// Heard all the time but not written, such as "J'aime pas". Only the relaxed setting accepts it.
        case spoken
        public static func < (a: Style, b: Style) -> Bool { a.rawValue < b.rawValue }
    }

    public let text: String
    public let style: Style
}

/// Turns each accepted answer into the other forms that say the same thing.
/// Every rule either produces correct French or nothing at all: when unsure, it gives up.
enum SentenceVariants {
    private static let limit = 400
    static let clitics: Set<String> = ["ne", "n'", "me", "m'", "te", "t'", "se", "s'", "le", "la", "l'", "les", "lui", "leur", "y", "en", "nous", "vous"]
    private static let rows = ["je": 0, "j'": 0, "tu": 1, "il": 2, "elle": 2, "on": 2, "nous": 3, "vous": 4, "ils": 5, "elles": 5]

    /// - Parameter english: the sentence in English, which tells "on" for "we" from "on" for "people".
    /// - Parameter person: "tu" or "vous" when the question asks for that one.
    static func french(_ answers: [String], english: String, person: String?) -> [Variant] {
        var found: [String: Variant.Style] = [:]
        var order: [String] = []
        func add(_ text: String, _ style: Variant.Style) {
            guard found[text] == nil else { return }
            found[text] = style
            order.append(text)
        }
        answers.forEach { add($0, .standard) }

        // "I", "we" and "you" cannot be told from the English word for the speaker's sex.
        let saysWe = !Set(english.lowercased().split { !$0.isLetter }).isDisjoint(with: ["we", "us", "our", "let"])
        let saysWill = english.contains(#/\b(will|won't|going to)\b|'ll\b/#)
        var next = 0
        while next < order.count, order.count < limit {
            let text = order[next], style = found[text]!, tokens = SentenceTokens(text)
            next += 1
            for form in questionForms(tokens) + whereForms(tokens) { add(form.text, max(style, form.style)) }
            var moved = [weToOn(tokens), swapThat(tokens)].compactMap { $0 }
            if saysWe, let we = onToWe(tokens) { moved.append(we) }
            if person == nil { moved += [tuToVous(tokens), vousToTu(tokens)].compactMap { $0 } }
            moved += otherAgreements(tokens, saysWe: saysWe) + timeMoves(tokens) + swapTag(tokens)
            if saysWill { moved += [goingToWill(tokens), willToGoing(tokens)].compactMap { $0 } }
            for other in moved { add(other.text, style) }
        }
        for text in order {
            for form in withoutNe(SentenceTokens(text)) { add(form.text, .spoken) }
        }
        return order.map { Variant(text: $0, style: found[$0]!) }
    }

    // MARK: Questions

    /// A question taken apart: "Où ne vas-tu pas ?" is où + tu + ne + vas + pas.
    private struct Question {
        var asking: [String]
        var subject: [String]
        var clitics: [String]
        /// `nil` when the subject is a noun and it is not clear where the verb starts.
        var verb: String?
        var rest: [String]
    }

    private static let shortAsking: Set<String> = ["où", "quand", "comment", "pourquoi", "combien"]
    private static let longAsking: Set<String> = ["quel", "quelle", "quels", "quelles", "combien", "à", "avec", "pour", "depuis", "de", "d'", "dans", "chez", "sur"]
    private static let tags: [[String]] = [["n'", "est", "-ce", "pas"], ["hein"], ["pas", "vrai"]]

    private static func question(_ tokens: SentenceTokens) -> Question? {
        var words = tokens.words
        guard words.last == "?" else { return nil }
        words.removeLast()
        guard !words.contains(","), !words.contains("?"), words.count > 1, !(words[0] == "comment" && words.contains("fait") && words.contains("se")) else { return nil }

        if let est = words.indices.first(where: { words[$0] == "est" && words.dropFirst($0 + 1).first == "-ce" && ["que", "qu'"].contains(words.dropFirst($0 + 2).first ?? "") }) {
            let asking = Array(words[..<est])
            guard asking.isEmpty || asking == ["qu'"] || shortAsking.contains(asking[0]) || longAsking.contains(asking[0]) else { return nil }
            let start = est + 3
            guard start < words.count else { return nil }
            return statement(Array(words[start...]), asking: asking)
                // A noun subject can still move as a whole.
                ?? (words.dropFirst(start).contains { $0.hasPrefix("-") } ? nil : Question(asking: asking, subject: Array(words[start...]), clitics: [], verb: nil, rest: []))
        }

        let inversions = words.indices.filter { words[$0].hasPrefix("-") && words[$0].count > 2 }
        if inversions.count == 1, let index = inversions.first, index > 0 {
            let subject = String(words[index].dropFirst()), verb = words[index - 1]
            var start = index - 1
            while start > 0, clitics.contains(words[start - 1]) { start -= 1 }
            let before = Array(words[..<start]), pronouns = Array(words[start..<(index - 1)]), rest = Array(words[(index + 1)...])
            func made(_ asking: [String], _ subject: [String]) -> Question { Question(asking: asking, subject: subject, clitics: pronouns, verb: verb, rest: rest) }
            if subject == "ce" { return before.isEmpty && verb == "est" ? made([], ["ce"]) : nil }
            if subject == "je", verb == "puis" { return Question(asking: before, subject: ["je"], clitics: pronouns, verb: "peux", rest: rest) }
            guard let row = rows[subject], FormIndex.readings[verb] == nil || FormIndex.has(verb, row: row) else { return nil }
            let isThird = row == 2 || row == 5
            if before.isEmpty || before == ["que"] || before == ["qu'"] || (before.count == 1 && shortAsking.contains(before[0])) { return made(before, [subject]) }
            if !isThird { return longAsking.contains(before[0]) ? made(before, [subject]) : nil }
            if ["où", "quand", "comment", "pourquoi"].contains(before[0]) { return made([before[0]], Array(before.dropFirst())) }
            // "À quelle heure le train part-il ?": no telling where the noun starts.
            if longAsking.contains(before[0]) || before[0] == "qui" || before[0] == "que" { return nil }
            guard !["et", "mais", "ou", "alors", "donc", "par"].contains(before[0].lowercased()) else { return nil }
            return made([], before)
        }
        guard inversions.isEmpty else { return nil }
        if shortAsking.contains(words[0]) { return statement(Array(words.dropFirst()), asking: [words[0]]) }
        return statement(words, asking: [])
    }

    /// "tu ne le veux pas": a pronoun, the small words before the verb, the verb, and the rest.
    private static func statement(_ words: [String], asking: [String]) -> Question? {
        guard let first = words.first else { return nil }
        let subject = ["j'": "je", "c'": "ce"][first] ?? first
        guard rows[subject] != nil || ["ce", "ça", "cela"].contains(subject) else { return nil }
        let pronouns = words.dropFirst().prefix { clitics.contains($0) }
        guard words.count > pronouns.count + 1, !words.dropFirst(pronouns.count + 2).contains(where: { ["quoi", "quand"].contains($0) }), !shortAsking.contains(words.last!) else { return nil }
        let verb = words[pronouns.count + 1]
        if let row = rows[subject] {
            guard FormIndex.has(verb, row: row) else { return nil }
        } else if subject == "ce", !["est", "était"].contains(verb) { return nil }
        let rest = Array(words[(pronouns.count + 2)...])
        guard !asksLater(verb, rest) else { return nil }
        return Question(asking: asking, subject: [subject], clitics: Array(pronouns), verb: verb, rest: rest)
    }

    /// "Tu étais où hier ?" keeps its question word after the verb, so nothing else may ask as well.
    /// In "Tu sais où il est ?" the question word belongs to what is known.
    private static func asksLater(_ verb: String, _ rest: [String]) -> Bool {
        let telling: Set<String> = ["savoir", "dire", "montrer", "comprendre", "expliquer", "demander", "rappeler", "souvenir", "se souvenir", "connaître", "voir", "regarder"]
        func tells(_ word: String) -> Bool { telling.contains(word) || FormIndex.readings[word]?.contains { telling.contains($0.verb) } == true }
        guard let index = rest.firstIndex(where: { ["où", "combien", "comment", "qui", "quel", "quelle", "quels", "quelles"].contains($0) }),
              !tells(verb), !rest[..<index].contains(where: tells) else { return false }
        guard ["où", "qui"].contains(rest[index]), index > 0, index < rest.count - 1 else { return true }
        // Otherwise it points back at a noun: "la maison où", "quelqu'un qui".
        return FormIndex.infinitives.contains(rest[index - 1]) || FormIndex.participles.contains(rest[index - 1])
    }

    private static func questionForms(_ tokens: SentenceTokens) -> [Variant] {
        guard let q = question(tokens) else { return [] }
        let says = q.subject + q.clitics + (q.verb.map { [$0] } ?? []) + q.rest
        var result: [Variant] = []
        func add(_ words: [String], _ style: Variant.Style = .standard) {
            var tokens = SentenceTokens(words: words + ["?"])
            for index in tokens.words.indices where !["le", "la", "l'", "de", "d'"].contains(tokens.words[index]) { tokens.fit(at: index) }
            result.append(Variant(text: tokens.text, style: style))
        }
        guard !(q.asking.first.map { ["que", "qu'"].contains($0) } ?? false) || !q.clitics.contains(where: { ["ne", "n'"].contains($0) }) else { return [] }
        let isWhat = q.asking == ["que"] || q.asking == ["qu'"]
        let subject = q.subject.count == 1 ? q.subject[0] : ""
        let isHowAreYou = q.asking == ["comment"] && (q.verb.map { v in FormIndex.readings[v]?.contains { $0.verb == "aller" } == true } ?? false) && q.rest.isEmpty

        if !isHowAreYou { add((isWhat ? ["qu'"] : q.asking) + ["est", "-ce", "que"] + says) }
        if q.asking.isEmpty {
            add(says)
        } else if isWhat {
            if q.verb != nil, q.rest.allSatisfy(FormIndex.infinitives.contains), q.rest.count <= 1, rows[subject] != nil, subject != "il" { add(says + ["quoi"], .casual) }
        } else {
            // "Quand tu pars" sounds like the start of a longer sentence.
            if q.asking != ["quand"], q.verb == nil || rows[subject] != nil { add(q.asking + says, .casual) }
            if q.asking != ["pourquoi"], q.verb != nil, rows[subject] != nil, q.rest.count <= 1, !q.clitics.contains(where: { $0.hasPrefix("n") && $0 != "nous" }) {
                add(says + q.asking, .casual)
            }
        }

        // The verb first. "Je" only allows it with a few verbs.
        guard let verb = q.verb else { return result }
        if subject == "ce" {
            if q.asking.isEmpty, verb == "est" { add(q.clitics + [verb, "-ce"] + q.rest) }
        } else if subject == "je" {
            if verb == "peux" { add(q.asking + q.clitics + ["puis", "-je"] + q.rest) }
            if ["dois", "ai", "suis", "vais"].contains(verb), !isWhat || q.clitics.isEmpty { add(q.asking + q.clitics + [verb, "-je"] + q.rest) }
        } else if rows[subject] != nil {
            add((isWhat ? ["que"] : q.asking) + q.clitics + [verb, "-\(subject)"] + q.rest)
        }
        return result
    }

    /// "Où est la gare ?", "Où se trouve la gare ?" and "La gare est où ?"
    private static func whereForms(_ tokens: SentenceTokens) -> [Variant] {
        let words = tokens.words
        guard words.count > 3, words[0] == "où", words.last == "?", !words.contains(","), !words.contains(where: { $0.hasPrefix("-") }) else { return [] }
        let start = words[1] == "se" ? 3 : 2
        let isOne = words[start - 1] == "est" || words[start - 1] == "trouve"
        guard isOne || words[start - 1] == "sont" || words[start - 1] == "trouvent", words[1] == "se" || ["est", "sont"].contains(words[1]) else { return [] }
        let noun = Array(words[start...].dropLast())
        guard let first = noun.first, !clitics.subtracting(["le", "la", "les", "l'", "leur"]).contains(first), !["passé", "passée", "passés", "passées", "tout", "toutes", "tous"].contains(first),
              !noun.contains(where: { ["maintenant", "présent", "moment", "que", "qui", "dont"].contains($0) }) else { return [] }
        return [
            Variant(text: SentenceTokens(words: ["où", isOne ? "est" : "sont"] + noun + ["?"]).text, style: .standard),
            Variant(text: SentenceTokens(words: ["où", "se", isOne ? "trouve" : "trouvent"] + noun + ["?"]).text, style: .standard),
            Variant(text: SentenceTokens(words: noun + [isOne ? "est" : "sont", "où", "?"]).text, style: .casual),
        ]
    }

    // MARK: The future

    private static let afterVerb: Set<String> = ["pas", "jamais", "rien", "plus", "encore", "toujours", "bientôt", "tous", "toutes", "tout", "vraiment", "sûrement", "certainement", "probablement", "aussi", "peut-être", "juste"]
    private static let mayFollowQue: Set<String> = ["quand", "lorsque", "lorsqu'", "si", "s'", "dès", "fois", "aussitôt", "après"]

    /// "Je ne vais pas te le dire" and "Je ne te le dirai pas".
    private static func goingToWill(_ tokens: SentenceTokens) -> SentenceTokens? {
        let words = tokens.words
        let going = ["vais", "vas", "va", "allons", "allez", "vont"]
        guard let verb = words.firstIndex(where: going.contains), !words[(verb + 1)...].contains(where: going.contains), verb > 0 else { return nil }
        var index = verb + 1
        while index < words.count, afterVerb.contains(words[index]) { index += 1 }
        let adverbs = Array(words[(verb + 1)..<index]), start = index
        while index < words.count, clitics.contains(words[index]) { index += 1 }
        guard index < words.count, FormIndex.infinitives.contains(words[index]), !(adverbs.contains("rien") && start == index && words[index] != "faire" && words[index] != "dire"),
              let row = [0, 1, 2, 3, 4, 5].first(where: { going[$0] == words[verb] }), let form = FormIndex.form(of: words[index], .future, row: row) else { return nil }
        let pronouns = Array(words[start..<index])
        var result = SentenceTokens(words: words[..<verb] + pronouns + [form] + adverbs + words[(index + 1)...])
        refit(&result)
        return result
    }

    private static func refit(_ tokens: inout SentenceTokens) {
        for index in tokens.words.indices where ["ne", "n'", "me", "m'", "te", "t'", "se", "s'", "je", "j'", "que", "qu'"].contains(tokens.words[index].lowercased()) { tokens.fit(at: index) }
    }

    private static func willToGoing(_ tokens: SentenceTokens) -> SentenceTokens? {
        let words = tokens.words
        func isFuture(_ word: String) -> Bool { FormIndex.readings[word]?.contains { $0.tense == .future } == true }
        guard !words.contains(where: mayFollowQue.contains), let verb = words.firstIndex(where: isFuture), !words[(verb + 1)...].contains(where: isFuture), verb > 0,
              verb + 1 >= words.count || !words[verb + 1].hasPrefix("-") else { return nil }
        let readings = Set((FormIndex.readings[words[verb]] ?? []).filter { $0.tense == .future })
        guard readings.count == 1, let reading = readings.first, reading.verb != "aller" else { return nil }
        var start = verb
        while start > 1, clitics.contains(words[start - 1]), !["ne", "n'"].contains(words[start - 1]), !(["nous", "vous"].contains(words[start - 1]) && !clitics.contains(words[start - 2]) && reading.row == rows[words[start - 1]]) { start -= 1 }
        var end = verb + 1
        while end < words.count, afterVerb.contains(words[end]), !(["tout", "tous", "toutes"].contains(words[end]) && end + 2 < words.count) { end += 1 }
        // "Il aura fini" looks at the end of something, which "il va avoir fini" does not.
        if reading.verb == "avoir", end < words.count, FormIndex.participles.contains(words[end]) { return nil }
        let pronouns = words[start..<verb].map { ["n'": "ne", "j'": "je"][$0] ?? $0 }
        // "Ce sera" becomes "ça va être".
        let before = words[..<start].enumerated().map { $0.offset == start - 1 && $0.element == "ce" ? "ça" : $0.element }
        var result = SentenceTokens(words: before + [["vais", "vas", "va", "allons", "allez", "vont"][reading.row]] + words[(verb + 1)..<end] + pronouns + [reading.verb] + words[end...])
        refit(&result)
        return result
    }

    /// "…, n'est-ce pas ?" and "…, hein ?"
    private static func swapTag(_ tokens: SentenceTokens) -> [SentenceTokens] {
        guard tokens.words.last == "?", let comma = tokens.words.lastIndex(of: ",") else { return [] }
        let tag = Array(tokens.words[(comma + 1)...].dropLast())
        guard tags.contains(tag) else { return [] }
        return tags.filter { $0 != tag }.map { SentenceTokens(words: tokens.words[...comma] + $0 + ["?"]) }
    }

    // MARK: Persons

    /// Whether the verb at `index` is in a clause where the subjunctive is possible.
    private static func followsQue(_ words: [String], _ subject: Int) -> Bool {
        guard subject > 0, ["que", "qu'"].contains(words[subject - 1].lowercased()) else { return false }
        guard subject > 1 else { return true }
        return !["-ce", "parce", "ce"].contains(words[subject - 2])
    }

    /// Where the verb of the subject at `index` is.
    private static func verbIndex(_ words: [String], after index: Int, row: Int) -> Int? {
        guard let verb = words.indices.first(where: { $0 > index && !clitics.contains(words[$0]) }), FormIndex.has(words[verb], row: row) else { return nil }
        return verb
    }

    private static func tuToVous(_ tokens: SentenceTokens) -> SentenceTokens? {
        var words = tokens.words
        guard !hasCommand(words) else { return nil }
        var hasSubject = false
        for index in words.indices {
            switch words[index].lowercased() {
            case "tu":
                guard let verb = verbIndex(tokens.words, after: index, row: 1),
                      let form = FormIndex.move(words[verb], from: 1, to: 4, afterQue: followsQue(words, index)) else { return nil }
                (words[index], words[verb], hasSubject) = ("vous", form, true)
            case "-tu":
                guard index > 0, let form = FormIndex.move(words[index - 1], from: 1, to: 4, afterQue: false) else { return nil }
                (words[index - 1], words[index], hasSubject) = (form, "-vous", true)
            case "te", "t'", "toi": words[index] = "vous"
            case "toi-même": words[index] = "vous-même"
            case "ton", "ta": words[index] = "votre"
            case "tes": words[index] = "vos"
            case let word where word.hasPrefix("tien") || word.contains("-toi") || word.contains("-t'"): return nil
            default: break
            }
        }
        guard hasSubject else { return nil }
        var result = SentenceTokens(words: words)
        refit(&result)
        return result
    }

    /// "Appelle-moi quand tu arriveras" has a second verb to change, with no subject to find it by.
    private static func hasCommand(_ words: [String]) -> Bool {
        let endings = ["-moi", "-toi", "-le", "-la", "-les", "-lui", "-leur", "-y", "-en", "-nous"]
        if words.contains(where: { word in
            let verb = word.prefix { $0 != "-" }.lowercased()
            return (word.hasPrefix("-") ? word != "-nous" : true) && endings.contains { word.hasSuffix($0) && word.count > $0.count }
                || verb.hasSuffix("ez") && !["chez", "assez", "nez"].contains(verb) && !FormIndex.has(verb, row: 4)
        }) { return true }
        return words.indices.contains { index in
            guard index == 0 || words[index - 1] == "," else { return false }
            let word = words[index].lowercased(), next = index + 1 < words.count ? words[index + 1] : ""
            if index == 0, !SentenceTokens.isGrammarWord(word), !next.hasPrefix("-") { return true }
            return (["ne", "n'"].contains(word) && !words.contains { $0.hasPrefix("-") }) || (!next.hasPrefix("-") && !clitics.contains(word) && (FormIndex.has(word, row: 0) || FormIndex.has(word, row: 4)))
        }
    }

    private static let beforeStrong: Set<String> = ["avec", "pour", "de", "à", "chez", "sans", "sur", "contre", "après", "derrière", "devant", "vers"]

    /// Gives up on "votre", which needs the gender of the noun, and on être, whose adjectives may be plural.
    private static func vousToTu(_ tokens: SentenceTokens) -> SentenceTokens? {
        var words = tokens.words
        let plural: Set<String> = ["votre", "tous", "toutes", "ensemble", "vous-même", "vous-mêmes", "chacun", "êtes", "étiez", "serez", "seriez", "soyez", "vôtre", "entre", "deux", "trois",
                                   "être", "été", "air", "sentez", "semblez", "devenir", "même"]
        guard !hasCommand(words), !words.contains(where: { word in
            let one = String(word.dropLast())
            return word.hasSuffix("s") && (one.hasSuffix("é") || one.hasSuffix("ée") || feminine[one] != nil || masculine[one] != nil || FormIndex.participles.contains(one))
        }), !words.contains(where: { plural.contains($0.lowercased()) || $0.contains("-vous") && $0 != "-vous" }) else { return nil }
        var hasSubject = false, done = Set<Int>()
        for index in tokens.words.indices where !done.contains(index) {
            switch tokens.words[index].lowercased() {
            case "vous":
                if let verb = verbIndex(tokens.words, after: index, row: 4) {
                    guard let form = FormIndex.move(words[verb], from: 4, to: 1, afterQue: followsQue(words, index)) else { return nil }
                    (words[index], words[verb], hasSubject) = ("tu", form, true)
                    if words[index + 1] == "vous" { words[index + 1] = "te"; done.insert(index + 1) }
                } else if index > 0, beforeStrong.contains(words[index - 1]) {
                    words[index] = "toi"
                } else if index + 1 < words.count, FormIndex.infinitives.contains(words[index + 1]) || FormIndex.readings[words[index + 1]] != nil {
                    words[index] = "te"
                } else { return nil }
            case "-vous":
                guard index > 0, words.last == "?", let form = FormIndex.move(words[index - 1], from: 4, to: 1, afterQue: false) else { return nil }
                (words[index - 1], words[index], hasSubject) = (form, "-tu", true)
                var start = index - 1
                while start > 0, clitics.contains(words[start - 1]) { start -= 1 }
                for clitic in start..<(index - 1) where words[clitic] == "vous" { words[clitic] = "te"; done.insert(clitic) }
            case "vos": words[index] = "tes"
            default: break
            }
        }
        // An imperative such as "Donnez-moi" has no subject to change.
        guard hasSubject, !words.contains(where: { FormIndex.has($0.components(separatedBy: "-")[0], row: 4) }) else { return nil }
        var result = SentenceTokens(words: words)
        refit(&result)
        return result
    }

    private static func weToOn(_ tokens: SentenceTokens) -> SentenceTokens? {
        var words = tokens.words
        var changed = false, done = Set<Int>(), verbs = Set<Int>()
        for index in words.indices where !done.contains(index) {
            guard words[index].lowercased() == "nous" else {
                if words[index] == "-nous" || words[index].hasPrefix("nous-") { return nil }
                continue
            }
            guard let verb = verbIndex(tokens.words, after: index, row: 3) else { continue }
            guard let form = FormIndex.move(words[verb], from: 3, to: 2, afterQue: followsQue(words, index)) else { return nil }
            (words[index], words[verb], changed) = ("on", form, true)
            verbs.insert(verb)
            if words[index + 1] == "nous" { words[index + 1] = "se"; done.insert(index + 1) }
        }
        // "Nous pouvons nous y rendre": the second "nous" would have to change as well.
        guard changed, !words.indices.contains(where: { words[$0] == "nous" && !($0 > 0 && beforeStrong.contains(words[$0 - 1])) }) else { return nil }
        // "Nous nous sommes assis et avons chanté" has a second verb without its own "nous".
        guard !words.indices.contains(where: { !verbs.contains($0) && FormIndex.has(words[$0], row: 3) }) else { return nil }
        var result = SentenceTokens(words: words)
        for index in words.indices where ["que", "ne", "se", "me", "te", "lorsque", "puisque", "n'", "s'", "m'", "t'"].contains(words[index]) { result.fit(at: index) }
        return result
    }

    private static func onToWe(_ tokens: SentenceTokens) -> SentenceTokens? {
        var words = tokens.words
        guard !words.contains("-on"), !words.contains("l'") || !words.contains(where: { $0.lowercased() == "on" && words.firstIndex(of: $0).map { $0 > 0 && words[$0 - 1] == "l'" } == true }) else { return nil }
        var changed = false
        for index in words.indices where words[index].lowercased() == "on" {
            guard let verb = verbIndex(tokens.words, after: index, row: 2),
                  let form = FormIndex.move(words[verb], from: 2, to: 3, afterQue: followsQue(words, index)),
                  // "On est prêt" would need its adjective changed too.
                  FormIndex.readings[words[verb]]?.contains(where: { $0.verb == "être" }) != true else { return nil }
            (words[index], words[verb], changed) = ("nous", form, true)
            for clitic in (index + 1)..<verb where ["se", "s'"].contains(words[clitic]) { words[clitic] = "nous" }
        }
        // "On peut se parler", "on doit obéir à ses parents" and "on nous a dit": those words would have to change as well.
        guard changed, !words.contains(where: { ["se", "s'", "son", "sa", "ses", "soi"].contains($0) }), !tokens.words.contains("nous") else { return nil }
        var result = SentenceTokens(words: words)
        for index in words.indices where ["qu'", "n'", "ne", "lorsqu'", "puisqu'", "me", "m'", "te", "t'"].contains(words[index]) { result.fit(at: index) }
        return result
    }

    // MARK: Words

    private static func swapThat(_ tokens: SentenceTokens) -> SentenceTokens? {
        var words = tokens.words
        guard let index = words.firstIndex(where: { ["ça", "cela"].contains($0.lowercased()) }) else { return nil }
        let isShort = words[index].lowercased() == "ça", next = index + 1 < words.count ? words[index + 1] : ""
        // "Cela est-il… ?" has no form with "ça", and "ça est" is "c'est".
        let isAll = index > 0 && words[index - 1].lowercased() == "tout"
        guard !words.contains(where: { $0.hasPrefix("-") && $0 != "-ce" && rows[String($0.dropFirst())] == 2 }), isAll || !["est", "était"].contains(next) else { return nil }
        // "Ça va", "ça y est", "ça alors" and "comme ça" are set phrases.
        if isShort, ["va", "y", "alors", "marche", "roule"].contains(next) || (index > 0 && ["comme", "comment", "avec"].contains(words[index - 1].lowercased())) { return nil }
        words[index] = isShort ? "cela" : "ça"
        return SentenceTokens(words: words)
    }

    /// Adjectives that describe people, masculine then feminine. Participles that agree are added below.
    private static let feminine: [String: String] = {
        var pairs: [String: String] = [:]
        let list = """
            prêt prête, content contente, heureux heureuse, sûr sûre, certain certaine, seul seule, grand grande, petit petite,
            jaloux jalouse, sérieux sérieuse, nerveux nerveuse, curieux curieuse, furieux furieuse, amoureux amoureuse, courageux courageuse,
            ravi ravie, désolé désolée, fatigué fatiguée, occupé occupée, énervé énervée, inquiet inquiète, vieux vieille, bon bonne, gentil gentille,
            surpris surprise, impatient impatiente, intelligent intelligente, patient patiente, endormi endormie, perdu perdue, déçu déçue, épuisé épuisée,
            fier fière, intéressé intéressée, concentré concentrée, préoccupé préoccupée, marié mariée, né née, assis assise, têtu têtue,
            excité excitée, étonné étonnée, blessé blessée, choqué choquée, disposé disposée, organisé organisée, convaincu convaincue, invité invitée,
            obligé obligée, habitué habituée, effrayé effrayée, impressionné impressionnée, amusant amusante, génial géniale, méchant méchante,
            américain américaine, français française, étudiant étudiante, allemand allemande, anglais anglaise, canadien canadienne, végétarien végétarienne
            """
        for pair in list.split(separator: ",") {
            let two = pair.split(whereSeparator: \.isWhitespace).map(String.init)
            pairs[two[0]] = two[1]
        }
        for verb in VerbCatalog.verbs where verb.usesEtre {
            let participle = verb.pastParticiple
            if !["rappelé", "demandé", "dit", "imaginé", "plu", "rendu", "ri", "lavé", "brossé", "cassé", "coupé", "permis", "promis", "fait", "parlé"].contains(participle) { pairs[participle] = participle + "e" }
        }
        return pairs
    }()
    private static let masculine = Dictionary(feminine.map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
    private static let between: Set<String> = ["très", "si", "trop", "pas", "vraiment", "un", "peu", "bien", "toujours", "plus", "aussi", "assez", "déjà", "encore", "jamais", "presque", "tellement", "du", "à", "complètement", "extrêmement", "mal", "enfin", "juste", "tôt", "tard", "souvent"]

    /// The word that describes whoever speaks or is spoken to, and who that is: 0 for je, 1 for tu, 3 for nous or on, 4 for vous.
    private static func description(in words: [String], saysWe: Bool) -> (index: Int, row: Int)? {
        let etre: [String: Set<Int>] = ["suis": [0], "étais": [0, 1], "serai": [0], "serais": [0, 1], "sois": [0, 1], "es": [1], "seras": [1],
                                        "sommes": [3], "étions": [3], "serons": [3], "serions": [3], "soyons": [3],
                                        "êtes": [4], "étiez": [4], "serez": [4], "seriez": [4], "soyez": [4]]
        let etreWithOn: Set<String> = ["est", "était", "sera", "serait", "soit"]
        var targets: [(index: Int, row: Int)] = []
        for index in words.indices {
            let isOn = saysWe && etreWithOn.contains(words[index])
            guard isOn || etre[words[index]] != nil else { continue }
            let subject: String
            var cursor = index + 1
            if cursor < words.count, words[cursor].hasPrefix("-"), rows[String(words[cursor].dropFirst())] != nil {
                subject = String(words[cursor].dropFirst())
                cursor += 1
            } else {
                var before = index - 1
                while before > 0, clitics.contains(words[before]), !(["vous", "nous"].contains(words[before]) && !clitics.contains(words[before - 1])) { before -= 1 }
                guard before >= 0 else { continue }
                subject = words[before]
            }
            guard let person = rows[subject], isOn ? subject == "on" : etre[words[index]]!.contains(person) else { continue }
            // "Un" only belongs to "un peu". Otherwise a noun follows, which has a gender of its own.
            while cursor < words.count, between.contains(words[cursor]), words[cursor] != "un" || words.dropFirst(cursor + 1).first == "peu" { cursor += 1 }
            guard cursor < words.count else { continue }
            targets.append((cursor, isOn ? 3 : person))
        }
        // One description at a time: two of them would have to change together.
        return targets.count == 1 ? targets[0] : nil
    }

    /// The person speaking or spoken to may be a man or a woman, and "vous" may be several people.
    private static func otherAgreements(_ tokens: SentenceTokens, saysWe: Bool) -> [SentenceTokens] {
        let words = tokens.words
        guard let target = description(in: words, saysWe: saysWe) else { return [] }
        let word = words[target.index]
        let after = target.index + 1 < words.count ? words[target.index + 1] : ""
        guard !["et", "ou"].contains(after), feminine[after] == nil, masculine[after] == nil else { return [] }

        let singular = [word, String(word.dropLast())].first { feminine[$0] != nil || masculine[$0] != nil && (word == $0 || word.hasSuffix("s")) }
        guard let singular, let man = feminine[singular] != nil ? singular : masculine[singular], let woman = feminine[man] else { return [] }
        let men = man.hasSuffix("s") || man.hasSuffix("x") ? man : (man.hasSuffix("al") ? String(man.dropLast(2)) + "aux" : man + "s")
        let options = target.row == 4 ? [man, woman, men, woman + "s"] : target.row == 3 ? [men, woman + "s"] : [man, woman]
        return options.filter { $0 != word }.map {
            var other = words
            other[target.index] = $0
            return SentenceTokens(words: other)
        }
    }

    /// Of the wordings, one that differs from `matched` only in whether it is about men or women, and when to use it.
    static func otherGender(than matched: String, among texts: [String]) -> Alternative? {
        let words = SentenceTokens(matched).words
        for text in texts {
            let others = SentenceTokens(text).words
            guard others.count == words.count else { continue }
            let changed = words.indices.filter { words[$0] != others[$0] }
            guard !changed.isEmpty else { continue }
            let isFeminine = changed.allSatisfy { isFeminineForm(others[$0], of: words[$0]) }
            guard isFeminine || changed.allSatisfy({ isFeminineForm(words[$0], of: others[$0]) }) else { continue }
            let target = description(in: words, saysWe: true).flatMap { changed == [$0.index] ? $0 : nil }
            let isPlural = target.map { others[$0.index].hasSuffix("s") && (!isFeminine || others[$0.index].hasSuffix("es")) } ?? false
            let label = switch target?.row {
            case 0: isFeminine ? "if a woman is speaking" : "if a man is speaking"
            case 1: isFeminine ? "to a woman" : "to a man"
            case 3: isFeminine ? "if you are all women" : "if there is a man among you"
            case 4 where isPlural: isFeminine ? "to several women" : "to several people"
            case 4: isFeminine ? "to a woman" : "to a man"
            default: isFeminine ? "feminine" : "masculine"
            }
            return Alternative(text: text, label: label)
        }
        return nil
    }

    private static func isFeminineForm(_ word: String, of other: String) -> Bool {
        // "J'aie" is another mood of "j'ai".
        guard other != "ai" else { return false }
        if word == other + "e" || feminine[other] == word || WordGender.feminine(of: other).contains(word) { return true }
        // Several people: "allés" and "allées", "heureux" and "heureuses".
        guard word.hasSuffix("es") else { return false }
        return word == other + "es" && "sx".contains(other.last!) || other.hasSuffix("s") && isFeminineForm(String(word.dropLast()), of: String(other.dropLast()))
            || other.hasSuffix("x") && feminine[other] == String(word.dropLast())
    }

    private static let times: [[String]] = [["hier"], ["demain"], ["aujourd'hui"], ["maintenant"], ["ce", "matin"], ["ce", "soir"], ["hier", "soir"], ["cet", "après-midi"], ["cette", "nuit"], ["cette", "semaine"]]

    /// "Hier, j'ai mangé." and "J'ai mangé hier." Only in sentences with a single, simple clause.
    private static func timeMoves(_ tokens: SentenceTokens) -> [SentenceTokens] {
        var words = tokens.words
        guard let end = words.last, [".", "!"].contains(end) else { return [] }
        words.removeLast()
        words = words.enumerated().map { $0.offset == 0 ? $0.element.lowercased() : $0.element }
        func isSimple(_ words: [String]) -> Bool {
            guard let first = words.first, rows[first] != nil || ["ce", "c'"].contains(first) else { return false }
            return !words.contains { [",", "que", "qu'", "qui", "où", "si", "s'il", "et", "mais", "parce", "quand", "car", "donc", "comme", ";", ":", "dont"].contains($0) }
        }
        // "Je n'oublierai jamais cette nuit" is about the night itself.
        guard !words.contains(where: { FormIndex.readings[$0]?.contains { $0.verb == "oublier" } == true || $0 == "oublier" }) else { return [] }
        for time in times.sorted(by: { $0.count > $1.count }) {
            if words.count > time.count + 1, Array(words.prefix(time.count)) == time {
                var rest = Array(words.dropFirst(time.count))
                if rest.first == "," { rest.removeFirst() }
                return isSimple(rest) ? [SentenceTokens(words: rest + time + [end])] : []
            }
            if words.count > time.count + 1, Array(words.suffix(time.count)) == time {
                var rest = Array(words.dropLast(time.count))
                if rest.last == "," { rest.removeLast() }
                guard let last = rest.last, !["depuis", "de", "d'", "à", "pour", "dès", "avant", "après", "jusqu'"].contains(last) else { return [] }
                return isSimple(rest) ? [SentenceTokens(words: time + [","] + rest + [end])] : []
            }
        }
        return []
    }

    // MARK: Spoken French

    /// "J'aime pas", "t'as", "y a".
    private static func withoutNe(_ tokens: SentenceTokens) -> [SentenceTokens] {
        var words = tokens.words, isChanged = false
        // Without "pas" or the like, "ne" may be all that makes it negative. It also stays after "cela" and in "ne veux-tu pas".
        let negatives = words.count { ["pas", "jamais", "rien", "plus", "personne", "aucun", "aucune"].contains($0.lowercased()) }
        guard words.count(where: { ["ne", "n'"].contains($0.lowercased()) }) <= negatives, !words.contains(where: { $0.lowercased() == "cela" || rows[String($0.dropFirst())] != nil && $0.hasPrefix("-") }) else { return dropLetters(tokens) }
        while let index = words.firstIndex(where: { ["ne", "n'"].contains($0.lowercased()) }) {
            // "Ne pas fumer" and "N'est-ce pas" keep it.
            guard index > 0, index + 1 < words.count, words[index + 1] != "pas", words[index - 1] != ",", !(index + 2 < words.count && words[index + 2] == "-ce") else { return isChanged ? [] : dropLetters(tokens) }
            words.remove(at: index)
            isChanged = true
            var result = SentenceTokens(words: words)
            result.fit(at: index - 1)
            words = result.words
        }
        let result = SentenceTokens(words: words)
        return (isChanged ? [result] : []) + dropLetters(result)
    }

    private static func dropLetters(_ tokens: SentenceTokens) -> [SentenceTokens] {
        var words = tokens.words, isChanged = false
        for index in words.indices.dropLast() where words[index].lowercased() == "tu" && SentenceTokens.startsWithVowel(words[index + 1]) {
            words[index] = "t'"
            isChanged = true
        }
        if let index = words.indices.dropLast(2).first(where: { words[$0].lowercased() == "il" && words[$0 + 1] == "y" && (words[$0 + 2].hasPrefix("a") || words[$0 + 2] == "en") }), index == 0, words.count > 3, !FormIndex.participles.contains(words[3]) {
            words.remove(at: index)
            isChanged = true
        }
        return isChanged ? [SentenceTokens(words: words)] : []
    }
}
