import Foundation
import FrenchGateCore
import Observation
import SwiftData
import UIKit
import WidgetKit
import WordDeck

/// Connects the rules in FrenchGateCore to saved data and the screens.
@MainActor @Observable
final class AppModel {
    struct Summary: Equatable {
        var correct: Int
        var total: Int
        var missed: [Exercise]
        var section: FrenchGateCore.Section
        /// Whether this was a test of words marked as known.
        var testedKnownWords = false
        /// `nil` when the session was practice only.
        var unlockedMinutes: Int?
        /// Whether opening a blocked app led to this session.
        var sentByBlockedApp = false
        /// What was right on the first try.
        var rightIDs: Set<String> = []
    }

    /// A word that the last answer added to the known words, or took away from them. The user may undo either.
    struct WordChange: Equatable {
        let id: String
        let becameKnown: Bool
    }

    struct FinishedLevel: Equatable {
        let level: Level
        let note: String
        let isLearningSome: Bool
    }

    private struct Miss {
        let exercise: Exercise
        let typed: String
        let wasFirstTry: Bool
        let earlierRecord: ReviewRecord?
        let answer: StoredAnswer?
    }

    private enum Key {
        static let blocking = GateCheck.blockingKey, timeUpNotice = "timeUpNotice", readAloud = "readAnswersAloud", microphone = "answersBySpeaking", verbLinks = "showsVerbLinks", theme = "theme", level = "level", sortOnly = "sortOnlyLevel", unlockType = "unlockSessionType", timedSince = "timedSince", notYet = "nextLevelNotYet"
    }

    private let context: ModelContext
    private let gate: any Gate
    private let defaults = Storage.defaults

    private(set) var session: Session?
    /// Stays true after the last answer until the user has read the feedback.
    private(set) var isInSession = false
    private(set) var summary: Summary?
    private(set) var unlock: Unlock?
    private(set) var progress = LearningProgress()
    private(set) var marks: [String: WordMark] = [:]
    /// Said not to be known, or met in an exercise, and not known since. The latest first.
    private(set) var learningWords: [Entry] = []
    /// A word opened from the Lock Screen widget.
    var openedWord: Entry?
    private(set) var changedWord: WordChange?
    /// What changed since the version used before. Empty once the user has seen it.
    private(set) var news = WhatsNew.since(Storage.defaults.string(forKey: Storage.seenVersion) ?? WhatsNew.firstVersion)
    /// Answers the user has added with "I was right", newest first.
    private(set) var ownAnswers: [StoredOwnAnswer] = []
    private(set) var streak = 0
    private(set) var skills = SkillReport()
    /// How each level goes, which decides the mix of levels.
    private(set) var levels = LevelReport()
    /// Whether it is time for the next level. `nil` at the highest one.
    var levelAdvice: LevelAdvice? { levels.advice(at: level) }
    /// When the user last put the next level off.
    private var notYet: Date? { didSet { defaults.set(notYet, forKey: Key.notYet) } }
    private var clock = PracticeClock()
    /// What the time counts for now. Kept while the app is in the background.
    private var timedActivity: PracticeActivity?
    /// Measured but not saved yet.
    private var unsavedTime: TimeInterval = 0
    private let timedSince: Date
    private(set) var sessionTypes: [SessionType] = []
    /// The session used when a blocked app sends the user here.
    private(set) var unlockTypeID: UUID?
    private var lastMiss: Miss?
    /// Shortcuts tells that a blocked app was opened, but not which one.
    private var sentByBlockedApp = false
    var errorMessage: String?

    /// When off, French Gate is purely a learning app and never blocks anything.
    var blockingOn: Bool {
        didSet {
            defaults.set(blockingOn, forKey: Key.blocking)
            updateTimeUpNotice()
        }
    }

    private(set) var timeUpNoticeOn: Bool
    /// On unless the user turns it off; the speaker button is always there.
    var readsAloud: Bool { didSet { defaults.set(readsAloud, forKey: Key.readAloud) } }
    /// Shows a microphone button wherever the answer is in French.
    var answersBySpeaking: Bool { didSet { defaults.set(answersBySpeaking, forKey: Key.microphone) } }
    /// Shows what a verb takes in brackets after it, as in "penser (à / de)".
    var showsVerbLinks: Bool { didSet { defaults.set(showsVerbLinks, forKey: Key.verbLinks) } }
    /// When the Shortcuts automation last asked whether the apps are unlocked.
    private(set) var lastGateCheck: Date?

