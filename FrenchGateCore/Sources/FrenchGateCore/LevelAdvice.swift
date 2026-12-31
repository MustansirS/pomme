import Foundation

/// Whether the user is ready for the next level, judged by their latest answers at their own.
public struct LevelAdvice: Equatable, Sendable {
    /// How the latest different questions of one section went, at most 20 of them.
    public struct Result: Equatable, Sendable {
        public let section: Section
        public let right: Int, count: Int
        var percent: Int { percentOf(right, count) }
    }

    /// Two sections at the very least, because no section counts for more than 20.
    static let neededQuestions = 40, neededPercent = 85
    /// One weak section should not be left behind, but a few answers don't make it weak.
    static let sectionQuestions = 10, sectionPercent = 70

    public let level: Level, next: Level
    public let sections: [Result]

    public var right: Int { sections.map(\.right).reduce(0, +) }
    public var count: Int { sections.map(\.count).reduce(0, +) }
    var percent: Int { percentOf(right, count) }
    /// The worst section that keeps the user at this level, if one does.
    var behind: Result? { sections.filter { $0.count >= Self.sectionQuestions && $0.percent < Self.sectionPercent }.min { $0.percent < $1.percent } }

    public var isReady: Bool { count >= Self.neededQuestions && percent >= Self.neededPercent && behind == nil }

    public var title: String {
        if isReady { return "You are ready for \(next.name)" }
        return count < Self.neededQuestions ? "Too early to say" : percent >= Self.neededPercent ? "Almost ready for \(next.name)" : "\(level.name) is right for you now"
    }

    public var text: String {
        if count < Self.neededQuestions {
            return "\(count) of the \(Self.neededQuestions) different \(level.name) questions needed to tell whether you are ready for \(next.name). No section counts for more than 20."
        }
        let score = "You got \(right) of your latest \(count) \(level.name) questions right, or \(percent)%."
        if isReady { return score }
        if percent < Self.neededPercent { return "\(score) From \(Self.neededPercent)%, it is time for \(next.name)." }
        let behind = behind!
        return "\(score) Only \(behind.section.title) is still behind, with \(behind.right) of \(behind.count). It needs \(Self.sectionPercent)%."
    }

    /// Sections that say nothing yet, because too few of their questions at this level were answered.
    public var hardlyPractised: [Section] {
        Section.withContent.filter { section in (sections.first { $0.section == section }?.count ?? 0) < Self.sectionQuestions }
    }
}

/// Rounded down, so that 84.9 is not shown as the 85 it takes.
private func percentOf(_ right: Int, _ count: Int) -> Int { count == 0 ? 0 : right * 100 / count }

/// Every answer ever given, counted by section and level. Only the first try in each exercise is one.
public struct AnswerTotals: Sendable {
    public struct Count: Equatable, Sendable {
        public var right = 0, all = 0
    }

    private var counts: [Section: [Level: Count]] = [:]

    public init(answers: [AnswerRecord] = []) {
        for answer in answers {
            guard let section = Catalog.section(ofExercise: answer.exerciseID), let level = Catalog.level(ofExercise: answer.exerciseID) else { continue }
            counts[section, default: [:]][level, default: Count()].all += 1
            if answer.correct { counts[section]![level]!.right += 1 }
        }
    }

    /// - Parameter section: `nil` for all of them together.
    public func count(_ section: Section?, _ level: Level) -> Count {
        if let section { return counts[section]?[level] ?? Count() }
        return counts.values.compactMap { $0[level] }.reduce(into: Count()) { sum, one in
            sum.right += one.right
            sum.all += one.all
        }
    }
}
