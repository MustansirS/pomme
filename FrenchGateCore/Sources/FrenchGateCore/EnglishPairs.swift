import Foundation

/// Pairs of English forms that translate the same French one: "I finished" and "I've finished", "I eat" and "I'm eating", "must" and "have to", "his" and "her".
/// Only simple sentences are changed, and only when the French allows both.
enum EnglishPairs {
    static func all(_ text: String, french: String) -> [String] {
        hasDone(text, french) + did(text, french) + isDoing(text, french) + does(text, french) + mustOrHaveTo(text, french) + shortened(text) + hisOrHer(text, french)
    }

    // MARK: Verbs

    struct Verb: Sendable {
        let base, third, ing, past, participle: String
        /// Something one can be in the middle of doing, so that "I eat" and "I'm eating" are both natural.
        let isAction: Bool
        /// Something one knows, feels or wants: "I knew" is not "I've known".
        let isState: Bool
    }

    private static let verbs: [Verb] = TatoebaContent.lines(of: "english_verbs").filter { !$0.hasPrefix("#") }.map { line in
        let part = line.split(separator: "\t").map(String.init)
        return Verb(base: part[0], third: part[1], ing: part[2], past: part[3], participle: part[4], isAction: part.last == "action", isState: part.last == "state")
    }
    private static func index(_ form: (Verb) -> String) -> [String: Verb] { Dictionary(verbs.map { (form($0), $0) }, uniquingKeysWith: { first, _ in first }) }
    private static let byBase = index(\.base), byThird = index(\.third), byIng = index(\.ing), byPast = index(\.past), byParticiple = index(\.participle)

    // MARK: Subjects

    private static let someone = "(?:(?:some|every|any|no)(?:one|body|thing)|no one)"
    private static let who = "(I|you|he|she|it|we|they|who|what|\(someone)|(?:the|this|that|these|those|my|your|his|her|our|their) (?!(?:I|you|he|she|it|we|they)\\b)[\\p{L}\\d-]+|this|that)"
    private static let pronoun = "(I|you|he|she|it|we|they|\(someone))"
    private static let asking = "((?:what|where|why|who) )?"

    /// "I", "you", "we" and "they" go with "have" and "do", and so do several people or things.
    private static func isPlural(_ subject: String) -> Bool {
        let words = subject.lowercased().split(separator: " ")
        guard words.count == 2, words[0] != "no" else { return ["i", "you", "we", "they"].contains(subject.lowercased()) }
        return ["these", "those"].contains(words[0]) || ["people", "police", "children", "men", "women"].contains(words[1])
            || words[1].hasSuffix("s") && !["ss", "us", "is"].contains { words[1].hasSuffix($0) }
    }
    private static func have(_ subject: String) -> String { isPlural(subject) ? "have" : "has" }
    private static func be(_ subject: String) -> String { subject.uppercased() == "I" ? "am" : isPlural(subject) ? "are" : "is" }
    /// "I have", shortened where people usually do.
    private static func shortHave(_ subject: String) -> String {
        ["i", "you", "we", "they"].contains(subject.lowercased()) ? "\(subject)'ve" : "\(subject) \(have(subject))"
    }
    private static func shortBe(_ subject: String) -> String {
        switch subject.lowercased() {
        case "i": "\(subject)'m"
        case "you", "we", "they": "\(subject)'re"
        case "he", "she", "it", "who", "what": "\(subject)'s"
        default: "\(subject) \(be(subject))"
        }
    }

    // MARK: "I finished" and "I've finished"

    private static let adverb = "( (?:just|already|never|always|finally|also|still|only|really))?"
    private static let rest = "(\\b[^,;]*[.?!])$"
    /// "J'ai fini", "il est parti", and "il vient de partir".
    private static let perfect = pattern("(?<!\\p{L})(?:ai|as|a|avons|avez|ont|suis|es|est|sommes|[êÊ]tes|sont)(?:[ -][\\p{L}']+){0,4}?[ -](?:\\p{L}+')?\\p{L}*(?:é|i|u|is|it|rt|nt)(?:e|s|es)?(?!\\p{L})|(?<!\\p{L})(?:vien(?:s|t|nent)|ven(?:ons|ez)) (?:juste )?d(?:e |')(?:\\p{L}+ |l')?\\p{L}+(?:er|ir|re)(?!\\p{L})")
    private static let withAvoir = pattern("(?<!\\p{L})(?:a(?!\\p{L})|vient (?:juste )?d[e'])")
    private static let clause = pattern("\\b(?:and|but|or|if|when|because|while|until|since|what|where|how|why|whether|which|who|than|although|though|was|were|had|could|couldn't|that (?:I|you|he|she|it|we|they|the)|I|he|she|we|they)\\b")
    /// "I've seen him yesterday" is wrong.
    private static let pastTime = pattern("\\b(?:yesterday|ago|last|then|at|during|before|after|once|first|earlier|(?:in|on) (?:\\d+|[A-Z][a-z]+)|this (?:morning|afternoon)|that (?:day|night|year))\\b", ignoresCase: false)
    private static let upToNow = pattern("\\b(?:yet|so far|recently|lately|for|now)\\b")

