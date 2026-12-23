import XCTest
@testable import FrenchGateCore

final class PasteParserTests: XCTestCase {
    func testGoodLinesAndSeveralAnswers() {
        let lines = PasteParser.parse("la voiture = car / automobile\r\n\n  le chat=cat  ")
        XCTAssertEqual(lines.map(\.id), [1, 3])
        XCTAssertEqual(lines[0].word?.english, ["car", "automobile"])
        XCTAssertEqual(lines[1].word?.french, ["le chat"])
    }

    func testBadLinesAreFlaggedNotDropped() {
        let lines = PasteParser.parse("le chat cat\nle chat = cat = dog\n= cat\nle chat = \nle chat = / ?")
        XCTAssertEqual(lines.map(\.problem),
                       [.missingEquals, .tooManyEquals, .missingFrench, .missingEnglish, .missingEnglish])
        XCTAssertTrue(lines.allSatisfy { $0.word == nil })
    }

    func testDuplicates() {
        let lines = PasteParser.parse("Le Chat = cat\nle chat = kitty\nla sœur = sister",
                                      existing: [Word(french: "la soeur", english: "sister")])
        XCTAssertEqual(lines.map(\.problem), [nil, .duplicate, .duplicate])
    }
}
