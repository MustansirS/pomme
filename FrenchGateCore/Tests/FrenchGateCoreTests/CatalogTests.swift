import XCTest
@testable import FrenchGateCore

final class CatalogTests: XCTestCase {
    private func all(_ section: Section, _ level: Level = .c1) -> [Entry] {
        Catalog.entries(for: SessionType(section: section) {
            $0.verbs = VerbOptions(practice: Set(VerbOptions.Practice.allCases))
        }, level: level)
    }

    func testIDsAreUniqueWithinEachSection() {
        for section in Section.withContent {
            let repeated = Dictionary(grouping: all(section), by: \.id).filter { $1.count > 1 }.keys
            XCTAssertTrue(repeated.isEmpty, "\(section): \(repeated.sorted())")
        }
    }

    func testLevelsScaleEverySection() {
        for section in Section.withContent {
            let counts = Catalog.levels.map { all(section, $0).count }
            print("\(section.rawValue): \(counts)")
            XCTAssertGreaterThanOrEqual(counts[0], 10, "\(section) at A1")
            for (lower, higher) in zip(counts, counts.dropFirst()) {
                XCTAssertGreaterThan(higher, lower, "\(section) adds something at every level")
            }
            guard section != .verbs else { continue }
            for level in Catalog.levels { XCTAssertTrue(all(section, level).allSatisfy { $0.level! <= level }) }
        }
    }

    func testEveryExerciseAcceptsItsOwnAnswers() {
        for entry in Section.withContent.flatMap({ all($0) }) {
            for toFrench in [true, false] {
                let exercise = entry.exercise(toFrench: toFrench)
                XCTAssertFalse(exercise.prompt.isEmpty || exercise.answer.isEmpty || exercise.instruction.isEmpty, entry.id)
                XCTAssertFalse(exercise.accepted.contains { $0.contains("[") || $0.contains("|") || $0.contains("  ") }, entry.id)
                let checker = AnswerChecker(rules: CheckingRules(strictAccents: true))
                for answer in exercise.accepted {
                    let verdict = checker.check(answer, accepted: exercise.accepted, language: exercise.answerLanguage, isSentence: exercise.isSentence)
                    guard case .correct(_, []) = verdict else { XCTFail("\(entry.id): \(answer) → \(verdict)"); continue }
                }
            }
        }
    }

    /// Two entries with the same question but different answers could not be told apart.
    func testQuestionsAreDistinctWithinASection() {
        for section in Section.withContent {
            let exercises = all(section).map { $0.exercise(toFrench: true) }
            let clashes = Dictionary(grouping: exercises) { "\($0.instruction)|\($0.prompt)" }.filter { $1.count > 1 }
            XCTAssertTrue(clashes.isEmpty, "\(section): \(clashes.values.map { $0.map(\.answer) })")
        }
        let french = Dictionary(grouping: all(.sentences).map { $0.exercise(toFrench: false).prompt }) { $0 }.filter { $1.count > 1 }.keys
        XCTAssertTrue(french.isEmpty, "\(french)")
    }

    func testNewSentencesCoverManyGrammarPoints() {
        var generator = SystemRandomNumberGenerator()
        for level in Catalog.levels.dropLast() {
            let chosen = EntrySelector.select(10, from: all(.sentences, level), records: [:], now: Date(), using: &generator)
            XCTAssertGreaterThanOrEqual(Set(chosen.map(\.strand)).count, 6, level.name)
            XCTAssertTrue(chosen.allSatisfy { $0.level == level }, level.name)
        }
    }

    func testTopicsAndMixedAndOwnWords() {
        XCTAssertEqual(Set(Catalog.entries(for: SessionType(section: .nouns) { $0.topics = ["Gender"] }, level: .a1).map(\.topic)), ["Gender"])
        let mixed = Catalog.entries(for: SessionType(section: .mixed) { $0.mixedSections = [.nouns, .sentences] }, level: .a2)
        XCTAssertEqual(Set(mixed.map(\.section)), [.nouns, .sentences])
        let own = Entry(word: Word(french: "le bidule", english: "thingy"), topic: "Mine")
        XCTAssertTrue(Catalog.entries(for: SessionType(), level: .a1, ownWords: [own]).contains(own))
        XCTAssertFalse(Catalog.topics(in: .grammar, level: .a1).contains("If sentences"))
        XCTAssertTrue(Catalog.topics(in: .grammar, level: .a2).contains("If sentences"))
    }

    /// A misspelt skill would never be matched with the rest of the app.
    func testSentencesUseTheSkillsOfOtherSections() {
        let known = Set(Section.withContent.filter { $0 != .sentences }.flatMap { all($0) }.flatMap(\.skills))
        let used = Set(SentenceContent.entries.flatMap(\.skills))
        XCTAssertEqual(used.subtracting(known), [])
        XCTAssertGreaterThan(TatoebaContent.entries.count, 2000)
        XCTAssertEqual(Set(SentenceContent.entries.map(\.topic)).count, 6)
        XCTAssertTrue(Catalog.skills(forExercise: "sentence/Je doute qu'il puisse le faire.").contains("Subjonctif présent"))
    }

    func testHintsShowOnlyWhenAnsweringInFrench() throws {
        let entry = try XCTUnwrap(TatoebaContent.entries.first { $0.hint != nil })
        XCTAssertEqual(entry.exercise(toFrench: true).detail, entry.hint)
        XCTAssertNil(entry.exercise(toFrench: false).detail)
    }

    func testGenderAsksForTheArticleThatShowsIt() throws {
        let gender = all(.nouns).filter { $0.topic == "Gender" }.map { $0.exercise(toFrench: true) }
        for exercise in gender {
            let hidden = exercise.note!.contains("l'")
            XCTAssertEqual(exercise.instruction, hidden ? "Un or une?" : "Le or la?", exercise.prompt)
            XCTAssertTrue((hidden ? ["un", "une"] : ["le", "la"]).contains(exercise.answer))
        }
        XCTAssertEqual(Set(gender.map(\.instruction)).count, 2)
        let dog = try XCTUnwrap(gender.first { $0.prompt == "___ chien" })
        XCTAssertEqual(dog.accepted, ["le", "le chien", "un", "un chien"])
    }

    func testEveryExerciseKnowsItsSection() {
        for section in Section.withContent {
            let entries = all(section)
            let known = entries.filter { Catalog.section(ofExercise: $0.id) == section }.count
            XCTAssertGreaterThan(Double(known), 0.7 * Double(entries.count), "\(section): words may be shared with an earlier section")
            XCTAssertTrue(entries.allSatisfy { Catalog.section(ofExercise: $0.id) != nil })
        }
    }

    func testNounRules() {
        for (noun, plural) in ["cheval": "chevaux", "gâteau": "gâteaux", "jeu": "jeux", "nez": "nez", "prix": "prix", "livre": "livres"] {
            XCTAssertEqual(NounContent.plural(of: noun), plural)
        }
        XCTAssertEqual(ContentParser.expand("I [must;have to] go[;now]."), ["I must go.", "I must gonow.", "I have to go.", "I have to gonow."])
    }
}
