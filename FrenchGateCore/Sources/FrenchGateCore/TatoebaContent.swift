import Foundation

/// About two thousand sentences from tatoeba.org (CC BY 2.0 FR), chosen by `tools/build_sentences.py`.
public enum TatoebaContent {
    /// The licence asks for this to be shown in the app.
    public static let credit = "Most sentences come from Tatoeba, written and translated by its volunteers, under the CC BY 2.0 FR licence. Some were given extra accepted answers."
    public static let website = URL(string: "https://tatoeba.org")!
    public static let licence = URL(string: "https://creativecommons.org/licenses/by/2.0/fr/")!

    /// Each line: Tatoeba number, level, topic, French, English, skills, and "tu" or "vous" when only that one is accepted.
    static let entries: [Entry] = {
        let corrections = Self.corrections
        return lines(of: "sentences").map { line in
            let fields = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            let skills = ContentParser.skills(fields[5])
            let person = fields[6].isEmpty ? nil : fields[6]
            var french = Word.split(fields[3]), english = Word.split(fields[4])
            corrections[fields[0]]?.apply(french: &french, english: &english, person: person)
            return Entry(
                id: "sentence/t\(fields[0])", section: .sentences, topic: fields[2], level: ContentParser.level(fields[1]),
                content: .translation(french: french, english: english, isSentence: true),
                skills: skills, strand: skills.first, hint: person.map { "Use “\($0)”" })
        }
    }()

    /// Answers written for this app, and mistakes taken out of the originals.
    struct Correction {
        var first: [String] = [], french: [String] = [], english: [String] = [], removed: Set<String> = []

        func apply(french list: inout [String], english other: inout [String], person: String?) {
            func fits(_ text: String) -> Bool { person == nil || [nil, person].contains(Exercise.person(text)) }
            var seen = Set<String>()
            list = (first.filter(fits) + list + french.filter(fits)).filter { !removed.contains($0) && seen.insert($0).inserted }
            other += english.filter { !other.contains($0) }
        }
    }

    /// Each line: `Tatoeba number|more French|more English|French to take out`. "^" puts an answer first.
    static let corrections: [String: Correction] = {
        var result: [String: Correction] = [:]
        for line in lines(of: "more_answers") where !line.hasPrefix("#") {
            let fields = line.components(separatedBy: "|")
            func field(_ index: Int) -> [String] {
                index < fields.count ? Word.split(fields[index]).flatMap(ContentParser.expand) : []
            }
            var correction = result[fields[0]] ?? Correction()
            correction.first += field(1).filter { $0.hasPrefix("^") }.map { String($0.dropFirst()) }
            correction.french += field(1).filter { !$0.hasPrefix("^") }
            correction.english += field(2)
            correction.removed.formUnion(field(3))
            result[fields[0]] = correction
        }
        return result
    }()

    static func lines(of file: String) -> [Substring] {
        guard let url = Bundle.module.url(forResource: file, withExtension: "tsv"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { fatalError("The built-in sentences are missing") }
        return text.split(separator: "\n")
    }
}
