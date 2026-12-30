import Foundation

/// What practice time counts for.
public enum PracticeActivity: Hashable, Sendable {
    case section(Section)
    /// Going through words, to say which ones are known.
    case sorting

    public var key: String {
        switch self {
        case let .section(section): section.rawValue
        case .sorting: "sorting"
        }
    }

    public init?(key: String) {
        if key == Self.sorting.key { self = .sorting } else if let section = Section(rawValue: key) { self = .section(section) } else { return nil }
    }
}

/// Measures practice from one sign of life to the next, so a phone that is put down stops counting after a minute.
public struct PracticeClock: Sendable {
    static let patience: TimeInterval = 60
    private var last: Date?

    public init() {}

    public mutating func start(at now: Date) { last = now }

    /// The user did something. Returns the time since they last did.
    public mutating func touch(at now: Date) -> TimeInterval {
        guard let last else { return 0 }
        self.last = now
        return now.timeIntervalSince(last).clamped(to: 0...Self.patience)
    }

    public mutating func stop(at now: Date) -> TimeInterval {
        defer { last = nil }
        return touch(at: now)
    }
}

/// The time spent on one activity on one day, as it is saved.
public struct PracticeTime: Sendable {
    public let day: String
    public let activity: PracticeActivity
    public let seconds: TimeInterval
    /// How many exercises were finished.
    public let exercises: Int

    public init(day: String, activity: PracticeActivity, seconds: TimeInterval, exercises: Int) {
        (self.day, self.activity, self.seconds, self.exercises) = (day, activity, seconds, exercises)
    }
}

/// How much was practised, day by day.
public struct PracticeReport: Sendable {
    /// One day, or several added up.
    public struct Total: Sendable {
        public private(set) var seconds: [Section: TimeInterval] = [:]
        /// Kept apart, because it is not an exercise.
        public private(set) var sorting: TimeInterval = 0
        public private(set) var exercises = 0
        public private(set) var questions = 0
        /// Right on the first try.
        public private(set) var right = 0
        /// Whether any of it is from before time was measured.
        public private(set) var isEstimated = false

        public var time: TimeInterval { seconds.values.reduce(0, +) }
        public var percentRight: Int? { questions == 0 ? nil : Int((Double(right) / Double(questions) * 100).rounded()) }

        fileprivate mutating func add(_ time: TimeInterval, exercises: Int = 0, for activity: PracticeActivity) {
            switch activity {
            case let .section(section): if time > 0 { seconds[section, default: 0] += time }
            case .sorting: sorting += time
            }
            self.exercises += exercises
        }

        fileprivate mutating func add(answer isRight: Bool) {
            questions += 1
            if isRight { right += 1 }
        }

        fileprivate mutating func estimate(_ time: TimeInterval, exercises: Int, for section: Section) {
            add(time, exercises: exercises, for: .section(section))
            isEstimated = true
        }

        static func + (a: Total, b: Total) -> Total {
            var sum = a
            sum.seconds.merge(b.seconds, uniquingKeysWith: +)
            sum.sorting += b.sorting
            sum.exercises += b.exercises
            sum.questions += b.questions
            sum.right += b.right
            sum.isEstimated = a.isEstimated || b.isEstimated
            return sum
        }
    }

    public struct Day: Identifiable, Sendable {
        /// Noon, so that no change of the clocks can move it.
        public let date: Date
        public let total: Total
        public var id: Date { date }
    }

    /// Answers further apart than this belong to different exercises.
    private static let exerciseGap: TimeInterval = 180
    /// How long the first question of an exercise is taken to have lasted.
    private static let firstQuestion: TimeInterval = 15

    private var totals: [String: Total] = [:]
    private let calendar: Calendar

    /// - Parameter timedSince: when time began to be measured. Before that, it is estimated from when answers were given.
    public init(times: [PracticeTime] = [], answers: [AnswerRecord] = [], timedSince: Date = .distantPast, calendar: Calendar = .current) {
        self.calendar = calendar
        for time in times { totals[time.day, default: Total()].add(time.seconds, exercises: time.exercises, for: time.activity) }
        var earlier: Date?
        for answer in answers.sorted(by: { $0.date < $1.date }) {
            let day = Streak.dayKey(for: answer.date, calendar: calendar)
            totals[day, default: Total()].add(answer: answer.correct)
            guard answer.date < timedSince else { continue }
            let gap = earlier.map { answer.date.timeIntervalSince($0) } ?? .infinity
            earlier = answer.date
            let isNew = gap > Self.exerciseGap
            totals[day]!.estimate(isNew ? Self.firstQuestion : min(gap, PracticeClock.patience), exercises: isNew ? 1 : 0,
                                  for: Catalog.section(ofExercise: answer.exerciseID) ?? .mixed)
        }
    }

    /// The latest days, today last. `skipping` leaves out as many of the newest.
    public func days(_ count: Int, skipping: Int = 0, now: Date) -> [Day] {
        let noon = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: now) ?? now
        return (0..<count).reversed().map { back in
            let date = calendar.date(byAdding: .day, value: -(back + skipping), to: noon)!
            return Day(date: date, total: totals[Streak.dayKey(for: date, calendar: calendar)] ?? Total())
        }
    }

    public func total(_ count: Int, skipping: Int = 0, now: Date) -> Total {
        days(count, skipping: skipping, now: now).reduce(Total()) { $0 + $1.total }
    }

    /// "1 h 24 min"
    public static func text(_ time: TimeInterval) -> String {
        let minutes = Int((time / 60).rounded())
        if minutes == 0 { return time > 0 ? "under 1 min" : "0 min" }
        if minutes < 60 { return "\(minutes) min" }
        return minutes % 60 == 0 ? "\(minutes / 60) h" : "\(minutes / 60) h \(minutes % 60) min"
    }

    /// "22 min more than in the 7 days before", or `nil` if there is nothing to compare with.
    public static func comparison(_ time: TimeInterval, before: TimeInterval, days: Int) -> String? {
        guard before > 0 else { return nil }
        let minutes = Int((time / 60).rounded()) - Int((before / 60).rounded())
        if minutes == 0 { return "As much as in the \(days) days before" }
        return "\(text(Double(abs(minutes)) * 60)) \(minutes > 0 ? "more" : "less") than in the \(days) days before"
    }

    /// The distance in minutes between the two lines above the bottom of a chart, so that the longest bar fits well.
    public static func chartStep(longest: TimeInterval) -> Int {
        [5, 10, 15, 20, 30, 45, 60, 90, 120, 180, 240].first { Double($0) * 2.5 >= longest / 60 } ?? 480
    }
}
