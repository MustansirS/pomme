import WordDeck
import XCTest
@testable import FrenchGateCore

final class WordMarkTests: XCTestCase {
    private let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private var generator = SystemRandomNumberGenerator()
    private func ids(_ level: Level) -> [String] { Catalog.wordsToKnow.filter { $0.level == level }.map(\.id) }
    /// Marks in the order given, a second apart.
    private func marks(_ list: [(String, Bool)]) -> [String: WordMark] {
        Dictionary(uniqueKeysWithValues: list.enumerated().map { ($1.0, WordMark(isKnown: $1.1, date: start + Double($0))) })
    }

    func testThereAreManyWordsAtEveryLevel() {
        let counts = Catalog.levels.map { ids($0).count }
        print("words to know: \(counts)")
        XCTAssertGreaterThan(MoreVocabulary.topics.reduce(0) { $0 + $1.text.split(separator: "\n").count }, 595)
        XCTAssertTrue(counts.allSatisfy { $0 > 110 }, "\(counts)")
        // A line that can't be read, or that repeats another in its topic, would vanish silently.
        for topic in MoreVocabulary.topics {
            XCTAssertEqual(PasteParser.parse(topic.text).filter { $0.problem != nil }.map(\.text), [], topic.name)
        }
    }

    func testKnownWordsStayOutOfSessions() {
        let words = VocabularyContent.entries.filter { $0.level == .a1 }
        let known = marks(words.dropLast(12).map { ($0.id, true) })
        for _ in 0..<20 {
            let chosen = EntrySelector.select(10, from: words, records: [:], marks: known, now: start + 86_400, using: &generator)
            XCTAssertEqual(chosen.count, 10)
            XCTAssertTrue(chosen.allSatisfy { known[$0.id] == nil })
        }
        // When there is nothing else, known words are better than no session.
        let all = marks(words.map { ($0.id, true) })
        XCTAssertEqual(EntrySelector.select(10, from: words, records: [:], marks: all, now: start, using: &generator).count, 10)
        // A word marked as not known is practised as usual.
        let unknown = marks(words.prefix(5).map { ($0.id, false) })
        XCTAssertEqual(EntrySelector.select(5, from: Array(words.prefix(5)), records: [:], marks: unknown, now: start, using: &generator).count, 5)
    }

    func testOneCheckQuestionAtATimeOnceItIsDue() {
        let words = VocabularyContent.entries
        let known = marks(words.prefix(100).map { ($0.id, true) })
        let checks = { (days: Double) in
            EntrySelector.select(10, from: words, records: [:], marks: known, now: self.start + days * 86_400, using: &self.generator)
                .filter { known[$0.id] != nil }.map(\.id)
        }
        XCTAssertEqual(checks(13), [])
        XCTAssertEqual(checks(15), [words[0].id], "the one that has waited longest")
    }

    func testCheckKeepsOrRemovesTheMark() throws {
        let mark = WordMark(isKnown: true, date: start), now = start + 15 * 86_400
        XCTAssertNil(WordMark.updated(mark, isWord: true, correct: false, at: now))
        let kept = try XCTUnwrap(WordMark.updated(mark, isWord: true, correct: true, at: now))
        XCTAssertTrue(kept.isKnown)
        XCTAssertEqual(kept.date, start)
        XCTAssertEqual(kept.checkDue, now + 60 * 86_400)
        let unknown = WordMark(isKnown: false, date: start)
        XCTAssertEqual(WordMark.updated(unknown, isWord: true, correct: false, at: now), unknown)
        XCTAssertNil(WordMark.updated(nil, isWord: true, correct: false, at: now))
    }

    func testRightFirstTimeMakesAWordKnown() throws {
        let learned = try XCTUnwrap(WordMark.updated(nil, isWord: true, correct: true, at: start))
        XCTAssertEqual(learned, WordMark(isKnown: true, date: start, checkDue: start + 14 * 86_400, fromPractice: true))
        XCTAssertEqual(WordMark.updated(WordMark(isKnown: false, date: start - 60), isWord: true, correct: true, at: start), learned)
        XCTAssertNil(WordMark.updated(nil, isWord: false, correct: true, at: start), "sentences, genders and conjugations are only practised")
        XCTAssertNil(WordMark.updated(learned, isWord: true, correct: false, at: start + 60))
        // Practice must not make the word sort harder.
        let marks = Dictionary(uniqueKeysWithValues: ids(.a2).prefix(20).map { ($0, learned) })
        XCTAssertEqual(WordSorter.level(from: .a2, marks: marks), .a2)
    }

