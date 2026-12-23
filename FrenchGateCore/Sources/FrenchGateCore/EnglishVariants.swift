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
            (pointing(text, french) + future(text, french) + people(text) + droppedThat(text) + timeMoves(text)).forEach(add)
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

    private static func timeMoves(_ text: String) -> [String] {
        guard text.hasSuffix("."), !text.contains(#/\b(and|but|that|who|if|when|because|before|after|since|until|for|by|from)\b/#) else { return [] }
        let body = String(text.dropLast())
        for time in ["yesterday", "today", "tomorrow", "tonight", "this morning", "this evening"] {
            let first = time.capitalized(first: true)
            if body.hasPrefix(first + " ") || body.hasPrefix(first + ",") {
                let rest = body.dropFirst(first.count).drop { ", ".contains($0) }
                return rest.contains(",") ? [] : [rest.prefix(1).uppercased() + rest.dropFirst() + " \(time)."]
            }
            if body.hasSuffix(" " + time), !body.contains(",") {
                let rest = body.dropLast(time.count + 1)
                guard let start = rest.split(separator: " ").first.map(String.init), being[start] != nil || start.hasPrefix("I'") else { return [] }
                return ["\(first), \(start.hasPrefix("I") && start != "It" ? String(rest) : rest.prefix(1).lowercased() + rest.dropFirst())."]
            }
        }
        return []
    }
}

private extension String {
    func capitalized(first: Bool) -> String { prefix(1).uppercased() + dropFirst() }
    func replacingCharacters(in range: Range<String.Index>, with text: String) -> String {
        var copy = self
        copy.replaceSubrange(range, with: text)
        return copy
    }
}
