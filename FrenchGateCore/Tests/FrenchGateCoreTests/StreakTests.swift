import XCTest
@testable import FrenchGateCore

final class StreakTests: XCTestCase {
    func testStreak() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
        let now = calendar.date(from: DateComponents(year: 2027, month: 1, day: 2, hour: 0, minute: 5))!
        func length(_ days: Set<String>) -> Int { Streak.length(days: days, now: now, calendar: calendar) }
        XCTAssertEqual(length([]), 0)
        XCTAssertEqual(length(["2027-01-02"]), 1)
        XCTAssertEqual(length(["2027-01-02", "2027-01-01", "2026-12-31"]), 3)
        XCTAssertEqual(length(["2027-01-01", "2026-12-31"]), 2, "today is still open")
        XCTAssertEqual(length(["2026-12-31"]), 0, "yesterday was missed")
    }
}