    private static let hasDonePattern = pattern("^\(who)('ve|'s| have| has)( not|n't)?\(adverb) (\\w+)\(rest)")
    private static let askingHasDone = pattern("^\(asking)(?:have|has)(n't)? \(pronoun)\(adverb) (\\w+)\(rest)")
    private static let didNot = pattern("^\(who) (?:didn't|did not)\(adverb) (\\w+)\(rest)")
    private static let didPattern = pattern("^\(who)\(adverb) (\\w+)\(rest)")
    private static let askingDid = pattern("^\(asking)did(n't)? \(pronoun)\(adverb) (\\w+)\(rest)")

    private static func hasDone(_ text: String, _ french: String) -> [String] {
        guard has(perfect, french) else { return [] }
        if let p = groups(hasDonePattern, text), let verb = byParticiple[p[5]], !has(clause, p[6]), !has(upToNow, p[6]) {
            // "It's broken" is not "it broke".
            if p[2] == "'s", !has(withAvoir, french) { return [] }
            return [p[3].isEmpty ? "\(p[1])\(p[4]) \(verb.past)\(p[6])" : "\(p[1]) didn't\(p[4]) \(verb.base)\(p[6])"]
        }
        if let p = groups(askingHasDone, text), let verb = byParticiple[p[5]], !has(clause, p[6]), !has(upToNow, p[6]) {
            return [("\(p[1])did\(p[2]) \(p[3])\(p[4]) \(verb.base)\(p[6])").startingLike(text)]
        }
        return []
    }

    private static func did(_ text: String, _ french: String) -> [String] {
        guard has(perfect, french) else { return [] }
        func fits(_ verb: Verb, _ rest: String) -> Bool { !verb.isState && !has(clause, rest) && !has(pastTime, rest) }
        if let p = groups(didNot, text), let verb = byBase[p[3]], fits(verb, p[4]) {
            return ["\(p[1]) \(have(p[1]))n't\(p[2]) \(verb.participle)\(p[4])"]
        }
        if let p = groups(askingDid, text), let verb = byBase[p[5]], fits(verb, p[6]) {
            return ["\(p[1])\(have(p[3]))\(p[2]) \(p[3])\(p[4]) \(verb.participle)\(p[6])".startingLike(text)]
        }
        if let p = groups(didPattern, text), let verb = byPast[p[3]], fits(verb, p[4]), !isHelper(verb, p[1], p[4]) {
            return ["\(shortHave(p[1]))\(p[2]) \(verb.participle)\(p[4])"]
        }
        return []
    }
    private static let doingSomething = pattern("^ (?:it|that|this|the|my|your|his|her|our|their|a|an|nothing|everything|something)\\b(?! \\w+\\?)")
    private static let doingThat = pattern("^ (?:it|that|this)[.?!]$")
    /// In "What did you see?" and "It did happen", "did" is only a helper.
    private static func isHelper(_ verb: Verb, _ subject: String, _ rest: String) -> Bool {
        verb.base == "do" && !has(["who", "what"].contains(subject.lowercased()) ? doingThat : doingSomething, rest)
    }

    private static let shortenedHas = pattern("^(he|she|it|who|what|that|there) has\(adverb) (\\w+)\\b")
    private static let shortenedBeen = pattern("^(he|she|it|who|what|that|there)'s\(adverb) (been|got)\\b")

    /// "He has left" and "he's left".
    private static func shortened(_ text: String) -> [String] {
        if let p = groups(shortenedHas, text), p[3] == "been" || p[3] == "got" || byParticiple[p[3]] != nil { return [p[1] + "'s" + text.dropFirst(p[1].count + 4)] }
        if let p = groups(shortenedBeen, text) { return [p[1] + " has" + text.dropFirst(p[1].count + 2)] }
        return []
    }

    // MARK: "I eat" and "I'm eating"

