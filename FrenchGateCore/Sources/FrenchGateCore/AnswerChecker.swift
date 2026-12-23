import Foundation

public struct CheckingRules: Codable, Hashable, Sendable {
    /// When true, a missing accent makes a French answer wrong.
    public var strictAccents: Bool
    /// When true, one wrong, missing or extra letter is forgiven in words of 5+ letters.
    public var allowTypos: Bool
    /// When true, a missing or wrong French article makes the answer wrong.
    public var requireArticle: Bool

    public init(strictAccents: Bool = false, allowTypos: Bool = false, requireArticle: Bool = true) {
        self.strictAccents = strictAccents
        self.allowTypos = allowTypos
        self.requireArticle = requireArticle
    }
}

public enum Verdict: Equatable, Sendable {
    /// Something forgiven, which the screen should still point out.
    public enum Slip: Equatable, Sendable { case accent, typo, article }
    public enum Mistake: Equatable, Sendable { case accent, article, different }

    /// `spelling` is the correct form of the answer that was matched.
    case correct(spelling: String, slips: [Slip])
    /// `answer` is the correct form closest to what was typed.
    case wrong(answer: String, mistake: Mistake)

    public var isCorrect: Bool {
        if case .correct = self { return true }
        return false
    }
}

public struct AnswerChecker: Sendable {
    public var rules: CheckingRules

    public init(rules: CheckingRules = CheckingRules()) {
        self.rules = rules
    }

    /// - Parameter otherAnswers: answers of every *other* word in the user's lists, in the
    ///   same language. A typo that lands on one of these is never forgiven.
    public func check(
        _ typed: String,
        accepted: [String],
        language: Language,
        isSentence: Bool = false,
        otherAnswers: [String] = []
    ) -> Verdict {
        let input = Phrase(typed, language: language, isSentence: isSentence)
        var best: (rank: Int, verdict: Verdict)?
        for answer in accepted {
            let candidate = grade(input, against: answer, language: language, isSentence: isSentence, others: otherAnswers)
            if best == nil || candidate.rank < best!.rank { best = candidate }
        }
        return best?.verdict ?? .wrong(answer: "", mistake: .different)
    }

    private func grade(
        _ input: Phrase, against answer: String, language: Language, isSentence: Bool, others: [String]
    ) -> (rank: Int, verdict: Verdict) {
        let expected = Phrase(answer, language: language, isSentence: isSentence)
        let different = (rank: 12, verdict: Verdict.wrong(answer: answer, mistake: .different))
        guard !input.body.isEmpty else { return different }

        // Accents are only ever strict for French; "cafe" is fine in English.
        let strictAccents = rules.strictAccents && language == .french
        var slips: [Verdict.Slip] = []

        if input.body != expected.body {
            if Self.matches(input.body, expected.body, forgivingAccents: true) {
                if strictAccents { return (11, .wrong(answer: answer, mistake: .accent)) }
                slips.append(.accent)
            } else if Self.fold(input.body) == Self.fold(expected.body), strictAccents || !rules.allowTypos {
                // Right letters, but an accent that is wrong or does not belong.
                return (11, .wrong(answer: answer, mistake: .accent))
            } else if rules.allowTypos,
                      isForgivableTypo(input, expected, forgivingAccents: !strictAccents,
                                       language: language, others: others) {
                slips.append(.typo)
            } else {
                return different
            }
        }

        if language == .french, input.article != expected.article {
            if rules.requireArticle { return (10, .wrong(answer: answer, mistake: .article)) }
            slips.append(.article)
        }
        return (slips.count, .correct(spelling: answer, slips: slips))
    }

    private func isForgivableTypo(
        _ input: Phrase, _ expected: Phrase, forgivingAccents: Bool, language: Language, others: [String]
    ) -> Bool {
        let typedWords = input.words, expectedWords = expected.words
        guard typedWords.count == expectedWords.count else { return false }

        let differing = zip(typedWords, expectedWords).filter {
            !Self.matches($0, $1, forgivingAccents: forgivingAccents)
        }
        guard differing.count == 1, let (typed, wanted) = differing.first,
              wanted.filter(\.isLetter).count >= 5,
              Self.isOneEditApart(Array(typed), Array(wanted), forgivingAccents: forgivingAccents)
        else { return false }

        let landings = [Self.fold(input.body), Self.fold(typed)]
        return !others.contains { landings.contains(Self.fold(Phrase($0, language: language).body)) }
    }

    // MARK: Letter comparison

