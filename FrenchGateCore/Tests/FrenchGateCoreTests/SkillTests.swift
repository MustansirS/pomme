import XCTest
@testable import FrenchGateCore

private let now = Date(timeIntervalSince1970: 1_800_000_000)

final class SkillTests: XCTestCase {
    var rng = SystemRandomNumberGenerator()

    private func report(_ results: [(String, [Bool])]) -> SkillReport {
        var time = now - 100_000
        let answers = results.flatMap { id, outcomes in
            outcomes.map { correct in time += 1; return AnswerRecord(exerciseID: id, date: time, correct: correct) }
        }
        return SkillReport(answers: answers) { [String($0.prefix { $0 != "/" })] }
    }

    private func entries(_ count: Int, _ skill: String) -> [Entry] {
        (0..<count).map {
            Entry(id: "\(skill)/\($0)", section: .grammar, topic: skill, level: .a1,
                  content: .translation(french: ["a\($0)"], english: ["b\($0)"], isSentence: false), skills: [skill])
        }
    }

    func testStandings() {
        let r = report([
            ("weak/1", [true, false, false, true, false, false]), ("strong/1", Array(repeating: true, count: 12)),
            ("few/1", [false, false]), ("learning/1", [true, true, true, false, true, true, true]),
        ])
        XCTAssertEqual(r.standing("weak"), .weak)
        XCTAssertEqual(r.standing("strong"), .strong)
        XCTAssertEqual(r.standing("few"), .unknown)
        XCTAssertEqual(r.standing("learning"), .learning)
        XCTAssertEqual(r.standing("never"), .unknown)
    }

    func testRecentAnswersCountMore() {
        let improving = report([("x/1", Array(repeating: false, count: 8) + Array(repeating: true, count: 14))])
        let slipping = report([("x/1", Array(repeating: true, count: 14) + Array(repeating: false, count: 8))])
        XCTAssertGreaterThan(improving.scores["x"]!.score, 0.75)
        XCTAssertEqual(slipping.standing("x"), .weak)
    }

    func testBalancedSessionSharesItsPlaces() {
        let due = entries(20, "reviewed"), weak = entries(50, "weak"), fresh = entries(50, "fresh")
        let records = Dictionary(uniqueKeysWithValues: due.map { ($0.id, ReviewRecord(step: 1, due: now - 60, lastSeen: now - 90_000)) })
        let skills = report([("weak/x", Array(repeating: false, count: 6))])
        func counts(_ focus: SessionType.Focus) -> [String: Int] {
            let picked = EntrySelector.select(10, from: due + weak + fresh, records: records, skills: skills, focus: focus, now: now, using: &rng)
            return Dictionary(grouping: picked) { $0.skills[0] }.mapValues(\.count)
        }
        let balanced = counts(.balanced)
        XCTAssertEqual(balanced["reviewed"], 5)
        XCTAssertGreaterThanOrEqual(balanced["weak"]!, 3)
        XCTAssertGreaterThanOrEqual(counts(.weakSpots)["weak"]!, 8)
        XCTAssertEqual(counts(.reviews), ["reviewed": 10])
        XCTAssertEqual(counts(.newMaterial)["reviewed"], 2)
    }

    func testStrongSkillsWaitAndShortSourcesAreFilled() {
        let skills = report([("strong/x", Array(repeating: true, count: 15))])
        let picked = EntrySelector.select(10, from: entries(50, "strong") + entries(8, "fresh"), records: [:], skills: skills, now: now, using: &rng)
        XCTAssertEqual(picked.count, 10)
        XCTAssertEqual(picked.filter { $0.skills == ["fresh"] }.count, 8)
    }

    /// The example from the plan: missing one -ir imparfait should bring up others.
    func testMissingAFormBringsUpItsRelatives() {
        let missed = ["nous", "je", "vous"].flatMap { p in ["finir", "choisir"].map { "verb/\($0)/imperfect/\(p)" } }
        let skills = SkillReport(answers: missed.map { AnswerRecord(exerciseID: $0, date: now - 1000, correct: false) })
        XCTAssertEqual(skills.standing("Imparfait"), .weak)
        XCTAssertEqual(skills.standing("Regular -ir verbs"), .weak)
        let type = SessionType(section: .verbs) { $0.focus = .weakSpots }
        let picked = EntrySelector.select(10, from: Catalog.entries(for: type, level: .a2), records: [:], skills: skills, focus: type.focus, now: now, using: &rng)
        XCTAssertGreaterThanOrEqual(picked.filter { !Set($0.skills).isDisjoint(with: ["Imparfait", "Regular -ir verbs"]) }.count, 8)
    }

    func testEveryBuiltInExerciseHasASkill() {
        for section in Section.withContent {
            for entry in Catalog.entries(for: SessionType(section: section), level: .c1) {
                XCTAssertFalse(Catalog.skills(forExercise: entry.id).isEmpty, entry.id)
            }
        }
    }

    /// Plays a learner who can't do regular -er verbs through several real sessions, as the app would.
    func testSessionsAdaptToWhatGoesWrong() {
        var generator = SystemRandomNumberGenerator()
        let type = SessionType(name: "Conjugations", section: .verbs) { $0.verbs.practice = [.conjugations] }
        let entries = Catalog.entries(for: type, level: .a2)
        let hard = { (entry: Entry) in entry.skills.contains("Regular -er verbs") }
        var records: [String: ReviewRecord] = [:], answers: [AnswerRecord] = [], missed = Set<String>()
        var shares: [Double] = [], returned: [Int] = []
        for round in 0..<8 {
            let now = Date(timeIntervalSinceReferenceDate: 800_000_000 + Double(round) * 20 * 60)
            let session = EntrySelector.select(10, from: entries, level: .a2, levels: LevelReport(answers: answers), records: records, skills: SkillReport(answers: answers), now: now, using: &generator)
            shares.append(Double(session.filter(hard).count) / 10)
            returned.append(session.filter { missed.contains($0.id) }.count)
            for entry in session {
                let correct = !hard(entry)
                records[entry.id] = ReviewRecord.updated(records[entry.id], correct: correct, at: now)
                answers.append(AnswerRecord(exerciseID: entry.id, date: now, correct: correct))
                if !correct { missed.insert(entry.id) }
            }
        }
        XCTAssertEqual(SkillReport(answers: answers).standing("Regular -er verbs"), .weak)
        XCTAssertGreaterThan(shares.suffix(4).reduce(0, +) / 4, 0.55, "well above their usual share")
        XCTAssertGreaterThan(returned.dropFirst(1).reduce(0, +), 7, "missed exercises come back")
    }
}
