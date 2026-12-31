import XCTest
@testable import FrenchGateCore

final class LevelReportTests: XCTestCase {
    private var rng = SystemRandomNumberGenerator()
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    /// First answers to as many questions of one level, of which this many are right.
    private func answers(_ section: Section, _ level: Level, right: Int, of count: Int) -> [AnswerRecord] {
        let type = SessionType(section: section) { if section == .verbs { $0.verbs.practice = [.conjugations] } }
        let entries = Catalog.entries(for: type, level: level).filter { EntrySelector.difficulty($0) == level }
        return entries.prefix(count).enumerated().map { AnswerRecord(exerciseID: $1.id, date: now + Double($0), correct: $0 < right) }
    }

    private func easier(_ report: LevelReport, _ section: Section = .vocabulary, at own: Level = .b1) -> Double {
        report.shares(section, around: own).filter { $0.key < own }.values.reduce(0, +)
    }

    func testTheUsualMixUntilThereAreAnswers() {
        let shares = LevelReport().shares(.vocabulary, around: .b1)
        XCTAssertEqual(shares[.b1]!, 0.5, accuracy: 0.001)
        XCTAssertEqual(shares[.a2]!, 0.3, accuracy: 0.001)
        XCTAssertEqual(shares[.a1]!, 0.15, accuracy: 0.001)
        XCTAssertEqual(shares[.b2]!, 0.05, accuracy: 0.001)
        for section in Section.withContent {
            for level in Catalog.levels { XCTAssertEqual(LevelReport().shares(section, around: level).values.reduce(0, +), 1, accuracy: 0.001) }
        }
    }

    func testEasierLevelsFadeAsTheyGoWell() {
        let good = LevelReport(answers: answers(.vocabulary, .a1, right: 19, of: 20) + answers(.vocabulary, .a2, right: 19, of: 20))
        XCTAssertEqual(easier(good), 0.15, accuracy: 0.001)
        XCTAssertEqual(easier(good, .nouns), 0.45, accuracy: 0.001, "each section on its own")
        let verbs = LevelReport(answers: answers(.verbs, .a1, right: 20, of: 20) + answers(.verbs, .a2, right: 20, of: 20))
        XCTAssertEqual(easier(verbs, .verbs), 0.3, accuracy: 0.001, "easy verbs stay longest")
        let bad = LevelReport(answers: answers(.vocabulary, .a1, right: 6, of: 20) + answers(.vocabulary, .a2, right: 6, of: 20))
        XCTAssertEqual(easier(bad), 0.6, accuracy: 0.001)
        XCTAssertEqual(bad.shares(.vocabulary, around: .b1)[.b2]!, 0, accuracy: 0.001)
        // A few answers change little.
        XCTAssertEqual(easier(LevelReport(answers: answers(.vocabulary, .a2, right: 0, of: 1))), 0.51, accuracy: 0.03)
    }

    func testTheLevelThatGoesBadlyGetsMore() {
        let shares = LevelReport(answers: answers(.nouns, .a1, right: 20, of: 20) + answers(.nouns, .a2, right: 8, of: 20)).shares(.nouns, around: .b1)
        XCTAssertGreaterThan(shares[.a2]!, shares[.a1]! * 5)
    }

    func testHarderQuestionsAreForThoseWhoAreReady() {
        func harder(_ section: Section, right: Int) -> Double {
            let all = [Level.a1, .a2].flatMap { answers(section, $0, right: 20, of: 20) } + answers(section, .b1, right: right, of: 20)
            return LevelReport(answers: all).shares(section, around: .b1)[.b2]!
        }
        XCTAssertEqual(harder(.vocabulary, right: 20), 0.15, accuracy: 0.001)
        XCTAssertEqual(harder(.grammar, right: 20), 0.04, accuracy: 0.001)
        XCTAssertEqual(harder(.vocabulary, right: 8), 0, accuracy: 0.001)
        // Struggling at one's own level brings back easier questions.
        let struggling = LevelReport(answers: [Level.a1, .a2].flatMap { answers(.vocabulary, $0, right: 20, of: 20) } + answers(.vocabulary, .b1, right: 6, of: 20))
        XCTAssertGreaterThan(easier(struggling), 0.4)
    }

    func testOnlyTheFirstAnswerAndTheLatestQuestionsCount() {
        let missed = answers(.vocabulary, .a2, right: 0, of: 10)
        let later = missed.map { AnswerRecord(exerciseID: $0.exerciseID, date: now + 86_400, correct: true) }
        XCTAssertEqual(LevelReport(answers: later + missed).score(.vocabulary, .a2), LevelReport(answers: missed).score(.vocabulary, .a2))
        let improving = answers(.vocabulary, .a2, right: 20, of: 40).map { AnswerRecord(exerciseID: $0.exerciseID, date: $0.date, correct: !$0.correct) }
        XCTAssertEqual(LevelReport(answers: improving).score(.vocabulary, .a2), LevelReport(answers: answers(.vocabulary, .a2, right: 20, of: 20)).score(.vocabulary, .a2))
    }

    func testWhatFollowsAVerbHasItsOwnLevel() {
        for entry in VerbLinks.entries([], level: .c1) { XCTAssertEqual(Catalog.level(ofExercise: entry.id), EntrySelector.difficulty(entry)) }
        XCTAssertEqual(Catalog.level(ofExercise: "verb/avoir/subjunctive/je"), .a1)
    }

