import XCTest
@testable import FrenchGateCore

private let now = Date(timeIntervalSince1970: 1_800_000_000)
private let day: TimeInterval = 86_400

private func makeEntries(_ count: Int, level: Level = .a1, section: Section = .vocabulary, strand: String = "t") -> [Entry] {
    (0..<count).map {
        Entry(id: "\(section)/\(level)/\(strand)/\($0)", section: section, topic: strand, level: level,
              content: .translation(french: ["mot\($0)"], english: ["word\($0)"], isSentence: false))
    }
}

final class SelectionTests: XCTestCase {
    var rng = SystemRandomNumberGenerator()

    func testOrderIsDueThenNewThenLeastRecentlySeen() {
        let e = makeEntries(6)
        let records = [
            e[0].id: ReviewRecord(step: 1, due: now - 2 * day, lastSeen: now - 3 * day),
            e[1].id: ReviewRecord(step: 1, due: now - day, lastSeen: now - 2 * day),
            e[2].id: ReviewRecord(step: 3, due: now + day, lastSeen: now - 6 * day),
            e[3].id: ReviewRecord(step: 3, due: now + day, lastSeen: now - 5 * day),
        ]
        func pick(_ n: Int) -> Set<String> {
            Set(EntrySelector.select(n, from: e, records: records, focus: .reviews, now: now, using: &rng).map(\.id))
        }
        XCTAssertEqual(pick(1), [e[0].id])
        XCTAssertEqual(pick(2), [e[0].id, e[1].id])
        XCTAssertEqual(pick(4), [e[0].id, e[1].id, e[4].id, e[5].id])
        XCTAssertEqual(pick(5), [e[0].id, e[1].id, e[4].id, e[5].id, e[2].id])
    }

    func testSmallPoolAndDuplicates() {
        let e = makeEntries(3)
        XCTAssertEqual(EntrySelector.select(10, from: e + e, records: [:], now: now, using: &rng).count, 3)
        XCTAssertTrue(EntrySelector.select(10, from: [], records: [:], now: now, using: &rng).isEmpty)
    }

    func testNewMaterialIsAMixOfLevels() {
        var harder = 0
        for section in Section.withContent {
            let type = SessionType(section: section) { if section == .verbs { $0.verbs.practice = [.conjugations] } }
            let pool = Catalog.entries(for: type, level: .b1, looksAhead: true)
            var counts: [Level: Int] = [:]
            for _ in 0..<30 {
                let picked = EntrySelector.select(10, from: pool, level: .b1, records: [:], now: now, using: &rng).map(EntrySelector.difficulty)
                XCTAssertLessThanOrEqual(picked.count { $0 > .b1 }, 1, "at most one in ten is harder")
                for level in picked { counts[level, default: 0] += 1 }
            }
            XCTAssertTrue((90...200).contains(counts[.b1]!), "\(section): \(counts)")
            XCTAssertGreaterThan(counts[.a1]!, 15, "\(section): \(counts)")
            XCTAssertGreaterThan(counts[.a2]!, 35, "\(section): \(counts)")
            harder += counts[.b2] ?? 0
        }
        XCTAssertGreaterThan(harder, 20)
    }

    func testTheMostUsefulVerbsComeUpOften() {
        let pool = Catalog.entries(for: SessionType(section: .verbs) { $0.verbs.practice = [.conjugations] }, level: .b1, looksAhead: true)
        let picked = (0..<30).flatMap { _ in EntrySelector.select(10, from: pool, level: .b1, records: [:], now: now, using: &rng) }
        let verbs = picked.compactMap { VerbCatalog.verb(ofExercise: $0.id)?.infinitive }
        XCTAssertTrue((20...75).contains(verbs.count { ["être", "avoir", "aller", "faire"].contains($0) }), "about one in seven")
        // Harder verbs come in the tenses of the user's own level.
        XCTAssertTrue(pool.allSatisfy { Tense(rawValue: $0.id.components(separatedBy: "/")[2])!.level <= .b1 })
    }

    func testHarderMaterialStaysRareWhenNothingElseIsLeft() {
        let picked = EntrySelector.select(10, from: makeEntries(4) + makeEntries(50, level: .a2), level: .a1, records: [:], now: now, using: &rng)
        XCTAssertEqual(picked.count { $0.level == .a2 }, 1)
        XCTAssertEqual(picked.count, 5)
    }

    func testStrandsAndSectionsTakeTurns() {
        let strands = EntrySelector.select(10, from: makeEntries(500, strand: "big") + makeEntries(5, strand: "small"), records: [:], now: now, using: &rng)
        XCTAssertEqual(strands.filter { $0.strand == "small" }.count, 5)
        let sections = EntrySelector.select(10, from: makeEntries(500, level: .b1, section: .verbs) + makeEntries(5, section: .nouns), records: [:], now: now, using: &rng)
        XCTAssertEqual(sections.filter { $0.section == .nouns }.count, 5)
    }

