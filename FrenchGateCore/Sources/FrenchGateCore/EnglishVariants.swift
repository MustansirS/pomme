import Foundation

/// Small differences that never change the meaning of an English answer.
enum EnglishVariants {
    static func all(_ answers: [String], french: String) -> [Variant] {
        var order: [String] = [], seen = Set<String>()
        func add(_ text: String) { if seen.insert(text).inserted { order.append(text) } }
        answers.forEach(add)
        var next = 0
        while next < order.count, order.count < 80 {
            let text = order[next]
            next += 1
            (pointing(text, french) + future(text, french) + people(text) + droppedThat(text) + moves(text) + duringOrIn(text, french)).forEach(add)
        }
        return order.map { Variant(text: $0, style: .standard) }
    }

    /// "C'est" can be "it is", "this is" or "that is".
    private static func pointing(_ text: String, _ french: String) -> [String] {
        guard french.contains(#/^(C'|Ce n'|Ça |Cela )/#), let match = text.firstMatch(of: #/^(It|This|That)('s| is| isn't| was| wasn't| will| would)\b/#) else { return [] }
        let verb = match.2 == "'s" ? " is" : String(match.2)
        return ["It", "This", "That"].filter { $0 != match.1 }.map { $0 + verb + text[match.range.upperBound...] }
    }

    private static let being = ["I": "am", "You": "are", "He": "is", "She": "is", "It": "is", "We": "are", "They": "are"]

    /// "Je vais manger" can be "I'm going to eat" or "I'll eat".
    private static func future(_ text: String, _ french: String) -> [String] {
        guard french.contains(#/\b([Vv]ais|[Vv]as|[Vv]a|[Aa]llons|[Aa]llez|[Vv]ont)(-\w+)? ([a-zéè']+ )?\w+(er|ir|re)\b/#) else { return [] }
        if let match = text.firstMatch(of: #/\b(I|[Yy]ou|[Hh]e|[Ss]he|[Ii]t|[Ww]e|[Tt]hey)('m| am|'s| is|'re| are) (not )?going to /#) {
            return [text.replacingCharacters(in: match.range, with: "\(match.1) will \(match.3 ?? "")")]
        }
        if let match = text.firstMatch(of: #/^(Am|Is|Are) (I|you|he|she|it|we|they) going to /#) {
            return [text.replacingCharacters(in: match.range, with: "Will \(match.2) ")]
        }
        if let match = text.firstMatch(of: #/^(I|You|He|She|It|We|They)('ll| will) (not )?/#), let be = being[String(match.1)] {
            return [text.replacingCharacters(in: match.range, with: "\(match.1) \(be) \(match.3 ?? "")going to ")]
        }
        return []
    }

    private static func people(_ text: String) -> [String] {
        for (one, body) in [("someone", "somebody"), ("everyone", "everybody"), ("anyone", "anybody"), ("no one", "nobody")] {
            for (from, to) in [(one, body), (body, one), (one.capitalized(first: true), body.capitalized(first: true)), (body.capitalized(first: true), one.capitalized(first: true))] where text.contains(from) {
                return [text.replacingOccurrences(of: from, with: to)]
            }
        }
        return []
    }

    /// "I think that he…" and "I think he…"
    private static func droppedThat(_ text: String) -> [String] {
        let without = text.replacing(#/\b(think|thinks|thought|know|knows|knew|hope|hopes|believe|bet|suppose|guess|wish|sure|glad|afraid|sorry|happy|said|say) that (?=(I|you|he|she|it|we|they|there|the|my|your|his|her)\b)/#) { "\($0.1) " }
        if without != text { return [without] }
        let with = text.replacing(#/\b(think|thinks|thought|know|knows|knew|hope|hopes|believe|bet|suppose|guess|wish|sure|glad|afraid|said) (?=(I|he|she|we|they)\b)/#) { "\($0.1) that " }
        return with == text ? [] : [with]
    }

    // MARK: Phrases of time and place

    private static let whose = "(?:my|your|his|her|our|their)"
    private static let unit = "(?:minute|hour|day|week|month|year)s?"
    private static let count = "(?:an?|one|two|three|four|five|six|seven|eight|nine|ten|a few|\\d+)"
    private static let weekday = "(?:Mon|Tues|Wednes|Thurs|Fri|Satur|Sun)day"
    private static let season = "(?:spring|summer|autumn|fall|winter)"
    /// When something happens.
    private static let moment = "(?:yesterday|today|tomorrow|tonight|right now|at the moment"
        + "|(?:last|next|this|every) (?:morning|afternoon|evening|night|week|weekend|month|year|\(season)|\(weekday))"
        + "|at (?:night|noon|midnight)|(?:in|during) the (?:morning|afternoon|evening|night|day|\(season))"
        + "|(?:in|during) \(whose) (?:free|spare) time|in \(count) \(unit)|\(count) \(unit) ago|on \(weekday)s?)"
    /// Any other phrase that a comma sets apart: "After the storm, …"
    private static let setting = "(?:in|on|at|during|after|before|with|without|because of|despite) (?:an?|the|this|that|these|those|\(whose)) [^,]{1,40}"
    private static let subject = "(?:(?:I|you|he|she|it|we|they|there)(?:'\\w+)?|the|this|that|these|those|\(whose)) "

    private static let opening = pattern("^(?:(\(moment)),? |(\(setting)), )(\(subject)[^,]+)\\.$")
    private static let closing = pattern("^(\(subject)[^,]+) (\(moment))\\.$")
    private static let joining = pattern("\\b(?:and|but|that|who|if|when|because|before|after|since|until|for|by|from|than)\\b")
    /// Words that need what follows: "I remember last night", "It is tomorrow".
    private static let unfinished = pattern("(?:\\b(?:am|is|are|was|were|be|been|remember|like|love|hate|prefer|enjoy|enjoyed|spend|spent|about|of|think|thought|suppose|only|not)|'s|'m|'re)$")
    private static let denial = pattern("\\bnot\\b|n't\\b")

    /// "In my free time, I write poetry" and "I write poetry in my free time". Only the simplest sentences: in others a phrase may belong to one half.
    private static func moves(_ text: String) -> [String] {
        if let parts = groups(opening, text) {
            let phrase = parts[1].isEmpty ? parts[2] : parts[1], rest = parts[3]
            if groups(joining, rest) == nil { return ["\(rest.capitalized(first: true)) \(phrase.prefix(1).lowercased() + phrase.dropFirst())."] }
        }
        guard let parts = groups(closing, text), groups(joining, text) == nil, groups(unfinished, parts[1]) == nil else { return [] }
        let rest = parts[1], phrase = parts[2]
        // "I don't work every day" is not "Every day, I don't work".
        if phrase.hasPrefix("every"), groups(denial, rest) != nil { return [] }
        let startsWithI = rest.hasPrefix("I ") || rest.hasPrefix("I'")
        return ["\(phrase.capitalized(first: true)), \(startsWithI ? rest : rest.prefix(1).lowercased() + rest.dropFirst())."]
    }

    private static let inOrDuring = pattern("\\b(in|during) (?=(?:\(whose) (?:free|spare) time|the (?:morning|afternoon|evening|night|day|\(season)))(?:[.,?!]| and ))")
    private static let lasting = pattern("\\b(?:pendant|durant) (?!que\\b|qu')")

    /// "Pendant mon temps libre" can be "during" or "in my free time". For a length of time it is neither: "for an hour".
    private static func duringOrIn(_ text: String, _ french: String) -> [String] {
        guard groups(lasting, french) != nil, let match = inOrDuring.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range(at: 1), in: text) else { return [] }
        let isIn = text[range].lowercased() == "in", isFirst = text[range].first!.isUppercase
        return [text.replacingCharacters(in: range, with: (isIn ? "during" : "in").capitalized(first: isFirst))]
    }

    private static func pattern(_ text: String) -> NSRegularExpression { try! NSRegularExpression(pattern: text, options: .caseInsensitive) }

    /// What a pattern found, whole and in parts, or `nil` if it isn't there.
    private static func groups(_ pattern: NSRegularExpression, _ text: String) -> [String]? {
        pattern.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)).map { match in
            (0..<match.numberOfRanges).map { Range(match.range(at: $0), in: text).map { String(text[$0]) } ?? "" }
        }
    }
}

private extension String {
    func capitalized(first: Bool) -> String { first ? prefix(1).uppercased() + dropFirst() : self }
    func replacingCharacters(in range: Range<String.Index>, with text: String) -> String {
        var copy = self
        copy.replaceSubrange(range, with: text)
        return copy
    }
}
