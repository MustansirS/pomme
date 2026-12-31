import Foundation

/// The forms of an adjective, or of a word for a person, such as "vieux", "vieille" and "vieil".
/// Most English words don't tell which one is meant, so each is a right answer.
enum WordGender {
    private struct Form {
        /// The usual one first.
        let spellings: [String]
        let label: String
    }

    private static let byWord: [String: [Form]] = {
        var result: [String: [Form]] = [:]
        for line in TatoebaContent.lines(of: "genders") where !line.hasPrefix("#") {
            let fields = line.components(separatedBy: "|")
            var forms = [Form(spellings: Word.split(fields[0]), label: "masculine")]
            forms.append(Form(spellings: Word.split(fields[1]), label: "feminine" + (fields.count > 3 ? ", \(fields[3])" : "")))
            if fields.count > 2, !fields[2].isEmpty { forms.append(Form(spellings: [fields[2]], label: "masculine, before a vowel sound")) }
            for word in forms.flatMap(\.spellings) { result[word] = forms }
        }
        return result
    }()

    static var words: [String] { Array(byWord.keys) }

    /// The words themselves, and then their other forms.
    static func withOthers(_ french: [String]) -> [String] {
        var seen = Set<String>()
        return (french + french.flatMap { byWord[$0]?.flatMap(\.spellings) ?? [] }).filter { seen.insert($0).inserted }
    }

    static func others(than matched: String, in accepted: [String]) -> [Alternative] {
        guard accepted.contains(matched), let forms = byWord[matched] else { return [] }
        return forms.filter { !$0.spellings.contains(matched) }.map { Alternative(text: $0.spellings[0], label: $0.label) }
    }

    static func feminine(of word: String) -> [String] {
        guard let forms = byWord[word], forms[0].spellings.contains(word) else { return [] }
        return forms[1].spellings
    }
}
