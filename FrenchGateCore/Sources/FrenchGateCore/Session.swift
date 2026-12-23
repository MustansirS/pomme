import Foundation

/// One run through a set of exercises. It can be saved and resumed.
public struct Session: Codable, Sendable {
    public static let resumeWindow: TimeInterval = 10 * 60
    /// A missed exercise returns after this many others, or at the end if fewer remain.
    static let repeatGap = 3

    public let type: SessionType
    public let total: Int
    public private(set) var queue: [Exercise]
    /// Exercises missed at least once, in the order they were first missed.
    public private(set) var missed: [Exercise] = []
    public var missedIDs: [String] { missed.map(\.id) }
    public private(set) var answeredIDs: Set<String> = []
    public private(set) var lastActive: Date

    public init(type: SessionType, entries: [Entry], now: Date, using generator: inout some RandomNumberGenerator) {
        self.type = type
        queue = entries.map { entry in
            let toFrench = switch type.direction {
            case .englishToFrench: true
            case .frenchToEnglish: false
            case .mixed: Bool.random(using: &generator)
            }
            return entry.exercise(toFrench: toFrench)
        }
        total = queue.count
        lastActive = now
    }

    public var current: Exercise? { queue.first }
    /// Only a finished session may unlock anything. A session with no exercises never counts.
    public var isFinished: Bool { total > 0 && queue.isEmpty }
    public var done: Int { total - queue.count }
    public var firstTryCorrect: Int { answeredIDs.subtracting(missedIDs).count }

    public func canResume(at now: Date) -> Bool {
        let away = now.timeIntervalSince(lastActive)
        return !isFinished && total > 0 && away >= -60 && away <= Self.resumeWindow
    }

    /// Call when the user leaves, so the resume window counts from that moment.
    public mutating func markLeft(at now: Date) { lastActive = now }

    /// Checks an answer to the current exercise and moves on.
    /// - Parameter vocabulary: every word the user could meet, so a typo that spells a different one is refused.
    public mutating func submit(_ answer: String, vocabulary: [Entry] = [], now: Date) -> Verdict? {
        guard let exercise = queue.first else { return nil }
        var rules = type.checking
        if exercise.precision != .normal { rules.allowTypos = false }
        if exercise.precision == .accents { rules.strictAccents = true }
        let others = rules.allowTypos
            ? vocabulary.filter { $0.id != exercise.id }.flatMap { $0.answers(in: exercise.answerLanguage) } : []
        let verdict = AnswerChecker(rules: rules).check(
            answer, accepted: exercise.accepted, language: exercise.answerLanguage,
            isSentence: exercise.isSentence, otherAnswers: others)

        queue.removeFirst()
        answeredIDs.insert(exercise.id)
        lastActive = now
        if !verdict.isCorrect {
            if !missedIDs.contains(exercise.id) { missed.append(exercise) }
            if type.repeatMissedWords { queue.insert(exercise, at: min(Self.repeatGap, queue.count)) }
        }
        return verdict
    }

    /// The user's own ruling on a sentence the app marked wrong: a valid translation it did not know.
    public mutating func acceptLastMiss(_ exercise: Exercise, wasFirstTry: Bool) {
        if let index = queue.firstIndex(where: { $0.id == exercise.id }) { queue.remove(at: index) }
        if wasFirstTry { missed.removeAll { $0.id == exercise.id } }
    }
}