    /// With `forgivingAccents`, a plain letter matches its accented form, but not the reverse.
    private static func matches(_ typed: Character, _ wanted: Character, forgivingAccents: Bool) -> Bool {
        typed == wanted || (forgivingAccents && String(typed) == fold(String(wanted)))
    }

    private static func matches(_ typed: String, _ wanted: String, forgivingAccents: Bool) -> Bool {
        typed.count == wanted.count
            && zip(typed, wanted).allSatisfy { matches($0, $1, forgivingAccents: forgivingAccents) }
    }

    private static func isOneEditApart(
        _ typed: [Character], _ wanted: [Character], forgivingAccents: Bool
    ) -> Bool {
        guard abs(typed.count - wanted.count) <= 1 else { return false }
        let same = { (a: Character, b: Character) in matches(a, b, forgivingAccents: forgivingAccents) }
        let start = zip(typed, wanted).prefix { same($0, $1) }.count
        let typedRest = typed.dropFirst(start), wantedRest = wanted.dropFirst(start)
        // Skip the odd letter on whichever side is longer, or on both; the rest must match.
        let typedTail = typedRest.dropFirst(typed.count >= wanted.count ? 1 : 0)
        let wantedTail = wantedRest.dropFirst(wanted.count >= typed.count ? 1 : 0)
        return typedTail.count == wantedTail.count && zip(typedTail, wantedTail).allSatisfy { same($0, $1) }
    }

    static func fold(_ text: String) -> String {
        text.folding(options: .diacriticInsensitive, locale: Locale(identifier: "en_US_POSIX"))
    }
}

/// Text tidied for comparison, with any leading article separated from the rest.
struct Phrase {
    let article: String?
    let body: String

    /// "aujourd'hui" and "pomme de terre" are split at apostrophes and spaces.
    var words: [String] { body.split { $0 == " " || $0 == "'" }.map(String.init) }

    init(_ text: String, language: Language, isSentence: Bool = false) {
        var tidy = Self.tidy(text)
        if isSentence { tidy = Self.loosen(tidy, language: language) }
        // Longest first, so "de la" is tried before "de". In English these are all optional.
        let openers = language == .french
            ? ["de la ", "de l'", "les ", "des ", "une ", "le ", "la ", "un ", "du ", "l'"]
            : ["the ", "an ", "a ", "to "]
        if let opener = openers.first(where: { tidy.hasPrefix($0) && tidy.count > $0.count }) {
            article = opener.trimmingCharacters(in: .whitespaces)
            body = String(tidy.dropFirst(opener.count))
        } else {
            article = nil
            body = tidy
        }
    }

    /// In a sentence, inner punctuation, hyphens and English contractions make no difference.
    private static func loosen(_ tidy: String, language: Language) -> String {
        var result = tidy.replacingOccurrences(of: "[-,;:!?.\"«»]", with: " ", options: .regularExpression)
        if language == .english {
            for (short, long) in [
                ("can't", "can not"), ("cannot", "can not"), ("won't", "will not"), ("n't", " not"), ("let's", "let us"),
                ("'re", " are"), ("'ve", " have"), ("'ll", " will"), ("i'm", "i am"),
            ] {
                result = result.replacingOccurrences(of: short, with: long)
            }
            // "it's" can only mean "it is" here; "she's" can also mean "she has", so both sides are treated alike.
            result = result.replacingOccurrences(
                of: #"\b(it|he|she|that|there|what|where|who)'s\b"#, with: "$1 is", options: .regularExpression)
            result = result.replacingOccurrences(
                of: #"\b(i|you|he|she|it|we|they)'d\b"#, with: "$1 would", options: .regularExpression)
        }
        return result.split(separator: " ").joined(separator: " ")
    }

    static func tidy(_ text: String) -> String {
        var result = text.precomposedStringWithCanonicalMapping.lowercased()
        // A note such as "you (plural)" helps the reader and is not part of the answer.
        let withoutNotes = result.replacingOccurrences(
            of: #"\([^)]*\)"#, with: " ", options: .regularExpression)
        if withoutNotes.contains(where: \.isLetter) { result = withoutNotes }

        for apostrophe in ["\u{2019}", "\u{2018}", "\u{02BC}", "\u{2032}", "`", "\u{00B4}"] {
            result = result.replacingOccurrences(of: apostrophe, with: "'")
        }
        result = result.replacingOccurrences(of: "œ", with: "oe").replacingOccurrences(of: "æ", with: "ae")
        result = result.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        result = result.replacingOccurrences(of: " ?' ?", with: "'", options: .regularExpression)
        while let last = result.last, last == " " || ".!?,;:…".contains(last) { result.removeLast() }
        return result
    }
}
