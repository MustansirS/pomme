import Foundation

/// Finds French slang in a sentence, so the app can point it out.
public enum Slang {
    /// Where the slang words and phrases are, in order.
    public static func ranges(in text: String) -> [Range<String.Index>] { matches(slang, in: text) }

    public static func words(in text: String) -> [String] { ranges(in: text).map { text[$0].lowercased() } }

    static func isSlang(_ text: String) -> Bool { !ranges(in: text).isEmpty }

    /// Relaxed words that anyone might use, but not in a formal letter.
    static func isCasual(_ text: String) -> Bool { !matches(casual, in: text).isEmpty }

    private static let slang = expression([
        "boss(?:e|es|ent|é|er)", "boulots?", "bagnoles?", "fric", "godasses?", "mecs?", "gars", "gosses?", "nanas?", "jules", "potes?", "flics?",
        "crevée?s?", "trucs?", "bouquins?", "hosto", "trouille", "costards?", "fringues", "planquée?s?", "virée?s?", "virer", "marrée?s?",
        "éclatée?s?", "s['’]éclater?", "l['’]éclate", "à la bourre", "boule à z", "ras[- ]le[- ]bol", "le pied", "grouille[sz]?(?:-(?:toi|vous))?",
        "fiche[sz]? le camp",
        // "Un type" is a guy, but "un type de pain" is a kind of bread.
        "types?(?! d(?:e|es|u)\\b| d['’])",
        // Pinching a bag is slang. What a bee does is not.
        "piqué(?= (?:tout |toute )?(?:mon|ma|mes|ton|ta|tes|son|sa|ses|notre|nos|votre|vos|leurs?|la|le|les|un|une)\\b)", "piqué(?= l['’])",
    ])

    private static let casual = expression([
        "dico", "marre", "ordi", "appart", "expo", "pub", "sympas?", "super", "chouettes?", "marrante?s?", "rigol(?:er|o|os|ote)", "bluffante?s?", "barbante?s?", "gamine?s?",
    ])

    private static func expression(_ patterns: [String]) -> NSRegularExpression {
        try! NSRegularExpression(pattern: "\\b(?:\(patterns.joined(separator: "|")))(?!\\w)", options: .caseInsensitive)
    }

    private static func matches(_ expression: NSRegularExpression, in text: String) -> [Range<String.Index>] {
        expression.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap { Range($0.range, in: text) }
    }
}

extension Exercise {
    /// The slang in the French sentence on screen: the question itself, or the right answer to it.
    public func slang(in answer: String) -> [String] {
        guard isTranslatedSentence else { return [] }
        return Slang.words(in: answerLanguage == .french ? answer : prompt)
    }
}
