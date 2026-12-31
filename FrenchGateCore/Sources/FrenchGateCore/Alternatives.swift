import Foundation

/// Another right answer, shown once the user has given theirs.
public struct Alternative: Hashable, Identifiable, Sendable {
    public let text: String
    /// When to say it this way, if that differs.
    public let label: String?
    public var id: String { text }
}

extension Exercise {
    var isTranslatedSentence: Bool { isSentence && id.hasPrefix("sentence/") }

    /// Every accepted wording, with the ones from the sentence lists first.
    var variants: [Variant] {
        guard isTranslatedSentence else { return accepted.map { Variant(text: $0, style: .standard) } }
        guard answerLanguage == .french else { return EnglishVariants.all(accepted, french: prompt) }
        let person = detail.flatMap { hint in ["tu", "vous"].first { hint.contains("“\($0)”") } }
        return SentenceVariants.french(accepted, english: prompt, person: person)
    }

    /// A few other ways to say it that are worth seeing next to `matched`, the best first.
    /// - Parameter isRight: a missed word already shows all its translations, so only its other genders are left to tell.
    public func alternatives(to matched: String, isRight: Bool = true, limit: Int = 4) -> [Alternative] {
        if isTranslatedSentence, answerLanguage == .french {
            let other = SentenceVariants.otherGender(than: matched, among: variants.filter { $0.style <= .casual }.map(\.text))
            return otherWordings(than: matched, limit: other == nil ? limit : limit - 1) + [other].compactMap { $0 }
        }
        if isTranslatedSentence { return others(than: matched, among: variants.map(\.text), limit: limit) }
        if id.hasPrefix("word/") {
            let genders = answerLanguage == .french ? WordGender.others(than: matched, in: accepted) : []
            guard isRight else { return genders }
            let known = Set(WordGender.withOthers([matched]))
            return genders + others(than: matched, among: accepted.filter { !known.contains($0) }, limit: limit)
        }
        guard isRight, choices.isEmpty else { return [] }
        if id.hasPrefix("verb/") { return VerbCatalog.otherForms(than: matched, for: self) }
        // When every accepted answer is shown to someone who missed it, they are all worth seeing.
        return answer == accepted.joined(separator: " / ") ? others(than: matched, among: accepted, limit: limit) : []
    }

    private func others(than matched: String, among texts: [String], limit: Int) -> [Alternative] {
        var shown: Set<String> = [Self.group(matched, answerLanguage)]
        return texts.filter { shown.insert(Self.group($0, answerLanguage)).inserted }.prefix(limit).map { Alternative(text: $0, label: nil) }
    }

    private func otherWordings(than matched: String, limit: Int) -> [Alternative] {
        var shown: Set<String> = [Self.group(matched, answerLanguage)]
        let person = Self.person(matched), curated = Set(accepted)
        let words = Phrase.words(of: matched, language: .french)
        func closeness(_ variant: Variant) -> Double { AnswerDiff.distance(words, Phrase.words(of: variant.text, language: .french)) }
        let usable = variants.filter { $0.style <= .casual }
        let same = usable.filter { Self.person($0.text) == person || person == nil || Self.person($0.text) == nil }
        // Different words teach the most, so they come before a different word order. Slang comes after plain words.
        let synonyms = same.filter { curated.contains($0.text) && !Slang.isSlang($0.text) } + same.filter { curated.contains($0.text) && Slang.isSlang($0.text) }
        let forms = same.filter { !curated.contains($0.text) }.map { ($0, closeness($0)) }.sorted { ($0.0.style, $0.1) < ($1.0.style, $1.1) }.map(\.0)
        let others = usable.filter { variant in !same.contains(variant) }.map { ($0, closeness($0)) }.sorted { ($0.0.style, $0.1) < ($1.0.style, $1.1) }.map(\.0)

        var result: [Variant] = [], slangShown: Set<String> = []
        func take(_ count: Int, from list: [Variant]) {
            var left = count
            for variant in list where left > 0 && result.count < limit {
                // Each slang word is shown once.
                let slang = Slang.words(in: variant.text)
                guard slangShown.isDisjoint(with: slang), shown.insert(Self.group(variant.text, .french)).inserted else { continue }
                slangShown.formUnion(slang)
                result.append(variant)
                left -= 1
            }
        }
        take(limit - 2, from: synonyms)
        take(others.isEmpty ? 2 : 1, from: forms)
        take(1, from: others)
        take(limit, from: synonyms + forms)
        return result.map { variant in
            let other = Self.person(variant.text)
            let label: String? = if Slang.isSlang(variant.text) {
                "slang"
            } else if variant.style == .casual || Slang.isCasual(variant.text) && !Slang.isCasual(matched) {
                "casual"
            } else if person == nil || other == nil || other == person {
                nil
            } else {
                other == "vous" ? "polite, or to several people" : "to someone you know well"
            }
            return Alternative(text: variant.text, label: label)
        }
    }

    /// Whom a sentence speaks to: "tu", "vous", or `nil` if it does not say.
    static func person(_ text: String) -> String? {
        let words = Phrase.words(of: text, language: .french)
        if words.contains(where: { ["tu", "te", "t'", "toi", "ton", "ta", "tes"].contains($0) }) || text.contains(/[Tt]'/) { return "tu" }
        return words.contains { ["vous", "votre", "vos"].contains($0) || $0.hasSuffix("ez") && !["chez", "assez", "nez"].contains($0) } ? "vous" : nil
    }

    /// The same for wordings too alike to list both: "fatigué" and "fatiguée", "ça" and "cela", "he has" and "he's".
    private static func group(_ text: String, _ language: Language) -> String {
        guard language == .french else {
            // "He's left" is read as "he is left", so "he has left" is treated the same.
            return Phrase.words(of: text, language: language).joined(separator: " ")
                .replacingOccurrences(of: #"\b(it|he|she|that|there|what|where|who) has\b"#, with: "$1 is", options: .regularExpression)
        }
        return Phrase.words(of: text, language: language).map { word in
            if ["ça", "cela", "ceci"].contains(word) { return "ca" }
            var plain = AnswerChecker.fold(word)
            while plain.count > 3, let last = plain.last, "esx".contains(last) { plain.removeLast() }
            return plain
        }.joined(separator: " ")
    }
}

/// Words that exist, so that using the wrong one is not mistaken for a typo.
enum KnownWords {
    static let french = collect(.french).union(FormIndex.allForms)
    static let english = collect(.english)

    private static func collect(_ language: Language) -> Set<String> {
        var result = Set<String>()
        for entry in SentenceContent.entries + Catalog.words {
            for text in entry.answers(in: language) {
                for word in text.lowercased().split(whereSeparator: { !$0.isLetter }) { result.insert(String(word)) }
            }
        }
        return result
    }
}
