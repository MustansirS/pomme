import Foundation

/// Compares something said with what was expected, by sound: "parle" and "parlent" can't be told apart by ear.
public enum Spoken {
    public struct Line: Sendable {
        public let say: String
        /// What the app listens for. In a trick it differs from what is said, and the app should notice.
        public let expected: String
        public var isTrick: Bool { say != expected }

        init(_ say: String, expecting expected: String? = nil) {
            self.say = say
            self.expected = expected ?? say
        }

        /// Whether the app got it right, given what it heard. Hearing nothing at all is never right.
        public func isUnderstood(_ heard: String) -> Bool {
            heard.contains { !$0.isWhitespace } && matches(heard, expected) != isTrick
        }
    }

    /// For trying out how well a phone understands its user.
    public static let lines = [
        Line("bonjour"), Line("le chat"), Line("la maison"), Line("une pomme"), Line("la livre", expecting: "le livre"),
        Line("les cheveux"), Line("beaucoup"), Line("nous parlons"), Line("ils ont"), Line("un chien", expecting: "un chat"),
        Line("j'écris"), Line("Je voudrais un café."), Line("Il fait froid ce matin."), Line("Je suis allé au marché.", expecting: "Je vais au marché."), Line("Où est la gare ?"),
        Line("Elle n'aime pas le fromage."), Line("Nous avons mangé au restaurant hier soir."), Line("Elle aime le café.", expecting: "Elle n'aime pas le café."),
        Line("Je ne comprends pas la question."), Line("Est-ce que tu aimes lire ?"),
    ]

    public static func matches(_ heard: String, _ expected: String) -> Bool { sound(heard) == sound(expected) }

    static func words(_ text: String) -> [String] { text.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init) }

    /// Roughly how a text sounds. Only good for comparing: digits stand for sounds that take several letters to write.
    static func sound(_ text: String) -> String { words(text).map(soundOfWord).joined() }

    private static let special = ["est": "é", "et": "é", "es": "é", "c": "s", "eu": "u",
                                  "les": "lé", "des": "dé", "mes": "mé", "tes": "té", "ses": "sé", "ces": "sé"]
    private static let soundedEr: Set = ["hiver", "amer", "cher", "fier", "mer", "fer", "ver", "hier", "enfer"]

    private static let vowel = "[aeiouéèê]"
    private static let nasal = "(?![aeiouéèênm])"
    private static let rules: [(pattern: String, sound: String)] = [
        ("ch", "7"), ("ph", "f"), ("h", ""), ("œu", "eu"), ("œ", "é"), ("[âà]", "a"), ("[îï]", "i"), ("[ôö]", "o"), ("[ûùü]", "u"),
        ("ç", "ss"), ("qu?", "k"), ("gn", "6"), ("g(?=[eéèêiy])", "j"), ("gu(?=[eéèêi])", "g"), ("je(?=[ao])", "j"),
        ("tion", "ssion"), ("c(?=[eéèêiy])", "ss"), ("c", "k"), ("y", "i"), ("(?<=\(vowel))s(?=\(vowel))", "z"),
        ("ez$", "é"), ("(?<=.)[sx]$", ""),
        ("oin\(nasal)", "w3"), ("ien\(nasal)", "i3"), ("(ain|aim|ein|in|im|un|um)\(nasal)", "3"), ("(an|am|en|em)\(nasal)", "1"), ("(on|om)\(nasal)", "4"),
        ("eau|au", "o"), ("et$", "é"), ("ai|ei|è|ê", "é"), ("oi", "wa"), ("ou", "8"), ("eu", "2"),
        ("([a-z])\\1", "$1"), ("ée$", "é"), ("(?<=..)e$|(?<=.)[tdgpz]+$", ""),
    ]

    private static func soundOfWord(_ word: String) -> String {
        if let sound = special[word] { return sound }
        var result = word
        // "-ent" is silent in "ils parlent", but not in "souvent".
        if word.hasSuffix("ent"), FormIndex.has(word, row: 5) { result = String(word.dropLast(2)) }
        if word.count > 3, word.hasSuffix("er"), !soundedEr.contains(word) { result = word.dropLast(2) + "é" }
        for rule in rules { result = result.replacingOccurrences(of: rule.pattern, with: rule.sound, options: .regularExpression) }
        return result
    }
}
