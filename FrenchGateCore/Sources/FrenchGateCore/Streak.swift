import Foundation

/// Counts days in a row with a finished session. Days are stored as "2026-12-23" so that
/// travelling between time zones cannot shift a day already earned.
public enum Streak {
    public static func dayKey(for date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year!, parts.month!, parts.day!)
    }

    /// Today not being done yet does not break the streak; missing all of yesterday does.
    public static func length(days: Set<String>, now: Date, calendar: Calendar = .current) -> Int {
        // Noon avoids clock changes skipping or repeating a day.
        var day = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: now) ?? now
        func stepBack() { day = calendar.date(byAdding: .day, value: -1, to: day)! }
        if !days.contains(dayKey(for: day, calendar: calendar)) { stepBack() }
        var count = 0
        while days.contains(dayKey(for: day, calendar: calendar)) {
            count += 1
            stepBack()
        }
        return count
    }
}
