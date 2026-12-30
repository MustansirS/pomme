import XCTest
@testable import FrenchGateCore

final class PracticeTests: XCTestCase {
    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
        return calendar
    }()
    /// A Wednesday evening, 30 December 2026.
    private lazy var now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 30, hour: 20))!

    func testTheClockStopsWhenNothingHappens() {
        var clock = PracticeClock()
        XCTAssertEqual(clock.touch(at: now), 0, "not started")
        clock.start(at: now)
        XCTAssertEqual(clock.touch(at: now + 12), 12)
        XCTAssertEqual(clock.touch(at: now + 612), 60, "ten minutes away count as one")
        XCTAssertEqual(clock.touch(at: now + 600), 0, "the phone's clock was set back")
        XCTAssertEqual(clock.stop(at: now + 605), 5)
        XCTAssertEqual(clock.touch(at: now + 610), 0, "stopped")
    }

    func testActivitiesAreSavedByName() {
        for activity in Section.allCases.map(PracticeActivity.section) + [.sorting] { XCTAssertEqual(PracticeActivity(key: activity.key), activity) }
        XCTAssertNil(PracticeActivity(key: "something newer"))
    }

    func testDaysAddUp() {
        let word = Catalog.entries(for: SessionType(section: .vocabulary), level: .a1)[0].id
        let report = PracticeReport(times: [
            PracticeTime(day: "2026-12-30", activity: .section(.verbs), seconds: 600, exercises: 1),
            PracticeTime(day: "2026-12-30", activity: .section(.mixed), seconds: 0, exercises: 2),
            PracticeTime(day: "2026-12-30", activity: .sorting, seconds: 90, exercises: 0),
            PracticeTime(day: "2026-12-24", activity: .section(.verbs), seconds: 60, exercises: 1),
            PracticeTime(day: "2026-12-23", activity: .section(.nouns), seconds: 1200, exercises: 4),
        ], answers: [AnswerRecord(exerciseID: word, date: now, correct: true), AnswerRecord(exerciseID: word, date: now, correct: false),
                     AnswerRecord(exerciseID: word, date: now, correct: true)], calendar: calendar)
        let days = report.days(7, now: now)
        XCTAssertEqual(days.map { Streak.dayKey(for: $0.date, calendar: calendar) }.first, "2026-12-24")
        XCTAssertEqual(days.last?.total.time, 600)
        let week = report.total(7, now: now), before = report.total(7, skipping: 7, now: now)
        XCTAssertEqual(week.seconds, [.verbs: 660], "a section without time is left out")
        XCTAssertEqual(week.sorting, 90)
        XCTAssertEqual(week.exercises, 4)
        XCTAssertEqual(week.percentRight, 67)
        XCTAssertFalse(week.isEstimated)
        XCTAssertEqual(before.time, 1200)
        XCTAssertNil(before.percentRight)
    }

    func testEarlierTimeIsEstimatedFromTheAnswers() {
        let words = Catalog.entries(for: SessionType(section: .vocabulary), level: .a1).map(\.id)
        let start = now - 86_400
        // Two exercises: three answers with a long pause in it, and an hour later one more.
        let times: [TimeInterval] = [0, 20, 140, 3740]
        var answers = times.enumerated().map { AnswerRecord(exerciseID: words[$0], date: start + $1, correct: true) }
        answers.append(AnswerRecord(exerciseID: words[9], date: now, correct: true))
        let report = PracticeReport(answers: answers, timedSince: now - 3600, calendar: calendar), days = report.days(2, now: now)
        XCTAssertEqual(days[0].total.time, 15 + 20 + 60 + 15)
        XCTAssertEqual(days[0].total.exercises, 2)
        XCTAssertTrue(days[0].total.isEstimated)
        XCTAssertEqual(days[1].total.time, 0, "measured since, not estimated")
        XCTAssertEqual(days[1].total.questions, 1)
        XCTAssertFalse(days[1].total.isEstimated)
    }

    func testWording() {
        XCTAssertEqual([0, 20, 60, 3540, 3600, 5040].map(PracticeReport.text), ["0 min", "under 1 min", "1 min", "59 min", "1 h", "1 h 24 min"])
        XCTAssertEqual(PracticeReport.comparison(5040, before: 3720, days: 7), "22 min more than in the 7 days before")
        XCTAssertEqual(PracticeReport.comparison(60, before: 3660, days: 30), "1 h less than in the 30 days before")
        XCTAssertEqual(PracticeReport.comparison(600, before: 610, days: 7), "As much as in the 7 days before")
        XCTAssertNil(PracticeReport.comparison(600, before: 0, days: 7))
        XCTAssertEqual([0, 12, 21, 26, 100].map { PracticeReport.chartStep(longest: $0 * 60) }, [5, 5, 10, 15, 45])
    }

    func testLevelsForShowing() {
        let words = Catalog.entries(for: SessionType(section: .vocabulary), level: .a1).map(\.id)
        let answers = (0..<6).map { AnswerRecord(exerciseID: words[$0], date: now + Double($0), correct: $0 > 1) }
        XCTAssertEqual(LevelReport(answers: answers).percentRight(.vocabulary, .a1), 67)
        XCTAssertNil(LevelReport(answers: Array(answers.prefix(4))).percentRight(.vocabulary, .a1))
        XCTAssertEqual(LevelReport().mix(.vocabulary, around: .b1), "15% A1, 30% A2, 50% B1, 5% B2")
        XCTAssertEqual(LevelReport().mix(.grammar, around: .a1), "98% A1, 2% A2")
        XCTAssertFalse(LevelReport().mix(.vocabulary, around: .c1).contains("C2"))
    }
}
