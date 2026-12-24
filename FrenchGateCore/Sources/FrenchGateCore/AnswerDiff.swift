import Foundation

/// Compares two sentences word by word, so the screen can show which words were off.
public enum AnswerDiff {
    public struct Piece: Hashable, Sendable {
        /// Includes the space after it, if there is one.
        public let text: String
        public let mark: Mark
        public var isDifferent: Bool { mark == .different }
    }

    public enum Mark: Int, Sendable {
        case same
        /// The right word in another place.
        case moved
        case different
    }

    public static func compare(typed: String, with answer: String, language: Language) -> (typed: [Piece], answer: [Piece]) {
        let mine = pieces(typed, language), theirs = pieces(answer, language)
        let a = mine.flatMap(\.words), b = theirs.flatMap(\.words)
        let kept = common(a, b), moved = moved(a, b, kept)
        func marked(_ pieces: [(text: String, words: [String])], _ kept: Set<Int>, _ moved: Set<Int>) -> [Piece] {
            var index = 0
            return pieces.map { piece in
                let range = index..<(index + piece.words.count)
                index = range.upperBound
                let mark: Mark = range.allSatisfy(kept.contains) ? .same : range.allSatisfy { kept.contains($0) || moved.contains($0) } ? .moved : .different
                return Piece(text: piece.text, mark: mark)
            }
        }
        return (marked(mine, kept.0, moved.0), marked(theirs, kept.1, moved.1))
    }

    /// How far apart two lists of words are. A word that is nearly right counts half.
    static func distance(_ a: [String], _ b: [String]) -> Double {
        var row = (0...b.count).map(Double.init)
        for i in a.indices {
            var previous = row[0]
            row[0] += 1
            for j in b.indices {
                let change = a[i] == b[j] ? 0 : areClose(a[i], b[j]) ? 0.5 : 1
                (previous, row[j + 1]) = (row[j + 1], min(previous + change, row[j] + 1, row[j + 1] + 1))
            }
        }
        return row[b.count]
    }

    private static func areClose(_ a: String, _ b: String) -> Bool {
        let shared = zip(AnswerChecker.fold(a), AnswerChecker.fold(b)).prefix { $0 == $1 }.count
        return shared >= 2 && shared * 2 >= max(a.count, b.count)
    }

    private static func pieces(_ text: String, _ language: Language) -> [(text: String, words: [String])] {
        var chunks: [String] = []
        for word in text.split(separator: " ") {
            var chunk = ""
            for character in word {
                // "l'eau" and "aimes-tu" are two words each, but "don't" is best shown whole.
                if language == .french, character == "-", !chunk.isEmpty { chunks.append(chunk); chunk = "" }
                chunk.append(character)
                if language == .french, "'\u{2019}".contains(character) { chunks.append(chunk); chunk = "" }
            }
            chunks.append(chunk + " ")
        }
        if let last = chunks.last { chunks[chunks.count - 1] = String(last.dropLast()) }
        return chunks.map { ($0, Phrase.words(of: $0, language: language)) }
    }

    /// Words left over in both lists, each paired with one like it.
    private static func moved(_ a: [String], _ b: [String], _ kept: (Set<Int>, Set<Int>)) -> (Set<Int>, Set<Int>) {
        var first = Set<Int>(), second = Set<Int>()
        for i in a.indices where !kept.0.contains(i) {
            guard let j = b.indices.first(where: { !kept.1.contains($0) && !second.contains($0) && a[i] == b[$0] }) else { continue }
            first.insert(i); second.insert(j)
        }
        return (first, second)
    }

    /// The positions, in each list, of the longest run of words they share in order.
    private static func common(_ a: [String], _ b: [String]) -> (Set<Int>, Set<Int>) {
        var table = Array(repeating: Array(repeating: 0, count: b.count + 1), count: a.count + 1)
        for i in a.indices.reversed() {
            for j in b.indices.reversed() { table[i][j] = a[i] == b[j] ? table[i + 1][j + 1] + 1 : max(table[i + 1][j], table[i][j + 1]) }
        }
        var i = 0, j = 0, first = Set<Int>(), second = Set<Int>()
        while i < a.count, j < b.count {
            if a[i] == b[j] {
                first.insert(i); second.insert(j)
                i += 1; j += 1
            } else if table[i + 1][j] >= table[i][j + 1] { i += 1 } else { j += 1 }
        }
        return (first, second)
    }
}