    func testRememberingAndForgettingAKnownWord() {
        let mark = WordMark(isKnown: true, date: start), now = start + 86_400
        XCTAssertEqual(WordMark.recalled(mark, remembers: true, at: now), WordMark(isKnown: true, date: start, checkDue: now + 60 * 86_400))
        XCTAssertEqual(WordMark.recalled(mark, remembers: false, at: now), WordMark(isKnown: false, date: now, fromPractice: true))
        let known = marks(ids(.b1).prefix(3).map { ($0, true) })
        let type = KnownWordTest.type(kinds: [], count: 1, direction: .mixed), order = KnownWordTest.inOrder(for: type, marks: known).map(\.id)
        XCTAssertEqual(order, Array(ids(.b1).prefix(3)), "all of them, whatever the size of a test")
        // Of some levels, alone or with a kind.
        let mixed = marks([(ids(.a1)[0], true), (ids(.a2)[0], true), (ids(.b1)[0], true)])
        let of = { (kinds: Set<WordKind>, levels: Set<Level>) in
            KnownWordTest.inOrder(for: KnownWordTest.type(kinds: kinds, levels: levels, count: 10, direction: .mixed), marks: mixed).map(\.id)
        }
        XCTAssertEqual(of([], [.a1, .b1]), [ids(.a1)[0], ids(.b1)[0]])
        XCTAssertEqual(of([Catalog.wordToKnow(ids(.a2)[0])!.wordKind], [.a2]), [ids(.a2)[0]])
        XCTAssertEqual(of([], [.c1]), [])
        // The next time, the ones just remembered come last.
        let later = known.merging([order[0]: WordMark.recalled(known[order[0]], remembers: true, at: now)!]) { $1 }
        XCTAssertEqual(KnownWordTest.inOrder(for: type, marks: later).map(\.id), [order[1], order[2], order[0]])
        // Forgetting many doesn't lower the level of the word sort.
        let up = marks(ids(.a2).prefix(8).map { ($0, true) })
        let forgotten = Dictionary(uniqueKeysWithValues: ids(.b1).prefix(20).map { ($0, WordMark.recalled(mark, remembers: false, at: now)!) })
        XCTAssertEqual(WordSorter.level(from: .a2, marks: up.merging(forgotten) { $1 }), .b1)
    }

    func testSortGetsHarderAndEasier() {
        let a2 = ids(.a2), b1 = ids(.b1)
        XCTAssertEqual(WordSorter.level(from: .a2, marks: [:]), .a2)
        let seven = a2.prefix(7).map { ($0, true) }
        XCTAssertEqual(WordSorter.level(from: .a2, marks: marks(seven)), .a2, "too early to tell")
        let up = seven + [(a2[7], false)]
        XCTAssertEqual(WordSorter.level(from: .a2, marks: marks(up)), .b1)
        XCTAssertEqual(WordSorter.level(from: .a2, marks: marks(up + b1.prefix(8).map { ($0, false) })), .a2)
        // Never below the user's own level, and never past the last one.
        XCTAssertEqual(WordSorter.level(from: .a2, marks: marks(a2.prefix(20).map { ($0, false) })), .a2)
        XCTAssertEqual(WordSorter.level(from: .c1, marks: marks(ids(.c1).prefix(20).map { ($0, true) })), .c1)
    }

    func testSortOffersEachWordOnceUntilNoneAreLeft() throws {
        var marks: [String: WordMark] = [:], levels: [Level] = []
        let practised = ids(.a1)[0]
        let records = [practised: ReviewRecord(step: 0, due: start, lastSeen: start)]
        while let word = WordSorter.next(level: WordSorter.level(from: .b1, marks: marks), marks: marks, records: records, using: &generator) {
            XCTAssertNil(marks[word.id])
            marks[word.id] = WordMark(isKnown: true, date: start + Double(marks.count))
            levels.append(try XCTUnwrap(word.level))
        }
        XCTAssertEqual(marks.count, Catalog.wordsToSort.count - 1)
        XCTAssertNil(marks[practised])
        // Every second word is from an easier level.
        let own = levels.prefix(33).enumerated().filter { $0.offset.isMultiple(of: 2) }.map(\.element.name)
        XCTAssertEqual(own, Array(repeating: "B1", count: 8) + Array(repeating: "B2", count: 8) + ["C1"])
        XCTAssertTrue(levels.prefix(15).enumerated().allSatisfy { $0.offset.isMultiple(of: 2) || $0.element < .b1 }, "\(levels.prefix(15))")
    }