    func testExercisesFollowTheReport() {
        let pool = Catalog.entries(for: SessionType(section: .vocabulary), level: .b1, looksAhead: true)
        func picked(_ report: LevelReport) -> [Level] {
            (0..<30).flatMap { _ in EntrySelector.select(10, from: pool, level: .b1, levels: report, records: [:], now: now, using: &rng) }.map(EntrySelector.difficulty)
        }
        let good = picked(LevelReport(answers: [Level.a1, .a2, .b1].flatMap { answers(.vocabulary, $0, right: 20, of: 20) }))
        XCTAssertTrue((170...250).contains(good.count { $0 == .b1 }), "\(good.count { $0 == .b1 })")
        XCTAssertGreaterThan(good.count { $0 == .b2 }, 15)
        let bad = picked(LevelReport(answers: [Level.a1, .a2].flatMap { answers(.vocabulary, $0, right: 5, of: 20) }))
        XCTAssertEqual(bad.count { $0 == .b2 }, 0)
        XCTAssertGreaterThan(bad.count { $0 < .b1 }, 140)
    }

    /// Plays learners who know a fixed part of each level, as the app would over some weeks.
    func testLearnersSettleWhereMostAnswersAreRight() {
        let type = SessionType(section: .vocabulary) { $0.topics = nil }
        let pool = Catalog.entries(for: type, level: .b1, looksAhead: true)
        for (name, knows) in [("steady", [0.95, 0.9, 0.6, 0.3]), ("weak basics", [0.6, 0.45, 0.2, 0.1]), ("ready for more", [1, 0.98, 0.95, 0.8])] {
            var records: [String: ReviewRecord] = [:], all: [AnswerRecord] = [], shares: [Level: Double] = [:]
            for round in 0..<40 {
                let time = now + Double(round) * 43_200, report = LevelReport(answers: all)
                shares = report.shares(.vocabulary, around: .b1)
                for entry in EntrySelector.select(10, from: pool, level: .b1, levels: report, records: records, skills: SkillReport(answers: all), now: time, using: &rng) {
                    let isKnown = Double.random(in: 0..<1, using: &rng) < (records[entry.id] == nil ? knows[EntrySelector.difficulty(entry).rawValue - 1] : 0.85)
                    records[entry.id] = .updated(records[entry.id], correct: isKnown, at: time)
                    all.append(AnswerRecord(exerciseID: entry.id, date: time, correct: isKnown))
                }
            }
            print("LEARNER", name, shares.sorted { $0.key < $1.key }.map { "\($0.key.name) \(Int($0.value * 100))%" }, "right:", all.suffix(200).count { $0.correct } / 2, "%")
            if name == "weak basics" { XCTAssertGreaterThan(shares[.a1]! + shares[.a2]!, 0.5) }
            if name == "ready for more" { XCTAssertGreaterThan(shares[.b1]!, 0.6) }
        }
    }

    func testReadyForTheNextLevel() {
        func advice(_ results: [(Section, Int, Int)]) -> LevelAdvice { LevelReport(answers: results.flatMap { answers($0.0, .a2, right: $0.1, of: $0.2) }).advice(at: .a2)! }
        XCTAssertTrue(advice([(.vocabulary, 19, 20), (.grammar, 16, 20)]).isReady)
        XCTAssertEqual(advice([(.vocabulary, 19, 20), (.grammar, 16, 20)]).next, .b1)
        XCTAssertEqual(advice([(.vocabulary, 19, 20), (.grammar, 16, 20)]).text, "You got 35 of your latest 40 A2 questions right, or 87%.")

        let one = advice([(.vocabulary, 50, 50)])
        XCTAssertFalse(one.isReady, "one section is not enough")
        XCTAssertEqual(one.count, 20)
        XCTAssertFalse(advice([(.vocabulary, 17, 20), (.grammar, 16, 20)]).isReady)

        let weak = advice([(.vocabulary, 20, 20), (.nouns, 20, 20), (.grammar, 13, 20)])
        XCTAssertFalse(weak.isReady)
        XCTAssertEqual(weak.behind?.section, .grammar)
        XCTAssertTrue(advice([(.vocabulary, 20, 20), (.nouns, 20, 20), (.grammar, 2, 4)]).isReady, "a few answers don't make a section weak")
        XCTAssertFalse(advice([(.vocabulary, 20, 20), (.nouns, 20, 20)]).hardlyPractised.contains(.nouns))
        XCTAssertTrue(advice([(.vocabulary, 20, 20), (.nouns, 20, 20), (.grammar, 2, 4)]).hardlyPractised.contains(.grammar))

        XCTAssertNil(LevelReport().advice(at: .c1), "nothing comes after it")
        XCTAssertNotNil(LevelReport().advice(at: .a1))
    }

    /// The mix goes by first answers, but whoever has learned the questions since then is ready.
    func testAdviceGoesByWhatIsKnownNow() {
        let first = answers(.vocabulary, .a1, right: 0, of: 20) + answers(.sentences, .a1, right: 0, of: 20)
        let later = first.map { AnswerRecord(exerciseID: $0.exerciseID, date: $0.date + 86400, correct: true) }
        let report = LevelReport(answers: first + later)
        XCTAssertEqual(report.percentRight(.vocabulary, .a1), 0)
        XCTAssertTrue(report.advice(at: .a1)!.isReady)
        XCTAssertFalse(LevelReport(answers: later.map { AnswerRecord(exerciseID: $0.exerciseID, date: $0.date - 2 * 86400, correct: true) } + first).advice(at: .a1)!.isReady)
    }

    func testTotalsCountEveryAnswer() {
        let some = answers(.vocabulary, .a1, right: 3, of: 5), totals = AnswerTotals(answers: some + some + answers(.verbs, .a1, right: 1, of: 2) + [AnswerRecord(exerciseID: "gone", date: now, correct: true)])
        XCTAssertEqual(totals.count(.vocabulary, .a1), .init(right: 6, all: 10))
        XCTAssertEqual(totals.count(nil, .a1), .init(right: 7, all: 12))
        XCTAssertEqual(totals.count(.vocabulary, .b1), .init())
    }
}
