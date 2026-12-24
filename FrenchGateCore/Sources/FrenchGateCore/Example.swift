import Foundation

/// A word at work in a sentence.
public struct Example: Hashable, Sendable {
    /// The French sentence in three parts, with the word in the middle.
    public let before: String, word: String, after: String
    public let english: String

    public var french: String { before + word + after }

    init(marked: String, english: String) {
        let parts = marked.components(separatedBy: "*")
        (before, word, after) = parts.count == 3 ? (parts[0], parts[1], parts[2]) : ("", "", parts.joined())
        self.english = english
    }
}

extension Catalog {
    /// Two sentences for every single word the app asks. Nothing for other exercises.
    public static func examples(for id: String) -> [Example] {
        guard let line = exampleLines[id[...]] else { return [] }
        let fields = line.components(separatedBy: "|")
        return stride(from: 1, to: fields.count - 1, by: 2).map { Example(marked: fields[$0], english: fields[$0 + 1]) }
    }

    /// Each line: `word's id|French with the word between stars|English|French|English`.
    static let exampleLines: [Substring: Substring] = Dictionary(
        TatoebaContent.lines(of: "examples").filter { !$0.hasPrefix("#") }.map { ($0.prefix { $0 != "|" }, $0) },
        uniquingKeysWith: { first, _ in first })
}
