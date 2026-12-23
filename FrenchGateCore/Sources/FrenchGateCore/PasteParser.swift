import Foundation

/// Reads words pasted one per line as `french = english`.
public enum PasteParser {
    public enum Problem: Equatable, Sendable {
        case missingEquals, tooManyEquals, missingFrench, missingEnglish
        /// The same French word is already in the list, or earlier in the paste.
        case duplicate
    }

    public struct Line: Identifiable, Equatable, Sendable {
        /// Line number in the pasted text, starting at 1.
        public let id: Int
        public let text: String
        public let french: [String]
        public let english: [String]
        public let problem: Problem?

        public var word: Word? { problem == nil ? Word(french: french, english: english) : nil }
    }

    /// One result per non-blank line, good or bad, for the preview.
    public static func parse(_ text: String, existing: [Word] = []) -> [Line] {
        var known = Set(existing.flatMap(\.french).map(Phrase.tidy))
        return text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
            .enumerated()
            .compactMap { index, raw in
                let line = raw.trimmingCharacters(in: .whitespaces)
                guard !line.isEmpty else { return nil }
                let sides = line.split(separator: "=", omittingEmptySubsequences: false).map(String.init)
                let french = usable(sides[0])
                let english = sides.count > 1 ? usable(sides[1]) : []

                let problem: Problem?
                if sides.count < 2 { problem = .missingEquals }
                else if sides.count > 2 { problem = .tooManyEquals }
                else if french.isEmpty { problem = .missingFrench }
                else if english.isEmpty { problem = .missingEnglish }
                else if french.map(Phrase.tidy).contains(where: known.contains) { problem = .duplicate }
                else { problem = nil }

                if problem == nil { known.formUnion(french.map(Phrase.tidy)) }
                return Line(id: index + 1, text: line, french: french, english: english, problem: problem)
            }
    }

    private static func usable(_ side: String) -> [String] {
        Word.split(side).filter { !Phrase.tidy($0).isEmpty }
    }
}
