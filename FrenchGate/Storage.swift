import Foundation
import FrenchGateCore
import SwiftData

/// Progress on one exercise, found by the exercise's id.
@Model
final class StoredReview {
    @Attribute(.unique) var id: String
    var step: Int
    var due: Date
    var lastSeen: Date

    init(id: String, _ record: ReviewRecord) {
        self.id = id
        step = record.step
        due = record.due
        lastSeen = record.lastSeen
    }

    var record: ReviewRecord {
        get { ReviewRecord(step: step, due: due, lastSeen: lastSeen) }
        set { (step, due, lastSeen) = (newValue.step, newValue.due, newValue.lastSeen) }
    }
}

@Model
final class StoredSessionType {
    @Attribute(.unique) var id: UUID
    var position: Int
    /// A `SessionType` as JSON, so new options can be added without changing the database.
    var settings: Data

    init(_ type: SessionType, position: Int) throws {
        id = type.id
        settings = try JSONEncoder().encode(type)
        self.position = position
    }
}

/// A first attempt at an exercise. Skill scores are worked out from these.
@Model
final class StoredAnswer {
    var exerciseID: String
    var date: Date
    var correct: Bool

    init(exerciseID: String, date: Date, correct: Bool) {
        self.exerciseID = exerciseID
        self.date = date
        self.correct = correct
    }

    var record: AnswerRecord { AnswerRecord(exerciseID: exerciseID, date: date, correct: correct) }
}

/// A word the user marked as known or not known.
@Model
final class StoredMark {
    @Attribute(.unique) var id: String
    var isKnown: Bool
    var date: Date
    var checkDue: Date
    /// Added later: marks saved before that were all made by the user, as the default says.
    var fromPractice = false

    init(id: String, _ mark: WordMark) {
        self.id = id
        (isKnown, date, checkDue, fromPractice) = (mark.isKnown, mark.date, mark.checkDue, mark.fromPractice)
    }

    var mark: WordMark {
        get { WordMark(isKnown: isKnown, date: date, checkDue: checkDue, fromPractice: fromPractice) }
        set { (isKnown, date, checkDue, fromPractice) = (newValue.isKnown, newValue.date, newValue.checkDue, newValue.fromPractice) }
    }
}

/// A translation the app did not know and the user said was right. It is accepted from then on.
@Model
final class StoredOwnAnswer {
    var exerciseID: String
    /// `Language` as text: a sentence can be translated both ways.
    var language: String
    var question: String
    var text: String
    var date: Date

    init(exercise: Exercise, text: String, date: Date) {
        exerciseID = exercise.id
        language = exercise.answerLanguage.rawValue
        question = exercise.prompt
        self.text = text
        self.date = date
    }
}

/// A day on which at least one session was finished.
@Model
final class StudyDay {
    @Attribute(.unique) var key: String
    init(key: String) { self.key = key }
}

/// The time spent on one activity on one day.
@Model
final class StoredPractice {
    @Attribute(.unique) var id: String
    var day: String
    /// A `PracticeActivity` by its key.
    var activity: String
    var seconds: Double
    var exercises: Int

    init(day: String, activity: PracticeActivity) {
        id = Self.id(day: day, activity: activity)
        self.day = day
        self.activity = activity.key
        seconds = 0
        exercises = 0
    }

    static func id(day: String, activity: PracticeActivity) -> String { "\(day)/\(activity.key)" }

    var time: PracticeTime? {
        PracticeActivity(key: activity).map { PracticeTime(day: day, activity: $0, seconds: seconds, exercises: exercises) }
    }
}

enum Storage {
    /// Each app test names its own empty storage with `-testRun`, so none has to reinstall the app.
    private static let testRun = UserDefaults.standard.string(forKey: "testRun")
    static var isTest: Bool { testRun != nil }
    static let folder = testRun.map { URL.temporaryDirectory.appending(path: "FrenchGate-\($0)") }
        ?? URL.applicationSupportDirectory.appending(path: "FrenchGate")
    nonisolated(unsafe) static let defaults = testRun.flatMap { UserDefaults(suiteName: "test-\($0)") } ?? .standard
    static let gate = FileGate(url: folder.appending(path: "unlock.json"))
    /// Where the version whose news the user has seen is kept.
    static let seenVersion = "seenVersion"
    static let sessionFile = folder.appending(path: "current-session.json")

