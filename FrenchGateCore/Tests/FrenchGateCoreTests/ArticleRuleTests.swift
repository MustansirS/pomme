import XCTest
@testable import FrenchGateCore

final class ArticleRuleTests: XCTestCase {
    private let questions = ArticleRules.entries.map { $0.exercise(toFrench: true) }

    private func sentence(_ exercise: Exercise, _ answer: String? = nil) -> String {
        let c = exercise.completed(with: answer)
        return c.before + c.link + c.after
    }

    func testEveryQuestionHasItsRuleAndItsAnswers() throws {
        XCTAssertEqual(ArticleRules.topics.count, 2)
        XCTAssertGreaterThan(questions.count, 100)
        XCTAssertEqual(Set(questions.map(\.id)).count, questions.count)
        for exercise in questions {
            XCTAssertNotNil(ArticleRule.of(exercise), exercise.id)
            XCTAssertTrue(Set(exercise.accepted).isSubset(of: exercise.choices), "\(exercise.id) \(exercise.choices)")
            XCTAssertNil(VerbLinks.of(exercise, answer: exercise.answer), "only one explanation at a time")
            XCTAssertFalse(sentence(exercise).contains("  ") || sentence(exercise).contains("' "), sentence(exercise))
            // The sentence that is read aloud is the one that is shown.
            XCTAssertEqual(exercise.answerToSay(), sentence(exercise))
        }
        for rule in ArticleRules.topics.flatMap(\.rules) {
            XCTAssertFalse(rule.example.english.isEmpty || rule.contrast.english.isEmpty, rule.id)
            XCTAssertTrue(rule.example.french.pieces.contains(where: \.isMarked) && rule.contrast.french.pieces.contains(where: \.isMarked), rule.id)
            XCTAssertGreaterThanOrEqual(questions.count { ArticleRule.of($0) == rule }, 3, rule.id)
        }
        // Tapping the same button every time must not pay off.
        for topic in ArticleRules.topics {
            let answers = Dictionary(grouping: questions.filter { $0.id.contains(topic.name) }, by: { $0.accepted[0] })
            XCTAssertTrue(answers.values.allSatisfy { $0.count * 2 < questions.count { $0.id.contains(topic.name) } })
        }
    }

    func testChoicesGiveNothingAway() throws {
        func question(_ start: String) throws -> Exercise { try XCTUnwrap(questions.first { $0.prompt.hasPrefix(start) }) }
        XCTAssertEqual(try question("Veux-tu un verre").choices, ["d'", "de l'", "des"])
        XCTAssertEqual(try question("Je veux ___ lait").choices, ["de", "du", "de la", "des"])
        XCTAssertEqual(try question("Il revient ___ États").choices, ["d'", "de l'", "des"])
        XCTAssertEqual(try question("Je vais ___ école").choices, ["à", "à l'", "aux"])
        XCTAssertEqual(sentence(try question("Veux-tu un verre")), "Veux-tu un verre d'eau ?")
        let ideas = try question("Tu as ___ bonnes")
        XCTAssertEqual(sentence(ideas, "des"), "Tu as des bonnes idées.")
        XCTAssertEqual(sentence(ideas, "du"), "Tu as de bonnes idées.")
    }

    func testItIsPartOfGrammar() {
        let entries = Catalog.entries(for: .deOrDu, level: .c1)
        XCTAssertEqual(entries.count, questions.count)
        XCTAssertTrue(entries.allSatisfy { $0.section == .grammar && $0.skills == [$0.topic] })
        XCTAssertGreaterThan(Catalog.entries(for: .deOrDu, level: .a1).count, 20)
    }
}