    /// The running app's model, for actions that arrive from Shortcuts.
    private(set) static weak var current: AppModel?

    /// Sets the difficulty of the whole app.
    var level: Level {
        didSet {
            guard level != oldValue else { return }
            defaults.set(level.rawValue, forKey: Key.level)
            notYet = nil
            // An unfinished session was built for the old level.
            discardSession()
            updateWidget()
        }
    }

    /// Whether to bring up the next level without being asked. Not for two weeks after "Not yet".
    func suggestsNextLevel(at now: Date = Date()) -> Bool {
        levelAdvice?.isReady == true && notYet.map { now.timeIntervalSince($0) > 14 * 86400 } != false
    }

    func postponeNextLevel(at now: Date = Date()) { notYet = now }

    /// The one level whose words the user wants to sort. `nil` leaves the choice to `WordSorter`.
    var sortOnly: Level? { didSet { defaults.set(sortOnly?.rawValue, forKey: Key.sortOnly) } }
    /// Set when the chosen level has no words left to sort.
    var finishedLevel: FinishedLevel?

    init(context: ModelContext, gate: any Gate) {
        self.context = context
        self.gate = gate
        blockingOn = GateCheck.isBlockingOn(defaults)
        timeUpNoticeOn = defaults.bool(forKey: Key.timeUpNotice)
        readsAloud = defaults.object(forKey: Key.readAloud) == nil || defaults.bool(forKey: Key.readAloud)
        answersBySpeaking = defaults.bool(forKey: Key.microphone)
        showsVerbLinks = defaults.bool(forKey: Key.verbLinks)
        level = Level(rawValue: defaults.integer(forKey: Key.level)) ?? .a1
        sortOnly = Level(rawValue: defaults.integer(forKey: Key.sortOnly))
        Theme.look = .saved(as: defaults.string(forKey: Key.theme))
        notYet = defaults.object(forKey: Key.notYet) as? Date
        timedSince = defaults.object(forKey: Key.timedSince) as? Date ?? Date()
        defaults.set(timedSince, forKey: Key.timedSince)
        session = savedSession()
        Self.current = self
        refresh()
        // The app tests can't run the Shortcuts automation.
        if Storage.isTest, UserDefaults.standard.bool(forKey: "sentByBlockedApp") { startUnlockSession() }
        // Nor can they wait for one kind of word to come up.
        if Storage.isTest, let topic = UserDefaults.standard.string(forKey: "startTopic") {
            startSession(SessionType(section: .vocabulary) { ($0.topics, $0.direction) = ([topic], .englishToFrench) })
        }
        // Nor can they practise for weeks.
        if Storage.isTest, UserDefaults.standard.bool(forKey: "samplePractice") { addSamplePractice() }
        // Nor can they sort a whole level, so all but one of its words can be known from the start.
        if Storage.isTest, let known = Level(rawValue: UserDefaults.standard.integer(forKey: "knownLevel")) {
            for word in WordSorter.unsorted(at: known, marks: marks, records: [:]).dropFirst() { mark(word.id, isKnown: true) }
        }
    }

    /// Call whenever the app comes to the front.
    func refresh(now: Date = Date()) {
        unlock = gate.currentUnlock()
        lastGateCheck = GateCheck.lastRun
        sessionTypes = storedTypes().compactMap { try? JSONDecoder().decode(SessionType.self, from: $0.settings) }
        let chosen = defaults.string(forKey: Key.unlockType).flatMap(UUID.init)
        unlockTypeID = (unlockTypes.first { $0.id == chosen } ?? unlockTypes.first)?.id
        takeOverWidgetMarks()
        ownAnswers = (try? context.fetch(FetchDescriptor<StoredOwnAnswer>(sortBy: [SortDescriptor(\.date, order: .reverse)]))) ?? []
        let records = records()
        learningWords = LearningWords.list(marks: marks, records: records)
        let practised = records.filter { marks[$0.key]?.isKnown != true }
        progress = LearningProgress(records: practised.values, known: records.count - practised.count, now: now)
        updateWidget(records: records, now: now)
        shareTheme()
        let answers = recentAnswers()
        skills = SkillReport(answers: answers)
        levels = LevelReport(answers: answers)
        let days = (try? context.fetch(FetchDescriptor<StudyDay>())) ?? []
        streak = Streak.length(days: Set(days.map(\.key)), now: now)
    }

