import Foundation

/// Reads the built-in exercise lists. A line starting with `#` begins a topic.
enum ContentParser {
    /// `# Topic :: instruction`, then `level | question with ___ | English | answer / answer | note`.
    /// An answer starting with `!` needs its accents, because leaving them out makes another word.
    static func drills(_ text: String, section: Section) -> [Entry] {
        lines(text).map { topic, instruction, fields in
            let strict = fields[3].hasPrefix("!")
            let accepted = Word.split(strict ? String(fields[3].dropFirst()) : fields[3])
            let id = "\(section.rawValue)/\(topic)/\(fields[1])"
            return Entry(id: id, section: section, topic: topic, level: level(fields[0]), content: .drill(Exercise(
                id: id, instruction: instruction, prompt: fields[1], detail: fields[2].isEmpty ? nil : fields[2],
                answer: accepted.joined(separator: " / "), accepted: accepted, answerLanguage: .french,
                note: fields.count > 4 ? fields[4] : nil, precision: strict ? .accents : .form,
                // A whole sentence is checked like one: inner punctuation and hyphens are ignored.
                isSentence: accepted[0].hasSuffix(".") || accepted[0].hasSuffix("?"))))
        }
    }

    /// `# Topic`, then `level | French | English | note | skills`. In sentences, `[a;b]` offers a choice.
    static func translations(_ text: String, section: Section, areSentences: Bool = false) -> [Entry] {
        lines(text).map { topic, _, fields in
            let french = Word.split(fields[1]).flatMap(expand), english = Word.split(fields[2]).flatMap(expand)
            return Entry(id: "\(areSentences ? "sentence" : "word")/\(french[0])", section: section, topic: topic, level: level(fields[0]),
                         content: .translation(french: french, english: english, isSentence: areSentences),
                         note: fields.count > 3 && !fields[3].isEmpty ? fields[3] : nil,
                         skills: fields.count > 4 ? skills(fields[4]) : nil,
                         // New sentences take turns between grammar points rather than themes.
                         strand: fields.count > 4 ? skills(fields[4]).first : nil)
        }
    }

    /// Every version of a sentence, the first choices first.
    static func expand(_ text: String) -> [String] {
        guard let open = text.firstIndex(of: "["), let close = text[open...].firstIndex(of: "]") else {
            return [text.split(separator: " ").joined(separator: " ")]
        }
        return text[text.index(after: open)..<close].split(separator: ";", omittingEmptySubsequences: false)
            .flatMap { expand(text[..<open] + String($0) + text[text.index(after: close)...]) }
    }

    static func skills(_ list: String) -> [String] { list.components(separatedBy: ", ").filter { !$0.isEmpty } }

    static func level(_ name: String) -> Level {
        guard let level = Level(name: name) else { fatalError("Unknown level in built-in content: \(name)") }
        return level
    }

    static func lines(_ text: String) -> [(topic: String, instruction: String, fields: [String])] {
        var topic = "", instruction = ""
        return text.split(separator: "\n").compactMap { raw in
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("#") {
                let parts = line.dropFirst().components(separatedBy: "::").map { $0.trimmingCharacters(in: .whitespaces) }
                topic = parts[0]
                instruction = parts.count > 1 ? parts[1] : ""
                return nil
            }
            return line.isEmpty ? nil : (topic, instruction, line.components(separatedBy: "|").map { $0.trimmingCharacters(in: .whitespaces) })
        }
    }
}
