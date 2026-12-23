import XCTest
@testable import FrenchGateCore

final class PronunciationTests: XCTestCase {
    private let everything = Section.withContent.flatMap { section in
        Catalog.entries(for: SessionType(section: section) {
            $0.verbs = VerbOptions(practice: Set(VerbOptions.Practice.allCases))
        }, level: .c1)
    }

    private func said(_ prompt: String) throws -> String {
        try XCTUnwrap(everything.map { $0.exercise(toFrench: true) }.first { $0.prompt == prompt }, prompt).answerToSay()
    }

    func testGapsAreReadAsWholePhrases() throws {
        for (prompt, spoken) in [
            "___ chien": "le chien", "___ ami": "un ami", "J'habite ___ Paris.": "J'habite à Paris.",
            "Nous allons ___ école. (to the)": "Nous allons à l'école.", "Tu veux ___ manger ?": "Tu veux manger ?",
            "Elle aime la robe. Elle ___ aime.": "Elle aime la robe. Elle l'aime.",
            "Si nous étions riches, nous ___. (voyager)": "Si nous étions riches, nous voyagerions.",
            "Je reste ici ___ il pleut. (because)": "Je reste ici parce qu'il pleut.",
            "lent → ___": "lentement", "Je mange. (bien)": "Je mange bien.", "je + craindre": "je crains",
        ] { XCTAssertEqual(try said(prompt), spoken) }
    }

    func testTheAnswerIsNeverSpokenEarly() throws {
        for entry in everything {
            let toFrench = entry.exercise(toFrench: true), toEnglish = entry.exercise(toFrench: false)
            XCTAssertNil(toFrench.questionToSay, entry.id)
            XCTAssertEqual(toEnglish.questionToSay == nil, toEnglish.answerLanguage == .french, entry.id)
            for text in [toFrench.answerToSay(), toEnglish.answerToSay()] {
                XCTAssertFalse(text.isEmpty || text.contains { "_/()→+[]".contains($0) } || text.contains("  "), "\(entry.id): \(text)")
            }
        }
    }

    func testARightAnswerIsReadBackAsGiven() {
        let exercise = Entry(id: "sentence/x", section: .sentences, topic: "", level: .a1, content: .translation(
            french: ["Tu viens ?", "Vous venez ?"], english: ["Are you coming?"], isSentence: true)).exercise(toFrench: true)
        XCTAssertEqual(exercise.answerToSay(after: .correct(spelling: "Vous venez ?", slips: [])), "Vous venez ?")
        XCTAssertEqual(exercise.answerToSay(after: .wrong(answer: "Vous venez ?", mistake: .different)), "Vous venez ?", "the closest answer, as shown on screen")
    }
}