    private static let during = "( (?:still|also|only|really))?"
    /// The French present can be either. "Je vais manger" and "je mangerai" are about later, and "attends" on its own is an order.
    private static let notPresent = pattern("en train d|depuis|(?<!\\p{L})ir(?:ai|as|a|ons|ez|ont|ions)(?!\\p{L})|\\p{L}(?:rai|ras|rons|ront)(?!\\p{L})|(?<!\\p{L})(?:vais|vas|va|allons|allez|vont) (?:\\p{L}+ )?(?:[mtsl]')?\\p{L}+(?:er|ir|re)(?!\\p{L})")
    private static let speaksToYou = pattern("(?<!\\p{L})(?:(?:tu|vous|toi|on)(?!\\p{L})|t')")
    /// "I'm eating now" is not "I eat now", and "I eat every day" is not "I'm eating every day".
    private static let onlyNow = pattern("\\b(?:now|right|moment|today|tonight|tomorrow|next|soon|later|this (?:morning|afternoon|evening|week|month|year)|in (?:\\d+|an?|\\w+ minutes))\\b")
    private static let onlyUsually = pattern("\\b(?:every|each|often|usually|sometimes|always|never|ever|rarely|seldom|well|fast|times?|(?:a|per) (?:day|week|month|year)|on \\w+days?|in the (?:morning|evening|afternoon|summer|winter)|at night)\\b")
    private static let goingToDo = pattern("^ to (?!the |my |your |his |her |our |their |a |bed\\b|school\\b|work\\b|church\\b|town\\b)[a-z]")

    private static let isDoingPattern = pattern("^\(who)(?:'m|'re|'s| am| is| are)( not|n't)?\(during) (\\w+ing)\(rest)")
    private static let askingIsDoing = pattern("^\(asking)(?:am|is|are)(n't)? \(pronoun)( (?:also|only|really))? (\\w+ing)\(rest)")
    private static let doesNot = pattern("^\(who) (?:don't|do not|doesn't|does not)\(during) (\\w+)\(rest)")
    private static let doesPattern = pattern("^\(who)\(during) (\\w+)\(rest)")
    private static let askingDoes = pattern("^\(asking)(?:do|does)(n't)? \(pronoun)\(during) (\\w+)\(rest)")

    private static func isDoing(_ text: String, _ french: String) -> [String] {
        guard !has(notPresent, french) else { return [] }
        func fits(_ verb: Verb, _ rest: String) -> Bool { verb.isAction && !has(clause, rest) && !has(onlyNow, rest) && !(verb.base == "go" && has(goingToDo, rest)) }
        if let p = groups(isDoingPattern, text), let verb = byIng[p[4]], fits(verb, p[5]) {
            if !p[2].isEmpty { return ["\(p[1]) \(isPlural(p[1]) ? "don't" : "doesn't")\(p[3]) \(verb.base)\(p[5])"] }
            return ["\(p[1])\(p[3]) \(isPlural(p[1]) ? verb.base : verb.third)\(p[5])"]
        }
        if let p = groups(askingIsDoing, text), let verb = byIng[p[5]], fits(verb, p[6]) {
            return ["\(p[1])\(isPlural(p[3]) ? "do" : "does")\(p[2]) \(p[3])\(p[4]) \(verb.base)\(p[6])".startingLike(text)]
        }
        return []
    }

    private static func does(_ text: String, _ french: String) -> [String] {
        // "I read a book" may be about the past.
        guard !has(notPresent, french), !has(perfect, french), !text.hasPrefix("You ") || has(speaksToYou, french) else { return [] }
        func fits(_ verb: Verb, _ rest: String) -> Bool { verb.isAction && !has(clause, rest) && !has(onlyUsually, rest) }
        if let p = groups(doesNot, text), let verb = byBase[p[3]], fits(verb, p[4]) {
            return ["\(shortBe(p[1])) not\(p[2]) \(verb.ing)\(p[4])"]
        }
        if let p = groups(askingDoes, text), let verb = byBase[p[5]], fits(verb, p[6]) {
            // Nobody says "amn't I", and "Why don't we go?" is a proposal.
            if !p[2].isEmpty, ["i", "we"].contains(p[3].lowercased()) { return [] }
            return ["\(p[1])\(be(p[3]))\(p[2]) \(p[3])\(p[4]) \(verb.ing)\(p[6])".startingLike(text)]
        }
        if let p = groups(doesPattern, text), let verb = isPlural(p[1]) ? byBase[p[3]] : byThird[p[3]], fits(verb, p[4]), !isHelper(verb, p[1], p[4]) {
            return ["\(shortBe(p[1]))\(p[2]) \(verb.ing)\(p[4])"]
        }
        return []
    }

    // MARK: "Must" and "have to"

    private static let obliged = pattern("(?<!\\p{L})(?:dois|doit|doivent|devons|devez|faut)(?!\\p{L})")
    private static let must = pattern("(^|\\b(?:think|that|if|when|because|but) )\(who) must (?!not\\b|have\\b|never\\b|always\\b|also\\b|only\\b|really\\b|all\\b|first\\b|be \\w+ing\\b)")
    private static let haveTo = pattern("(^|\\b(?:think|that|if|when|because|but) )\(who)(?: have to| has to| have got to| has got to|'ve got to|'s got to) (?!have\\b)")
    private static let mustAsking = pattern("^\(asking)must \(pronoun) ")
    private static let haveToAsking = pattern("^\(asking)(?:do|does) \(pronoun) have to ")

