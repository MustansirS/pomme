import XCTest
@testable import FrenchGateCore

final class VerbLinkTests: XCTestCase {
    private let everything = VerbLinks.entries(Set(Verb.Kind.allCases), level: .c1)

    func testEveryQuestionFitsItsVerb() throws {
        XCTAssertGreaterThan(everything.count, 150)
        XCTAssertEqual(Set(everything.map(\.id)).count, everything.count)
        XCTAssertEqual(Set(VerbLinks.all.map(\.infinitive)).count, VerbLinks.all.count)
        for entry in everything {
            let exercise = entry.exercise(toFrench: true), verb = try XCTUnwrap(VerbLinks.of(exercise, answer: exercise.answer), entry.id)
            XCTAssertTrue(exercise.choices.contains(exercise.answer), entry.id)
            XCTAssertEqual(exercise.prompt.components(separatedBy: "___").count, 2, entry.id)
            let gap = exercise.prompt.components(separatedBy: "___ ")[1]
            // With "le" or "les" the answer would be "au" or "du", and before a vowel it would be "d'".
            if exercise.answer != "rien" { XCTAssertFalse(gap.hasPrefix("le ") || gap.hasPrefix("les "), entry.id) }
            if exercise.answer == "de" { XCTAssertFalse("aeiouyéèêhà".contains(gap.first!), entry.id) }
            if exercise.answer != "rien" { XCTAssertTrue(verb.links.contains(exercise.answer) || verb.tip?.contains("“") == true || verb.tip?.contains("\"\(exercise.answer)\"") == true, entry.id) }
            XCTAssertEqual(Catalog.section(ofExercise: entry.id), .verbs)
            XCTAssertEqual(Catalog.skills(forExercise: entry.id), entry.skills)
        }
    }

    func testBracketsAndMeanings() throws {
        let brackets = ["penser": "(– / à / de)", "commencer": "(à / par)", "jouer": "(à / de)", "essayer": "(de)", "tenir": "(– / à / de)", "permettre": "(à / de)"]
        for (verb, text) in brackets { XCTAssertEqual(VerbLinks.of(verb)?.inBrackets, text, verb) }
        XCTAssertNil(try XCTUnwrap(VerbLinks.of("écouter")).inBrackets)
        XCTAssertNil(VerbLinks.of("manger"))
        XCTAssertEqual(VerbLinks.of("assister à")?.infinitive, "assister")
        XCTAssertEqual(VerbLinks.of("avoir besoin de")?.infinitive, "avoir besoin")
        for verb in ["penser", "permettre", "manquer", "continuer"] { XCTAssertTrue(try XCTUnwrap(VerbLinks.of(verb)).needsExplaining, verb) }
        for verb in ["essayer", "écouter", "aider"] { XCTAssertFalse(try XCTUnwrap(VerbLinks.of(verb)).needsExplaining, verb) }
        XCTAssertEqual(VerbLinks.of("jouer")?.uses[1].text, "jouer d'un instrument")
    }

    func testVerbsAreFoundInSentences() {
        for (text, verb) in [
            "Tu penses à quoi ?": "penser", "Elle tient beaucoup à lui.": "tenir", "Il vient d'arriver.": "venir", "Nous jouons au tennis.": "jouer",
            "Je pense que oui.": nil, "Il a fait une demande de visa.": nil, "J'essaie de dormir.": nil, "Nous servons des boissons.": nil, "Le chat dort.": nil,
        ] as [String: String?] { XCTAssertEqual(VerbLinks.inSentence(text)?.infinitive, verb, text) }
    }

    func testOptionsChooseTheVerbs() {
        let type = SessionType.verbLinks
        XCTAssertEqual(Set(Catalog.entries(for: type, level: .a2).map(\.topic)), [VerbLinks.instruction])
        XCTAssertTrue(VerbLinks.entries([.reflexive], level: .c1).allSatisfy { $0.id.hasPrefix("verb/s") })
        XCTAssertFalse(VerbLinks.entries([.er], level: .a1).contains { $0.id.contains("vouloir") || $0.id.contains("avoir") })
        // Nobody finds these in an exercise they already have.
        XCTAssertFalse(Catalog.entries(for: SessionType(section: .verbs), level: .c1).contains { $0.topic == VerbLinks.instruction })
    }

    func testAnswersAreTappedAndTheSentenceIsCompleted() throws {
        func question(_ start: String) throws -> Exercise { try XCTUnwrap(everything.map { $0.exercise(toFrench: true) }.first { $0.prompt.hasPrefix(start) }) }
        func sentence(_ exercise: Exercise) -> String { let c = exercise.completed(); return c.before + c.link + c.after }
        let radio = try question("J'écoute"), meal = try question("Je viens")
        XCTAssertEqual(radio.answerToSay(), "J'écoute la radio.")
        XCTAssertEqual(sentence(radio), "J'écoute la radio.")
        XCTAssertEqual(sentence(meal), "Je viens de manger.")
        XCTAssertEqual(meal.choices, ["à", "de", "rien"])
        for entry in PrepositionContent.entries {
            XCTAssertEqual(entry.exercise(toFrench: true).choices.isEmpty, entry.topic != "Verbs with à or de", entry.id)
        }
        XCTAssertTrue(Exercise(id: "x", instruction: "Place", prompt: "___", answer: "à", accepted: ["à"], answerLanguage: .french).choices.isEmpty)
    }
}