    func testMissedWordsReturnSoonerThanKnownWords() {
        let known = ReviewRecord.updated(nil, correct: true, at: now)
        let missed = ReviewRecord.updated(nil, correct: false, at: now)
        XCTAssertLessThan(missed.due, known.due)
        let knownAgain = ReviewRecord.updated(known, correct: true, at: known.due)
        XCTAssertGreaterThan(knownAgain.due.timeIntervalSince(known.due), known.due.timeIntervalSince(now))
        XCTAssertEqual(ReviewRecord.updated(knownAgain, correct: false, at: now + 9 * day).step, 0)
    }

    func testProgressCountsFromTheFirstAnswer() {
        let start = Date(timeIntervalSinceReferenceDate: 800_000_000), day = 86_400.0
        let missed = ReviewRecord.updated(nil, correct: false, at: start)
        var known = ReviewRecord.updated(nil, correct: true, at: start)
        var progress = LearningProgress(records: [missed, known], now: start + 60)
        XCTAssertEqual([progress.practised, progress.toRetry, progress.onTheWay, progress.learned, progress.due], [2, 1, 1, 0, 0])
        let withWords = LearningProgress(records: [missed, known], known: 3, now: start + 60)
        XCTAssertEqual([withWords.practised, withWords.toRetry, withWords.onTheWay, withWords.learned, withWords.due], [5, 1, 1, 3, 0])
        XCTAssertEqual(LearningProgress(records: [missed, known], now: start + 11 * 60).due, 1, "the miss is ready after ten minutes")
        // Learned takes three reviews, the last at least four days after the first.
        known = .updated(known, correct: true, at: start + day)
        XCTAssertFalse(known.isLearned)
        known = .updated(known, correct: true, at: start + 4 * day)
        progress = LearningProgress(records: [missed, known], now: start + 4 * day)
        XCTAssertEqual([progress.toRetry, progress.onTheWay, progress.learned], [1, 0, 1])
    }

    func testEarlyReviewDoesNotAdvanceTheSchedule() {
        let first = ReviewRecord.updated(nil, correct: true, at: now)
        let early = ReviewRecord.updated(first, correct: true, at: now + 60)
        XCTAssertEqual(early.step, first.step)
        XCTAssertEqual(early.due, first.due)
        XCTAssertEqual(early.lastSeen, now + 60)
    }
}

final class SessionTests: XCTestCase {
    var rng = SystemRandomNumberGenerator()

    func testRepeatedMissesComeBackUntilCorrect() {
        let words = makeEntries(5)
        var session = Session(type: SessionType(), entries: words, now: now, using: &rng)
        for _ in 0..<3 {
            while session.current?.id != words[0].id {
                _ = session.submit(session.current!.accepted[0], now: now)
            }
            XCTAssertFalse(session.submit("nope", now: now)!.isCorrect)
            XCTAssertFalse(session.isFinished)
        }
        while let card = session.current { _ = session.submit(card.accepted[0], now: now) }
        XCTAssertTrue(session.isFinished)
        XCTAssertEqual(session.missedIDs, [words[0].id])
        XCTAssertEqual(session.firstTryCorrect, 4)
    }

    func testMissedWordWaitsForThreeOthers() {
        let words = makeEntries(6)
        var session = Session(type: SessionType(), entries: words, now: now, using: &rng)
        _ = session.submit("nope", now: now)
        XCTAssertEqual(session.queue.map(\.id), [1, 2, 3, 0, 4, 5].map { words[$0].id })
        XCTAssertEqual(session.done, 0)
    }

    func testMoveOnSetting() {
        let words = makeEntries(2)
        var session = Session(type: SessionType { $0.repeatMissedWords = false }, entries: words, now: now, using: &rng)
        _ = session.submit("nope", now: now)
        _ = session.submit("nope", now: now)
        XCTAssertTrue(session.isFinished)
        XCTAssertEqual(session.firstTryCorrect, 0)
    }

    func testAcceptingAMissedSentence() {
        let entries = makeEntries(2)
        var session = Session(type: SessionType(), entries: entries, now: now, using: &rng)
        let first = session.current!
        _ = session.submit("another valid answer", now: now)
        XCTAssertEqual(session.queue.count, 2)
        session.acceptLastMiss(first, wasFirstTry: true)
        XCTAssertEqual(session.queue.count, 1)
        XCTAssertEqual(session.firstTryCorrect, 1)
    }

    func testVerbFormsAreNeverForgivenAsTyposOrAccents() {
        let type = SessionType(section: .verbs) { $0.checking.allowTypos = true; $0.verbs.tenses = [.perfect, .present] }
        let entries = Catalog.entries(for: type, level: .a2)
        func answer(_ id: String, _ text: String) -> Bool {
            var session = Session(type: type, entries: entries.filter { $0.id == id }, now: now, using: &rng)
            return session.submit(text, vocabulary: Catalog.words, now: now)!.isCorrect
        }
        XCTAssertTrue(answer("verb/parler/perfect/nous", "nous avons parlé"))
        XCTAssertTrue(answer("verb/parler/perfect/nous", "avons parlé"))
        XCTAssertFalse(answer("verb/parler/perfect/nous", "nous avons parle"))
        XCTAssertFalse(answer("verb/parler/perfect/nous", "nous avons parler"))
        XCTAssertFalse(answer("verb/parler/present/tu", "tu parle"))
        XCTAssertTrue(answer("verb/acheter/present/je", "j'achete"), "no other form is spelled this way")
    }