    static func makeContainer() throws -> ModelContainer {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return try ModelContainer(
            for: StoredReview.self, StoredAnswer.self, StoredSessionType.self, StudyDay.self, StoredMark.self, StoredOwnAnswer.self, StoredPractice.self,
            configurations: ModelConfiguration(url: folder.appending(path: "progress.store")))
    }

    /// Adds the starter sessions the first time the app runs, and brings older data up to date.
    @MainActor
    static func addStarterData(to context: ModelContext) throws {
        // Nothing is new to a new user.
        if !defaults.bool(forKey: "addedStarterSessions") { defaults.set(WhatsNew.version, forKey: seenVersion) }
        try once("addedStarterSessions") {
            guard try context.fetchCount(FetchDescriptor<StoredSessionType>()) == 0 else { return }
            for (index, type) in SessionType.starters.enumerated() {
                context.insert(try StoredSessionType(type, position: index))
            }
            try context.save()
        }
        try once("addedWeakSpots") {
            let types = try context.fetch(FetchDescriptor<StoredSessionType>())
            guard !types.contains(where: { $0.id == SessionType.weakSpots.id }) else { return }
            context.insert(try StoredSessionType(.weakSpots, position: (types.map(\.position).max() ?? -1) + 1))
            try context.save()
        }
        try once("addedCognatesOnly") {
            let stored = try context.fetch(FetchDescriptor<StoredSessionType>()), new = SessionType.cognatesOnly
            let types = stored.compactMap { try? JSONDecoder().decode(SessionType.self, from: $0.settings) }
            guard !types.contains(where: { $0.section == new.section && $0.topics == new.topics }) else { return }
            context.insert(try StoredSessionType(new, position: (stored.map(\.position).max() ?? -1) + 1))
            try context.save()
        }
        try once("addedVerbLinks") {
            let stored = try context.fetch(FetchDescriptor<StoredSessionType>()), new = SessionType.verbLinks
            let types = stored.compactMap { try? JSONDecoder().decode(SessionType.self, from: $0.settings) }
            guard !types.contains(where: { $0.section == new.section && $0.verbs.practice == new.verbs.practice }) else { return }
            context.insert(try StoredSessionType(new, position: (stored.map(\.position).max() ?? -1) + 1))
            try context.save()
        }
        try once("addedDeOrDu") {
            let stored = try context.fetch(FetchDescriptor<StoredSessionType>()), new = SessionType.deOrDu
            let types = stored.compactMap { try? JSONDecoder().decode(SessionType.self, from: $0.settings) }
            guard !types.contains(where: { $0.section == new.section && $0.topics == new.topics }) else { return }
            context.insert(try StoredSessionType(new, position: (stored.map(\.position).max() ?? -1) + 1))
            try context.save()
        }
        try once("renamedGenderSession") {
            for stored in try context.fetch(FetchDescriptor<StoredSessionType>()) {
                guard var type = try? JSONDecoder().decode(SessionType.self, from: stored.settings), type.name == "Un or une?" else { continue }
                type.name = "Le or la?"
                stored.settings = try JSONEncoder().encode(type)
            }
            try context.save()
        }
        // Progress made before answers were kept still counts: the last result for each exercise is known.
        try once("countedEarlierReviews") {
            guard try context.fetchCount(FetchDescriptor<StoredAnswer>()) == 0 else { return }
            for review in try context.fetch(FetchDescriptor<StoredReview>()) {
                context.insert(StoredAnswer(exerciseID: review.id, date: review.lastSeen, correct: review.step > 0))
            }
            try context.save()
        }
    }

    private static func once(_ key: String, _ work: () throws -> Void) rethrows {
        guard !defaults.bool(forKey: key) else { return }
        try work()
        defaults.set(true, forKey: key)
    }
}