    func testOneLevelCanBeSortedOnItsOwn() {
        let a1 = Catalog.wordsToSort.filter { $0.level ?? .a1 == .a1 }.map(\.id)
        let some = marks([(a1[0], true), (a1[1], false)]), records = [a1[2]: ReviewRecord(step: 0, due: start, lastSeen: start)]
        XCTAssertEqual(WordSorter.unsorted(at: .a1, marks: some, records: records).map(\.id), Array(a1.dropFirst(3)))
        XCTAssertEqual(Catalog.levels.flatMap { WordSorter.unsorted(at: $0, marks: [:], records: [:]) }.count, Catalog.wordsToSort.count)

        let known = marks(a1.map { ($0, true) })
        XCTAssertEqual(WordSorter.finishedNote(for: .a1, marks: known, records: [:]), "You already know all the words in our word bank that you should probably know at this level.")
        let most = known.merging(some.filter { !$0.value.isKnown }) { $1 }
        XCTAssertEqual(WordSorter.unsorted(at: .a1, marks: most, records: [:]), [])
        XCTAssertEqual(WordSorter.finishedNote(for: .a1, marks: most, records: [:]), "You've sorted all the A1 words in our word bank. You are still learning 1 of them.")
    }

    func testWordsStillToLearn() {
        let a1 = ids(.a1), b1 = ids(.b1), record = { (step: Int, days: Double) in ReviewRecord(step: step, due: self.start, lastSeen: self.start + days * 86_400) }
        // Said not to be known, known, practised, learned, and said not to be known at another level.
        let some = marks([(a1[0], false), (a1[1], true), (b1[0], false)]), records = [a1[2]: record(0, 1), a1[3]: record(5, 1), a1[1]: record(1, 1)]
        XCTAssertEqual(LearningWords.list(marks: some, records: records).map(\.id), [a1[2], b1[0], a1[0]], "the latest first")
        XCTAssertEqual(LearningWords.list(level: .a1, marks: some, records: records).map(\.id), [a1[2], a1[0]])

        var type = LearningWords.type(level: .a1)
        XCTAssertTrue(type.practisesLearningWords && !type.unlocksApps && !type.testsKnownWords)
        XCTAssertEqual(Set(LearningWords.entries(for: type, marks: some, records: records, using: &generator).map(\.id)), [a1[0], a1[2]])
        type.wordCount = 1
        XCTAssertEqual(LearningWords.entries(for: type, marks: some, records: records, using: &generator).map(\.id), [a1[0]], "not practised yet")
    }

    func testExercisesMakeRoomForWordsSaidNotToBeKnown() {
        let words = VocabularyContent.entries.filter { $0.level ?? .a1 <= .b1 }
        // Easy words, a few of which can also turn up as part of the usual mix.
        let unknown = marks(words.filter { $0.level == .a1 }.prefix(20).map { ($0.id, false) })
        let picked = { (records: [String: ReviewRecord]) in
            EntrySelector.select(10, from: words, records: records, marks: unknown, now: self.start + 86_400, using: &self.generator).filter { unknown[$0.id] != nil }.map(\.id)
        }
        XCTAssertTrue(Set(picked([:])).isSuperset(of: unknown.sorted { $0.value.date < $1.value.date }.prefix(5).map(\.key)), "half, the longest waiting first")
        let due = words.filter { $0.level == .b1 }.prefix(10).map { ($0.id, ReviewRecord(step: 1, due: start, lastSeen: start)) }
        XCTAssertTrue((3...5).contains(picked(Dictionary(uniqueKeysWithValues: due)).count), "reviews keep their half")
    }