    func testSavedSessionTypesLoadWithoutNewerOptions() throws {
        let old = #"{"id":"6F1A6C58-3B0E-4F0B-8A5D-111111111111","name":"Mine","section":"verbs","wordCount":7,"verbs":{"practice":["conjugations"],"tenses":["imperfect"],"kinds":["er"]}}"#
        let type = try JSONDecoder().decode(SessionType.self, from: Data(old.utf8))
        XCTAssertEqual(type.wordCount, 7)
        XCTAssertEqual(type.unlockMinutes, 15)
        XCTAssertEqual(type.verbs.tenses, [.imperfect])
        XCTAssertEqual(type.verbs.presentReference, .allPersons)
        XCTAssertEqual(try JSONDecoder().decode(SessionType.self, from: JSONEncoder().encode(type)), type)
    }

    func testEmptySessionNeverCountsAsFinished() {
        XCTAssertFalse(Session(type: SessionType(), entries: [], now: now, using: &rng).isFinished)
    }

    func testDirection() {
        let word = [Entry(word: Word(french: "la voiture", english: "car / automobile"), topic: "Mine")]
        let toFrench = Session(type: SessionType(), entries: word, now: now, using: &rng)
        XCTAssertEqual(toFrench.current?.prompt, "car / automobile")
        XCTAssertEqual(toFrench.current?.accepted, ["la voiture"])
        let toEnglish = Session(type: SessionType { $0.direction = .frenchToEnglish }, entries: word, now: now, using: &rng)
        XCTAssertEqual(toEnglish.current?.accepted, ["car", "automobile"])
    }

    func testResumeWithinTenMinutesAfterSaving() throws {
        let words = makeEntries(3)
        var session = Session(type: SessionType(), entries: words, now: now, using: &rng)
        _ = session.submit("mot0", now: now + 30)
        let restored = try JSONDecoder().decode(Session.self, from: JSONEncoder().encode(session))
        XCTAssertEqual(restored.queue, session.queue)
        XCTAssertTrue(restored.canResume(at: now + 30 + 600))
        XCTAssertFalse(restored.canResume(at: now + 30 + 601))
    }

    func testResumeWindowCountsFromLeaving() {
        var session = Session(type: SessionType(), entries: makeEntries(2), now: now, using: &rng)
        session.markLeft(at: now + 1200)
        XCTAssertTrue(session.canResume(at: now + 1800))
        XCTAssertFalse(session.canResume(at: now + 1801))
    }

    func testSettingLimits() {
        var type = SessionType { $0.wordCount = 0; $0.unlockMinutes = 500 }
        XCTAssertEqual(type.wordCount, 1)
        XCTAssertEqual(type.unlockMinutes, 120)
        type.wordCount = 99
        type.unlockMinutes = 1
        XCTAssertEqual(type.wordCount, 50)
        XCTAssertEqual(type.unlockMinutes, 5)
    }
}

final class UnlockTests: XCTestCase {
    private var url: URL!

    override func setUp() {
        url = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString)/unlock.json")
    }
    override func tearDown() {
        try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
    }

    func testLockedWithoutAnUnlockOrWithADamagedFile() throws {
        XCTAssertFalse(FileGate(url: url).isUnlocked(at: now))
        try FileGate(url: url).unlock(minutes: 15, at: now)
        try Data("junk".utf8).write(to: url)
        XCTAssertFalse(FileGate(url: url).isUnlocked(at: now))
    }

    func testExpiresExactlyOnTime() throws {
        let gate = FileGate(url: url)
        try gate.unlock(minutes: 15, at: now)
        XCTAssertTrue(gate.isUnlocked(at: now))
        XCTAssertEqual(gate.timeLeft(at: now + 60), 14 * 60, accuracy: 0.01)
        XCTAssertTrue(gate.isUnlocked(at: now + 899))
        XCTAssertFalse(gate.isUnlocked(at: now + 900))
        XCTAssertFalse(gate.isUnlocked(at: now + 30 * day))
    }

    func testSavedBeforeUnlockReturnsAndSurvivesRestart() throws {
        try FileGate(url: url).unlock(minutes: 15, at: now)
        XCTAssertTrue(FileGate(url: url).isUnlocked(at: now), "a fresh reader must see it at once")
    }

    func testSecondSessionNeverShortensTime() throws {
        let gate = FileGate(url: url)
        try gate.unlock(minutes: 60, at: now)
        try gate.unlock(minutes: 5, at: now + 60)
        XCTAssertEqual(gate.timeLeft(at: now + 60), 59 * 60, accuracy: 0.01)
    }

    func testTurningTheClockBackGivesNoExtraTime() throws {
        let gate = FileGate(url: url)
        try gate.unlock(minutes: 15, at: now)
        XCTAssertFalse(gate.isUnlocked(at: now - 3600))
        XCTAssertEqual(gate.timeLeft(at: now - 5), 900, accuracy: 0.01)
    }
}
