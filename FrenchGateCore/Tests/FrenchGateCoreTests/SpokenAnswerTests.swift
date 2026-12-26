import XCTest
@testable import FrenchGateCore

final class SpokenAnswerTests: XCTestCase {
    func testWhatSoundsRightIsWrittenRight() {
        XCTAssertEqual(Spoken.written("Ils parle", accepted: ["ils parlent"]), "ils parlent")
        XCTAssertEqual(Spoken.written("Vin", accepted: ["vingt"]), "vingt")
        XCTAssertEqual(Spoken.written("J'ai 2 chats", accepted: ["J'ai deux chats."]), "J'ai deux chats.")
        XCTAssertEqual(Spoken.written("Il est 8h30", accepted: ["Il est huit heures trente."]), "Il est huit heures trente.")
    }

    /// A mistake stays in the box as it was said.
    func testMistakesAreKept() {
        XCTAssertEqual(Spoken.written("la livre", accepted: ["le livre", "un livre"]), "la livre")
        XCTAssertEqual(Spoken.written("une", accepted: ["un"]), "une")
        XCTAssertEqual(Spoken.written(" ", accepted: ["un"]), "")
    }

    func testNumbersAreSpelledOut() {
        XCTAssertEqual(Spoken.spelledOut("à 1h"), "à une heure")
        XCTAssertEqual(Spoken.spelledOut("à 10 h 00"), "à dix heures")
        XCTAssertEqual(Spoken.spelledOut("16 ans"), "seize ans")
    }

    func testEndOfSpeech() {
        var end = EndOfSpeech()
        for step in 0..<30 { end.hear(level: step < 20 ? -20 : -60, at: Double(step) / 10) }
        XCTAssertFalse(end.isOver(at: 3, lastWord: nil), "nothing understood yet")
        XCTAssertFalse(end.isOver(at: 2.4, lastWord: 0.5), "still speaking a moment ago, though no words have appeared for a while")
        XCTAssertTrue(end.isOver(at: 3, lastWord: 0.5))
        XCTAssertFalse(end.isOver(at: 3, lastWord: 2), "a word has just appeared")
        // A noisy room must not keep it listening for ever.
        for step in 30..<60 { end.hear(level: -25, at: Double(step) / 10) }
        XCTAssertFalse(end.isOver(at: 5, lastWord: 2))
        XCTAssertTrue(end.isOver(at: 6.1, lastWord: 2))
    }
}
