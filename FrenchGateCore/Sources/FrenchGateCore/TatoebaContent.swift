import Foundation

/// About two thousand sentences from tatoeba.org (CC BY 2.0 FR), chosen by `tools/build_sentences.py`.
public enum TatoebaContent {
    /// The licence asks for this to be shown in the app.
    public static let credit = "Most sentences come from Tatoeba, written and translated by its volunteers, under the CC BY 2.0 FR licence. Some were given extra accepted answers."
    public static let website = URL(string: "https://tatoeba.org")!
    public static let licence = URL(string: "https://creativecommons.org/licenses/by/2.0/fr/")!

    /// Each line: Tatoeba number, level, topic, French, English, skills, and "tu" or "vous" when only that one is accepted.
    static let entries: [Entry] = {
        guard let url = Bundle.module.url(forResource: "sentences", withExtension: "tsv"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { fatalError("The built-in sentences are missing") }
        return text.split(separator: "\n").map { line in
            let fields = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            let skills = ContentParser.skills(fields[5])
            return Entry(
                id: "sentence/t\(fields[0])", section: .sentences, topic: fields[2], level: ContentParser.level(fields[1]),
                content: .translation(french: Word.split(fields[3]), english: Word.split(fields[4]), isSentence: true),
                skills: skills, strand: skills.first, hint: fields[6].isEmpty ? nil : "Use “\(fields[6])”")
        }
    }()
}
