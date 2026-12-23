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

    /// How forgiving the checking is. No setting refuses correct French.
    public enum Strictness: String, CaseIterable, Identifiable, Sendable {
        case relaxed, normal, strict
        public var id: Self { self }
        public var name: String { rawValue.capitalized }
    }

    public var strictness: Strictness {
        get { strictAccents ? .strict : allowTypos ? .relaxed : .normal }
        set { (strictAccents, allowTypos) = (newValue == .strict, newValue == .relaxed) }
    }
}

public enum Verdict: Equatable, Sendable {
    /// Something forgiven, which the screen should still point out.
    public enum Slip: Equatable, Sendable { case accent, typo, article }
    public enum Mistake: Equatable, Sendable {
        case accent, article, different
        /// Fine when speaking, but not in writing: "J'aime pas".
        case spoken
    }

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

    /// - Parameter isExact: the exact form is the point of the question, so slips are not forgiven.
    /// - Parameter otherAnswers: answers of every *other* word in the user's lists, in the
    ///   same language. A typo that lands on one of these is never forgiven.
    public func check(
        _ typed: String,
        accepted: [String],
        language: Language,
        isSentence: Bool = false,
        isExact: Bool = false,
        otherAnswers: [String] = []
    ) -> Verdict {
        let input = Phrase(typed, language: language, isSentence: isSentence)
        var best: (rank: Int, verdict: Verdict)?
        for answer in accepted {
            let candidate = grade(input, against: answer, language: language, isSentence: isSentence, isExact: isExact, others: otherAnswers)
            if best == nil || candidate.rank < best!.rank { best = candidate }
            if best?.rank == 0 { break }
        }
        if isSentence, case .wrong(_, .different) = best?.verdict { return .wrong(answer: closest(to: typed, among: accepted, language: language), mistake: .different) }
        return best?.verdict ?? .wrong(answer: "", mistake: .different)
    }

    /// The accepted answer that needs the fewest changes, or the first if nothing is close.
    private func closest(to typed: String, among accepted: [String], language: Language) -> String {
        let words = Phrase.words(of: typed, language: language)
        let ranked = accepted.map { answer in
            let wanted = Phrase.words(of: answer, language: language)
            return (answer, AnswerDiff.distance(words, wanted), wanted.count)
        }
        guard let best = ranked.min(by: { $0.1 < $1.1 }), best.1 < Double(max(best.2, words.count)) * 0.8 else { return accepted.first ?? "" }
        return best.0
    }

    private func grade(
        _ input: Phrase, against answer: String, language: Language, isSentence: Bool, isExact: Bool, others: [String]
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
            } else if isSentence, !isExact, rules.strictness != .strict {
                guard let slip = slip(in: input, expected, language: language) else { return different }
                slips.append(slip)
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

    /// What to forgive in a sentence: wrong accents, a missing space, or a mistyped word (two when relaxed).
    private func slip(in input: Phrase, _ expected: Phrase, language: Language) -> Verdict.Slip? {
        let typed = Self.fold(input.body), wanted = Self.fold(expected.body)
        if typed == wanted { return .accent }
        if typed.filter(\.isLetter) == wanted.filter(\.isLetter) { return .typo }
        guard input.words.count == expected.words.count else { return nil }
        let differing = zip(input.words, expected.words).filter { Self.fold($0) != Self.fold($1) }
        guard differing.count <= (rules.strictness == .relaxed ? 2 : 1) else { return nil }
        let known = language == .french ? KnownWords.french : KnownWords.english
        let areTypos = differing.allSatisfy { typed, wanted in
            guard wanted.count >= 4, !known.contains(typed) else { return false }
            let a = Self.fold(typed), b = Self.fold(wanted)
            // "chiens" for "chien" is grammar, not a slip of the finger.
            let endings = language == .french ? ["e", "s", "x", "es"] : ["s", "d", "ed", "es"]
            guard !endings.contains(where: { a + $0 == b || b + $0 == a }) else { return false }
            return Self.isOneEditApart(Array(a), Array(b), forgivingAccents: false) || Self.isSwap(Array(a), Array(b))
        }
        return areTypos ? .typo : nil
    }

    /// Two neighbouring letters the wrong way round.
    private static func isSwap(_ a: [Character], _ b: [Character]) -> Bool {
        guard a.count == b.count else { return false }
        let off = a.indices.filter { a[$0] != b[$0] }
        return off.count == 2 && off[1] == off[0] + 1 && a[off[0]] == b[off[1]] && a[off[1]] == b[off[0]]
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

    /// The words of a sentence as they are compared, so "don't" is "do" and "not".
    static func words(of text: String, language: Language) -> [String] {
        loosen(tidy(text), language: language).split { $0 == " " || $0 == "'" }.map(String.init)
    }

    private static let numbers: [Language: [String: String]] = {
        let values = [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 30, 40, 50, 60, 70, 80, 90].map(String.init)
        func table(_ names: String) -> [String: String] { Dictionary(uniqueKeysWithValues: zip(values, names.split(separator: ",").map(String.init))) }
        return [
            .french: table("deux,trois,quatre,cinq,six,sept,huit,neuf,dix,onze,douze,treize,quatorze,quinze,seize,dix sept,dix huit,dix neuf,vingt,trente,quarante,cinquante,soixante,soixante dix,quatre vingts,quatre vingt dix"),
            .english: table("two,three,four,five,six,seven,eight,nine,ten,eleven,twelve,thirteen,fourteen,fifteen,sixteen,seventeen,eighteen,nineteen,twenty,thirty,forty,fifty,sixty,seventy,eighty,ninety"),
        ]
    }()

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
        return result.split(separator: " ").map { numbers[language]?[String($0)] ?? String($0) }.joined(separator: " ")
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
