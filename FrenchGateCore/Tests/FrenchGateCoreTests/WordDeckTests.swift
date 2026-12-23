import WordDeck
import XCTest
@testable import FrenchGateCore

final class WordDeckTests: XCTestCase {
    private let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private var generator = SystemRandomNumberGenerator()
    private func record(_ step: Int) -> ReviewRecord { ReviewRecord(step: step, due: start, lastSeen: start) }

    func testEachTapMovesOn() {
        let next = WordTurn(since: start).tapped(at: start + 60)
        XCTAssertEqual(next, WordTurn(position: 1, since: start + 60), "and the new word gets its full half hour")
        XCTAssertEqual(next.tapped(at: start + 90).position, 2)
    }

    func testTurnSavedByAnEarlierVersionStillOpens() throws {
        let old = Data(#"{"position":3,"isRevealed":true,"since":0}"#.utf8)
        XCTAssertEqual(try JSONDecoder().decode(WordTurn.self, from: old).position, 3)
    }

    func testDoubleTapCountsOnce() {
        let once = WordTurn(since: start).tapped(at: start + 60)
        XCTAssertEqual(once.tapped(at: start + 60.6), once)
        XCTAssertEqual(once.tapped(at: start + 61.1).position, 2)
    }

    func testWordsChangeByThemselves() {
        let turn = WordTurn(position: 4, since: start)
        XCTAssertEqual(turn.advanced(to: start + 9 * 60), turn)
        let later = turn.advanced(to: start + 25 * 60)
        XCTAssertEqual(later.position, 6)
        XCTAssertEqual(later.advanced(to: start + 29 * 60), later)
        XCTAssertEqual(turn.advanced(to: start - 999), turn, "a clock turned back changes nothing")
        // A tap after an automatic change moves on from the word on screen, not the old one.
        XCTAssertEqual(turn.tapped(at: start + 25 * 60).position, 7)
    }

    func testLockScreenFollowsTheClock() {
        let turn = WordTurn.byClock(at: Date(timeIntervalSinceReferenceDate: 6_000))
        XCTAssertEqual(turn, WordTurn(position: 10, since: Date(timeIntervalSinceReferenceDate: 6_000)))
        // Two widgets drawn at different moments show the same word, and change at the same time.
        XCTAssertEqual(WordTurn.byClock(at: Date(timeIntervalSinceReferenceDate: 6_599)), turn)
        XCTAssertEqual(WordTurn.byClock(at: Date(timeIntervalSinceReferenceDate: 6_600)), turn.advanced(to: turn.since + 600))
    }

    func testDeckGoesRoundAndSurvivesBeingEmpty() {
        let card = { WordDeck.Card(id: $0, french: $0, english: $0) }
        let deck = WordDeck(cards: ["a", "b"].map(card), level: 1, made: start)
        XCTAssertEqual(WordTurn(position: 5, since: start).card(in: deck)?.id, "b")
        XCTAssertNil(WordTurn(since: start).card(in: WordDeck(cards: [], level: 1, made: start)))
    }

    func testDeckLeavesOutLearnedWordsAndIncludesShakyOnes() throws {
        let words = VocabularyContent.entries.filter { $0.level == .a1 }.map(\.id)
        var records = Dictionary(uniqueKeysWithValues: words.prefix(30).map { ($0, record(5)) })
        for id in words[30..<35] { records[id] = record(0) }
        let deck = try XCTUnwrap(DeckBuilder.refreshed(nil, level: .a2, records: records, now: start, using: &generator))
        let ids = Set(deck.cards.map(\.id))
        XCTAssertEqual(deck.cards.count, 40)
        XCTAssertEqual(ids.count, 40)
        XCTAssertTrue(ids.isDisjoint(with: words.prefix(30)))
        XCTAssertTrue(ids.isSuperset(of: words[30..<35]))
        XCTAssertTrue(deck.cards.allSatisfy { !$0.french.contains("/") && !$0.english.isEmpty })
    }

    func testDeckIsKeptUntilItNoLongerFits() throws {
        let deck = try XCTUnwrap(DeckBuilder.refreshed(nil, level: .a1, records: [:], now: start, using: &generator))
        XCTAssertNil(DeckBuilder.refreshed(deck, level: .a1, records: [:], now: start + 3600, using: &generator))
        XCTAssertNotNil(DeckBuilder.refreshed(deck, level: .b1, records: [:], now: start + 3600, using: &generator))
        XCTAssertNotNil(DeckBuilder.refreshed(deck, level: .a1, records: [:], now: start + 90_000, using: &generator))
        XCTAssertNotNil(DeckBuilder.refreshed(deck, level: .a1, records: [deck.cards[0].id: record(3)], now: start, using: &generator))
    }

    func testEveryWordLearnedStillGivesADeck() throws {
        let all = (VocabularyContent.entries + NounContent.entries).map(\.id)
        let records = Dictionary(all.map { ($0, record(6)) }, uniquingKeysWith: { a, _ in a })
        XCTAssertEqual(DeckBuilder.refreshed(nil, level: .c1, records: records, now: start, using: &generator)?.cards.count, 40)
    }

    func testStoreReadsBackWhatItSaved() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let store = WordDeckStore(folder: folder)
        XCTAssertNil(store.deck)
        let turn = WordTurn(position: 3, since: start)
        try store.save(turn)
        XCTAssertEqual(store.turn, turn)
    }
}