    func testBasicWordsAndVerbsCanBeSortedAtAnyLevel() throws {
        for french in ["bonjour", "avoir", "se laver"] {
            let word = try XCTUnwrap(Catalog.wordsToSort.first { $0.answers(in: .french).contains(french) }, french)
            // With everything else sorted, it is what is left.
            let marks = Dictionary(uniqueKeysWithValues: Catalog.wordsToSort.filter { $0.id != word.id }.map { ($0.id, WordMark(isKnown: true, date: start)) })
            XCTAssertEqual(WordSorter.next(level: .b1, marks: marks, records: [:], using: &generator)?.id, word.id)
            XCTAssertEqual(Catalog.wordToKnow(word.id), word)
        }
        XCTAssertEqual(Set(Catalog.wordsToSort.map(\.id)).count, Catalog.wordsToSort.count)
        XCTAssertFalse(Catalog.wordsToKnow.contains { $0.id.hasPrefix("verb/") }, "the widget is as before")
    }

    func testUnknownVerbReachesTheWidgetOnce() throws {
        let deck = try XCTUnwrap(DeckBuilder.refreshed(nil, level: .b1, records: [:], now: start, using: &generator))
        let marks = ["verb/avoir/meaning": WordMark(isKnown: false, date: start + 60)]
        let next = try XCTUnwrap(DeckBuilder.refreshed(deck, level: .b1, records: [:], marks: marks, now: start + 90, using: &generator))
        XCTAssertTrue(next.cards.contains { $0.french == "avoir" })
        XCTAssertNil(DeckBuilder.refreshed(next, level: .b1, records: [:], marks: marks, now: start + 120, using: &generator))
    }

    func testWidgetLeavesOutKnownWordsAndGoesAboveTheLevel() throws {
        let a1 = ids(.a1)
        let first = try XCTUnwrap(DeckBuilder.refreshed(nil, level: .a1, records: [:], now: start, using: &generator))
        XCTAssertEqual(first.level, 1)
        let known = marks(a1.prefix(8).map { ($0, true) })
        let second = try XCTUnwrap(DeckBuilder.refreshed(first, level: .a1, records: [:], marks: known, now: start + 60, using: &generator))
        XCTAssertEqual(second.level, 2)
        XCTAssertTrue(second.cards.allSatisfy { known[$0.id] == nil && Catalog.wordToKnow($0.id)?.level == .a2 })
        XCTAssertNil(DeckBuilder.refreshed(second, level: .a1, records: [:], marks: known, now: start + 120, using: &generator))
    }

    func testWordsToLearnGoIntoTheWidget() throws {
        let deck = try XCTUnwrap(DeckBuilder.refreshed(nil, level: .a2, records: [:], now: start, using: &generator))
        // "Keep showing me" on a word in the widget must not shuffle it away.
        let kept = [deck.cards[0].id: WordMark(isKnown: false, date: start + 60)]
        XCTAssertNil(DeckBuilder.refreshed(deck, level: .a2, records: [:], marks: kept, now: start + 90, using: &generator))
        // Words above the level get in too, if the user sorted them.
        let unknown = marks(ids(.c1).prefix(6).map { ($0, false) })
        let next = try XCTUnwrap(DeckBuilder.refreshed(deck, level: .a2, records: [:], marks: unknown, now: start + 90, using: &generator))
        XCTAssertTrue(Set(next.cards.map(\.id)).isSuperset(of: unknown.keys))
    }

    func testWidgetDropsAWordStraightAway() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let store = WordDeckStore(folder: folder)
        try store.save(WordDeck(cards: ["a", "b"].map { .init(id: $0, french: $0, english: $0) }, level: 1, made: start))
        try store.markKnown("a", at: start)
        XCTAssertEqual(store.currentDeck?.cards.map(\.id), ["b"])
        XCTAssertEqual(store.known, ["a": start])
        try store.markKnown("b", at: start)
        XCTAssertEqual(store.currentDeck?.cards.count, 2, "an empty widget would help nobody")
        store.clearKnown()
        XCTAssertEqual(store.known, [:])
    }

    func testLinkCarriesAnyWord() throws {
        for word in Catalog.wordsToSort {
            XCTAssertEqual(WordLink.id(in: try XCTUnwrap(WordLink.url(for: word.id))), word.id)
        }
        XCTAssertNil(WordLink.id(in: URL(string: "https://word?id=x")!))
    }
}