    /// Gives the widget new words when the old ones no longer fit.
    private func updateWidget(records: [String: ReviewRecord]? = nil, now: Date = Date()) {
        var generator = SystemRandomNumberGenerator()
        guard let store = WordDeckStore.shared,
              let deck = DeckBuilder.refreshed(store.deck, level: level, records: records ?? self.records(), marks: marks, now: now, using: &generator)
        else { return }
        // The widget is an extra, so a failure here is not worth interrupting the user for.
        try? store.save(deck)
        try? store.save(WordTurn(since: now))
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: Theme

    func useTheme(_ id: ThemeID) {
        Theme.look = .named(id)
        defaults.set(id.rawValue, forKey: Key.theme)
        shareTheme()
    }

    /// Called when the user leaves the Theme screen, because iOS shows a message at every change of icon.
    func matchIconToTheme() {
        let icon = ThemePack.current.icon, app = UIApplication.shared
        guard !Storage.isTest, app.supportsAlternateIcons, app.alternateIconName != icon else { return }
        // The icon of Transhumans before it became the main one: the same picture.
        if icon == nil, app.alternateIconName == "AppIcon-Transhumans" { return }
        app.setAlternateIconName(icon)
    }

    /// Parchment is gone, and the main icon used to be Medieval's. Whoever had either gets the one of the theme now in use.
    func replaceRetiredIcon() {
        let icon = UIApplication.shared.alternateIconName
        if icon == "AppIcon-Parchment" || (icon == nil && Theme.look.id == .medieval) { matchIconToTheme() }
    }

    private func shareTheme() {
        let name = Theme.look.id.rawValue
        guard let store = WordDeckStore.shared, store.themeName != name else { return }
        try? store.save(themeName: name)
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: Words marked as known

    var knownWords: [Entry] {
        marks.filter(\.value.isKnown).sorted { ($0.value.date, $0.key) > ($1.value.date, $1.key) }.compactMap { Catalog.wordToKnow($0.key) }
    }

    /// Where the word sort is now; the widget uses the same level.
    var sortLevel: Level { WordSorter.level(from: level, marks: marks) }

    /// Once the chosen level has none left, it is no longer chosen, and words come as if it never had been.
    func nextWordToSort() -> Entry? {
        let records = records()
        if let only = sortOnly {
            if let word = WordSorter.unsorted(at: only, marks: marks, records: records).randomElement() { return word }
            finishedLevel = FinishedLevel(level: only, note: WordSorter.finishedNote(for: only, marks: marks, records: records),
                                          isLearningSome: !LearningWords.list(level: only, marks: marks, records: records).isEmpty)
            sortOnly = nil
        }
        var generator = SystemRandomNumberGenerator()
        return WordSorter.next(level: sortLevel, marks: marks, records: records, using: &generator)
    }

    func mark(_ id: String, isKnown: Bool, now: Date = Date()) {
        setMark(WordMark(isKnown: isKnown, date: now), for: id)
        save()
    }

    /// Back to normal practice, as if it had never been marked.
    func removeMark(_ id: String) {
        setMark(nil, for: id)
        save()
    }

    /// What the user said about a known word, and how things were before.
    struct Recalled {
        let word: Entry
        let remembers: Bool
        fileprivate let mark: WordMark?
        fileprivate let record: ReviewRecord?
    }

    func wordsToRecall(_ type: SessionType) -> [Entry] { KnownWordTest.inOrder(for: type, marks: marks) }

    /// A forgotten word returns to practice and to the widget.
    func recall(_ word: Entry, remembers: Bool, now: Date = Date()) -> Recalled {
        let before = Recalled(word: word, remembers: remembers, mark: marks[word.id], record: storedReview(word.id)?.record)
        setMark(WordMark.recalled(before.mark, remembers: remembers, at: now), for: word.id)
        if !remembers, let record = before.record { setRecord(ReviewRecord.updated(record, correct: false, at: now), for: word.id) }
        save()
        return before
    }

    func undo(_ recalled: Recalled) {
        setMark(recalled.mark, for: recalled.word.id)
        if let record = recalled.record { setRecord(record, for: recalled.word.id) }
        save()
    }

    func openWord(from url: URL) {
        openedWord = WordLink.id(in: url).flatMap(Catalog.wordToKnow)
    }

    private func setMark(_ mark: WordMark?, for id: String) {
        guard marks[id] != mark else { return }
        marks[id] = mark
        let stored = try? context.fetch(FetchDescriptor<StoredMark>(predicate: #Predicate { $0.id == id })).first
        switch (stored, mark) {
        case let (stored?, mark?): stored.mark = mark
        case let (stored?, nil): context.delete(stored)
        case let (nil, mark?): context.insert(StoredMark(id: id, mark))
        case (nil, nil): break
        }
    }

    /// The widget can't reach the app's data, so its "I know this" taps wait in the shared folder.
    private func takeOverWidgetMarks() {
        marks = Dictionary(((try? context.fetch(FetchDescriptor<StoredMark>())) ?? []).map { ($0.id, $0.mark) }, uniquingKeysWith: { first, _ in first })
        guard let store = WordDeckStore.shared else { return }
        let waiting = store.known
        guard !waiting.isEmpty else { return }
        for (id, date) in waiting where Catalog.wordToKnow(id) != nil { setMark(WordMark(isKnown: true, date: date), for: id) }
        do {
            try context.save()
            store.clearKnown()
        } catch { errorMessage = "Your progress could not be saved." }
    }

    // MARK: Time is up

    func setTimeUpNotice(_ on: Bool) async {
        if on, !(await TimeUpNotice.requestPermission()) {
            errorMessage = "Notifications are off for French Gate. You can allow them in the iPhone's Settings app."
            timeUpNoticeOn = false
        } else {
            timeUpNoticeOn = on
        }
        defaults.set(timeUpNoticeOn, forKey: Key.timeUpNotice)
        updateTimeUpNotice()
    }

    private func updateTimeUpNotice() {
        if timeUpNoticeOn, blockingOn { TimeUpNotice.schedule(for: unlock) } else { TimeUpNotice.cancel() }
    }

    // MARK: Session types

    var unlockTypes: [SessionType] { sessionTypes.filter(\.unlocksApps) }
    var unlockType: SessionType? { sessionTypes.first { $0.id == unlockTypeID } }

    func types(in section: Section) -> [SessionType] { sessionTypes.filter { $0.section == section } }

    func useForUnlocking(_ id: UUID) {
        unlockTypeID = id
        defaults.set(id.uuidString, forKey: Key.unlockType)
    }

    func readNews() {
        defaults.set(WhatsNew.version, forKey: Storage.seenVersion)
        news = []
    }

    /// How many different exercises a session can draw on at the current level.
    func exerciseCount(_ type: SessionType) -> Int { Catalog.entries(for: type, level: level).count }

    func saveType(_ type: SessionType) {
        do {
            let stored = storedTypes()
            if let existing = stored.first(where: { $0.id == type.id }) {
                existing.settings = try JSONEncoder().encode(type)
            } else {
                context.insert(try StoredSessionType(type, position: (stored.map(\.position).max() ?? -1) + 1))
            }
        } catch {
            errorMessage = "The exercise could not be saved."
        }
        save()
        refresh()
    }

    func deleteType(_ id: UUID) {
        storedTypes().filter { $0.id == id }.forEach(context.delete)
        save()
        if session?.type.id == id { discardSession() }
        refresh()
    }

    // MARK: Running a session

    func canResume(_ type: SessionType, at now: Date = Date()) -> Bool {
        session?.type == type && session?.canResume(at: now) == true
    }

    /// Resumes this session if it was left within the last 10 minutes, or begins a new one.
    func startSession(_ type: SessionType, now: Date = Date()) {
        summary = nil
        lastMiss = nil
        sentByBlockedApp = false
        if canResume(type, at: now) {
            isInSession = true
            timeCurrentQuestion(from: now)
            return
        }
        var generator = SystemRandomNumberGenerator()
        let entries = type.testsKnownWords
            ? KnownWordTest.entries(for: type, marks: marks, using: &generator)
            : type.practisesLearningWords
            ? LearningWords.entries(for: type, marks: marks, records: records(), using: &generator)
            : EntrySelector.select(
                type.wordCount, from: Catalog.entries(for: type, level: level, looksAhead: true), level: level, levels: levels, records: records(),
                skills: skills, focus: type.focus, marks: marks, now: now, using: &generator)
        guard !entries.isEmpty else {
            errorMessage = type.testsKnownWords ? "None of the words you know are of this kind." : "This exercise has no questions at level \(level.name). Edit it to include more."
            return
        }
        session = Session(type: type, entries: entries, now: now, using: &generator)
        isInSession = true
        timeCurrentQuestion(from: now)
        saveSession()
    }

    /// Where a blocked app sends the user. Carries on with a session that already earns time.
    func startUnlockSession(now: Date = Date()) {
        refresh(now: now)
        guard blockingOn, unlock?.timeLeft(at: now) ?? 0 <= 0 else { return }
        if let session, session.type.unlocksApps, session.canResume(at: now) {
            startSession(session.type, now: now)
        } else if let unlockType {
            startSession(unlockType, now: now)
        } else {
            errorMessage = "None of your exercises unlock your apps. Edit one and turn on unlocking."
        }
        sentByBlockedApp = isInSession
    }

    func submit(_ answer: String, now: Date = Date()) -> Verdict? {
        guard var current = session, let exercise = current.current else { return nil }
        let isFirstTry = !current.answeredIDs.contains(exercise.id)
        guard let verdict = current.submit(answer, vocabulary: Catalog.words, ownAnswers: ownAnswers(to: exercise), now: now) else { return nil }
        let earlier = storedReview(exercise.id)?.record
        changedWord = nil
        var stored: StoredAnswer?
        if isFirstTry {
            setRecord(ReviewRecord.updated(earlier, correct: verdict.isCorrect, at: now), for: exercise.id)
            let mark = WordMark.updated(marks[exercise.id], isWord: Catalog.wordToKnow(exercise.id) != nil, correct: verdict.isCorrect, at: now)
            let isKnown = mark?.isKnown == true
            if isKnown != (marks[exercise.id]?.isKnown == true) { changedWord = WordChange(id: exercise.id, becameKnown: isKnown) }
            setMark(mark, for: exercise.id)
            let answer = StoredAnswer(exerciseID: exercise.id, date: now, correct: verdict.isCorrect)
            context.insert(answer)
            stored = answer
        }
        keepTime(at: now)
        lastMiss = verdict.isCorrect ? nil : Miss(exercise: exercise, typed: answer, wasFirstTry: isFirstTry, earlierRecord: earlier, answer: stored)
        advance(to: current, now: now)
        return verdict
    }

    /// No list holds every correct translation, so the user can overrule the app on a sentence.
    var canOverrule: Bool { lastMiss?.exercise.isSentence == true && session != nil }

    func overruleLastMiss(now: Date = Date()) {
        guard canOverrule, let miss = lastMiss, var current = session else { return }
        current.acceptLastMiss(miss.exercise, wasFirstTry: miss.wasFirstTry)
        if miss.wasFirstTry {
            setRecord(ReviewRecord.updated(miss.earlierRecord, correct: true, at: now), for: miss.exercise.id)
        }
        miss.answer?.correct = true
        let text = miss.typed.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        if !text.isEmpty, !ownAnswers(to: miss.exercise).contains(text) {
            let answer = StoredOwnAnswer(exercise: miss.exercise, text: text, date: now)
            context.insert(answer)
            ownAnswers.insert(answer, at: 0)
        }
        lastMiss = nil
        advance(to: current, now: now)
    }

    func ownAnswers(to exercise: Exercise) -> [String] {
        ownAnswers.filter { $0.exerciseID == exercise.id && $0.language == exercise.answerLanguage.rawValue }.map(\.text)
    }

    func removeOwnAnswer(_ answer: StoredOwnAnswer) {
        ownAnswers.removeAll { $0 === answer }
        context.delete(answer)
        save()
    }

    private func advance(to next: Session, now: Date) {
        session = next
        save()
        saveSession()
        // Unlock straight away, so closing the app on the last answer cannot lose it.
        if next.isFinished { finishSession(now: now) }
    }

    /// Called once the user has read the feedback, and moves on to the next question.
    func continueSession(now: Date = Date()) { timeCurrentQuestion(from: now) }

    /// Called once the user has read the feedback on the last answer.
    func closeSession() {
        stopTiming()
        if session?.isFinished == true { finishSession() }  // Saving the unlock failed; try again.
        if summary != nil { isInSession = false }
    }

    /// Leaving early earns nothing, but the session can be resumed for 10 minutes.
    func leaveSession(now: Date = Date()) {
        stopTiming(at: now)
        isInSession = false
        session?.markLeft(at: now)
        saveSession()
        refresh(now: now)
    }

    func wentToBackground(now: Date = Date()) {
        updateWidget(now: now)
        unsavedTime += clock.stop(at: now)
        saveTime(at: now)
        guard isInSession, session?.isFinished == false else { return }
        session?.markLeft(at: now)
        saveSession()
    }

    func returnedToFront(now: Date = Date()) {
        if isInSession, let session, !session.isFinished, !session.canResume(at: now) {
            isInSession = false
            timedActivity = nil
        }
        if timedActivity != nil { keepTime(at: now, startsClock: true) }
        refresh(now: now)
    }

    /// Unlocks only if every exercise is done. The unlock is saved before this returns.
    private func finishSession(now: Date = Date()) {
        guard let finished = session, finished.isFinished else { return }
        let earnsTime = blockingOn && finished.type.unlocksApps
        if earnsTime {
            do {
                unlock = try gate.unlock(minutes: finished.type.unlockMinutes, at: now)
                updateTimeUpNotice()
            } catch {
                errorMessage = "The unlock could not be saved. Please try again."
                return
            }
        }
        let key = Streak.dayKey(for: now)
        let existing = try? context.fetchCount(FetchDescriptor<StudyDay>(predicate: #Predicate { $0.key == key }))
        if existing == 0 { context.insert(StudyDay(key: key)) }
        saveTime(at: now, finished: .section(finished.type.section))
        save()

        summary = Summary(
            correct: finished.firstTryCorrect, total: finished.total, missed: finished.missed, section: finished.type.section, testedKnownWords: finished.type.testsKnownWords,
            unlockedMinutes: earnsTime ? finished.type.unlockMinutes : nil, sentByBlockedApp: sentByBlockedApp,
            rightIDs: finished.answeredIDs.subtracting(finished.missedIDs))
        discardSession()
        refresh(now: now)
    }

    func closeSummary() { summary = nil }

    // MARK: Practice time

    /// Everything the page with the statistics shows.
    func practiceReport() -> PracticeReport {
        let times = ((try? context.fetch(FetchDescriptor<StoredPractice>())) ?? []).compactMap(\.time)
        return PracticeReport(times: times, answers: recentAnswers(), timedSince: timedSince)
    }

    func answerTotals() -> AnswerTotals {
        AnswerTotals(answers: ((try? context.fetch(FetchDescriptor<StoredAnswer>())) ?? []).map(\.record))
    }

    func startTiming(_ activity: PracticeActivity, at now: Date = Date()) {
        stopTiming(at: now)
        timedActivity = activity
        clock.start(at: now)
    }

    /// Call at any sign that the user is busy, such as a letter typed.
    func keepTime(at now: Date = Date(), startsClock: Bool = false) {
        if startsClock { clock.start(at: now) } else { unsavedTime += clock.touch(at: now) }
    }

    func stopTiming(at now: Date = Date()) {
        guard timedActivity != nil else { return }
        unsavedTime += clock.stop(at: now)
        saveTime(at: now)
        timedActivity = nil
    }

    /// An exercise may already have begun when the sorting screen goes away.
    func stopSorting() { if timedActivity == .sorting { stopTiming() } }

    private func timeCurrentQuestion(from now: Date) {
        guard let session, let exercise = session.current else { return }
        startTiming(.section(Catalog.section(ofExercise: exercise.id) ?? session.type.section), at: now)
    }

    private func saveTime(at now: Date, finished: PracticeActivity? = nil) {
        let day = Streak.dayKey(for: now)
        if let timedActivity, unsavedTime > 0 { storedPractice(on: day, timedActivity).seconds += unsavedTime }
        unsavedTime = 0
        if let finished { storedPractice(on: day, finished).exercises += 1 }
        do { try context.save() } catch { errorMessage = "Your progress could not be saved." }
    }

    private func storedPractice(on day: String, _ activity: PracticeActivity) -> StoredPractice {
        let id = StoredPractice.id(day: day, activity: activity)
        if let stored = try? context.fetch(FetchDescriptor<StoredPractice>(predicate: #Predicate { $0.id == id })).first { return stored }
        let new = StoredPractice(day: day, activity: activity)
        context.insert(new)
        return new
    }

    /// Two months of made-up practice, for the app tests.
    private func addSamplePractice() {
        let sections = FrenchGateCore.Section.withContent
        for back in 0..<60 where back % 7 != 3 {
            let date = Calendar.current.date(byAdding: .day, value: -back, to: Date())!, day = Streak.dayKey(for: date)
            for (index, section) in sections.enumerated() where (index + back) % 3 != 0 && section != .adverbs {
                let stored = storedPractice(on: day, .section(section))
                stored.seconds = Double((70 - back) * (sections.count - index) * (3 + back % 4)) / 3
                stored.exercises = index % 2
            }
            storedPractice(on: day, .sorting).seconds = 50
        }
        for (index, section) in sections.enumerated() where section != .adverbs {
            for level in Catalog.levels.prefix(4) where level.rawValue < 4 || index < 2 {
                let entries = Catalog.entries(for: SessionType(section: section), level: level).filter { Catalog.level(ofExercise: $0.id) == level }
                for (number, entry) in entries.prefix(20).enumerated() {
                    let isRight = (number * 7 + index) % 20 < 21 - level.rawValue * 3 - index % 3
                    context.insert(StoredAnswer(exerciseID: entry.id, date: Date() - Double(number * 40_000), correct: isRight))
                }
            }
        }
        save()
        refresh()
    }

    // MARK: Saving

    private func storedTypes() -> [StoredSessionType] {
        (try? context.fetch(FetchDescriptor<StoredSessionType>(sortBy: [SortDescriptor(\.position)]))) ?? []
    }

    private func records() -> [String: ReviewRecord] {
        let stored = (try? context.fetch(FetchDescriptor<StoredReview>())) ?? []
        return Dictionary(stored.map { ($0.id, $0.record) }, uniquingKeysWith: { first, _ in first })
    }

    /// Older answers have faded to almost nothing in the scores, so a few thousand are plenty.
    private func recentAnswers() -> [AnswerRecord] {
        var request = FetchDescriptor<StoredAnswer>(sortBy: [SortDescriptor(\.date, order: .reverse)])
        request.fetchLimit = 5000
        return ((try? context.fetch(request)) ?? []).map(\.record)
    }

    private func storedReview(_ id: String) -> StoredReview? {
        try? context.fetch(FetchDescriptor<StoredReview>(predicate: #Predicate { $0.id == id })).first
    }

    private func setRecord(_ record: ReviewRecord, for id: String) {
        if let stored = storedReview(id) { stored.record = record } else { context.insert(StoredReview(id: id, record)) }
    }

    private func save() {
        do { try context.save() } catch { errorMessage = "Your progress could not be saved." }
        learningWords = LearningWords.list(marks: marks, records: records())
    }

    private func savedSession() -> Session? {
        guard let data = try? Data(contentsOf: Storage.sessionFile) else { return nil }
        return try? JSONDecoder().decode(Session.self, from: data)
    }

    private func saveSession() {
        guard let session else { return }
        try? JSONEncoder().encode(session).write(to: Storage.sessionFile, options: .atomic)
    }

    private func discardSession() {
        session = nil
        try? FileManager.default.removeItem(at: Storage.sessionFile)
    }
}