    private static func mustOrHaveTo(_ text: String, _ french: String) -> [String] {
        guard has(obliged, french) else { return [] }
        if let p = groups(must, text) { return [text.replacingFirst(p[0], with: "\(p[1])\(p[2]) \(have(p[2])) to ")] }
        if let p = groups(haveTo, text) {
            let plain = text.replacingFirst(p[0], with: "\(p[1])\(p[2]) \(have(p[2])) to ")
            return [text.replacingFirst(p[0], with: "\(p[1])\(p[2]) must ")] + (plain == text ? [] : [plain])
        }
        if let p = groups(mustAsking, text) { return [text.replacingFirst(p[0], with: "\(p[1])\(isPlural(p[2]) ? "do" : "does") \(p[2]) have to ").startingLike(text)] }
        if let p = groups(haveToAsking, text) { return [text.replacingFirst(p[0], with: "\(p[1])must \(p[2]) ").startingLike(text)] }
        return []
    }

    // MARK: "His" and "her"

    /// "Son", "sa" and "ses" don't tell whose, but not "le son", the sound.
    private static let owned = pattern("(?<!\\p{L})(?<!(?:le|du|un) )(?:son|sa|ses) \\p{L}")
    /// "Lui" before a verb is "him" or "her", and so is "l'" before an infinitive. After "avec" or "que", "lui" is only "him".
    private static let toSomeone = pattern("-lui(?!\\p{L})|(?<!\\p{L})(?:je|tu|il|elle|on|nous|vous|ils|elles|ne|le|la|les|qui|pouvait|peut|vais|va) lui \\p{L}|(?<!\\p{L})l'\\p{L}+(?:er|ir|re)(?!\\p{L})|à son égard")
    private static let aMan = pattern("(?<!\\p{L})il(?!\\p{L})(?! (?:faut|y a)(?!\\p{L}))"), aWoman = pattern("(?<!\\p{L})elle(?!\\p{L})")
    private static let gendered = pattern("\\b(?:his|him|her)\\b")
    private static let ownsNothing = pattern("^(?:$|[.,?!;]| (?:to|for|a|an|the|that|this|some|any|my|your|his|her|our|their|how|why|what|when|where|if|yes|no|up|down|back|in|on|at|as|with|out|about|not|(?!morning|evening)\\p{L}+ing)\\b)")
    private static let otherPerson = pattern("\\b(?:he|she|himself|herself|hers)\\b|\\bof his\\b")

    /// "Je lui ai donné mon adresse" is "I gave him" or "I gave her my address".
    private static func hisOrHer(_ text: String, _ french: String) -> [String] {
        let owns = has(owned, french), receives = has(toSomeone, french)
        guard owns || receives else { return [] }
        let words = gendered.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap { Range($0.range, in: text) }
        guard let first = words.first else { return [] }
        let isWoman = text[first].lowercased() == "her"
        guard words.allSatisfy({ (text[$0].lowercased() == "her") == isWoman }) else { return [] }
        let man = has(aMan, french), woman = has(aWoman, french)
        if receives {
            // In "tell him he's right" the other words would have to change too.
            if !man, !woman, has(otherPerson, text) { return [] }
        } else if isWoman ? woman : man {
            // "Il a pris son sac" is most likely about his own.
            return []
        }
        var result = "", end = text.startIndex
        for word in words {
            let isObject = isWoman ? has(ownsNothing, String(text[word.upperBound...])) : text[word].lowercased() == "him"
            if isObject, !receives { return [] }
            let other = isWoman ? (isObject ? "him" : "his") : "her"
            result += text[end..<word.lowerBound] + other.capitalized(first: text[word].first!.isUppercase)
            end = word.upperBound
        }
        return [result + text[end...]]
    }

    // MARK: Patterns

    static func pattern(_ text: String, ignoresCase: Bool = true) -> NSRegularExpression { try! NSRegularExpression(pattern: text, options: ignoresCase ? .caseInsensitive : []) }

    static func has(_ pattern: NSRegularExpression, _ text: String) -> Bool { groups(pattern, text) != nil }

    /// What a pattern found, whole and in parts, or `nil` if it isn't there.
    static func groups(_ pattern: NSRegularExpression, _ text: String) -> [String]? {
        pattern.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)).map { match in
            (0..<match.numberOfRanges).map { Range(match.range(at: $0), in: text).map { String(text[$0]) } ?? "" }
        }
    }
}

private extension String {
    func replacingFirst(_ part: String, with other: String) -> String {
        guard let range = range(of: part) else { return self }
        return replacingCharacters(in: range, with: other)
    }
    /// With a capital at the start if `text` has one. "I" in the middle keeps its own.
    func startingLike(_ text: String) -> String { text.first?.isUppercase == true ? prefix(1).uppercased() + dropFirst() : self }
}
