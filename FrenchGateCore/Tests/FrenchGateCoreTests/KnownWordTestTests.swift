import XCTest
@testable import FrenchGateCore

final class KnownWordTestTests: XCTestCase {
    private let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private var generator = SystemRandomNumberGenerator()

    func testKindsOfWord() {
        func kind(_ french: String) -> WordKind? { Catalog.wordsToSort.first { $0.answers(in: .french)[0] == french }?.wordKind }
        for (french, expected) in [
            ("la maison", WordKind.nouns), ("l'école", .nouns), ("le tapis", .nouns), ("manger", .verbs), ("se garer", .verbs), ("avoir faim", .verbs), ("gaspiller", .verbs),
            ("grand", .adjectives), ("cher", .adjectives), ("léger", .adjectives), ("bon marché", .adjectives), ("lancinant", .adjectives), ("malade", .adjectives),
            ("bonjour", .other), ("hier", .other), ("lundi", .other), ("au revoir", .other), ("néanmoins", .other), ("d'accord", .other), ("tout le monde", .other),
        ] { XCTAssertEqual(kind(french), expected, french) }
        for kind in WordKind.allCases { XCTAssertGreaterThan(Catalog.wordsToSort.filter { $0.wordKind == kind }.count, 60, kind.name) }
    }

    func testAsksOnlyKnownWordsOfTheChosenKinds() {
        let words = Catalog.wordsToSort
        var marks = Dictionary(uniqueKeysWithValues: words.enumerated().map { ($1.id, WordMark(isKnown: $0 % 2 == 0, date: start + Double($0))) })
        let type = KnownWordTest.type(kinds: [.verbs, .adjectives], count: 20, direction: .mixed)
        let chosen = KnownWordTest.entries(for: type, marks: marks, using: &generator)
        XCTAssertEqual(chosen.count, 20)
        XCTAssertTrue(chosen.allSatisfy { marks[$0.id]?.isKnown == true && [.verbs, .adjectives].contains($0.wordKind) })
        // Those just asked wait until all the others have had a turn.
        for word in chosen { marks[word.id] = WordMark.updated(marks[word.id], isWord: true, correct: true, at: start + 3600) }
        XCTAssertTrue(Set(KnownWordTest.entries(for: type, marks: marks, using: &generator).map(\.id)).isDisjoint(with: chosen.map(\.id)))

        let few = [words[0].id: WordMark(isKnown: true, date: start), words[1].id: WordMark(isKnown: false, date: start)]
        XCTAssertEqual(KnownWordTest.entries(for: KnownWordTest.type(kinds: [], count: 50, direction: .mixed), marks: few, using: &generator).map(\.id), [words[0].id])
    }

    func testEachWordIsAskedOnceAndEarnsNoTime() throws {
        let type = KnownWordTest.type(kinds: [], count: 10, direction: .englishToFrench)
        XCTAssertTrue(type.testsKnownWords)
        XCTAssertFalse(type.unlocksApps)
        XCTAssertFalse(SessionType.starters.contains(where: \.testsKnownWords))
        var session = Session(type: type, entries: Array(Catalog.wordsToSort.prefix(2)), now: start, using: &generator)
        XCTAssertFalse(try XCTUnwrap(session.submit("zut", now: start)).isCorrect)
        XCTAssertFalse(try XCTUnwrap(session.submit("zut", now: start)).isCorrect)
        XCTAssertTrue(session.isFinished)
        XCTAssertEqual(session.missed.count, 2)
    }
}
