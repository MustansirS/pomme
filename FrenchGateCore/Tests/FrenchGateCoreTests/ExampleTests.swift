import XCTest
@testable import FrenchGateCore

final class ExampleTests: XCTestCase {
    func testEveryWordHasTwoExamplesThatContainIt() {
        let words = Catalog.wordsToSort + Catalog.words
        XCTAssertEqual(Set(words.map(\.id)), Set(Catalog.exampleLines.keys.map(String.init)))
        var seen = Set<String>()
        for word in Set(words.map(\.id)).sorted() {
            let examples = Catalog.examples(for: word)
            XCTAssertEqual(examples.count, 2, word)
            for example in examples {
                XCTAssertFalse(example.word.isEmpty || example.english.isEmpty, word)
                XCTAssertFalse(example.french.contains("*"), word)
                XCTAssertTrue(seen.insert(example.french).inserted, "used twice: \(example.french)")
            }
        }
    }

    func testOnlySingleWordsHaveExamples() throws {
        let example = try XCTUnwrap(Catalog.examples(for: "word/le savon").first)
        XCTAssertEqual([example.before, example.word, example.after, example.english], ["Où est le ", "savon", " ?", "Where's the soap?"])
        XCTAssertEqual(Catalog.examples(for: "verb/avoir/meaning").count, 2)
        XCTAssertEqual(Catalog.examples(for: "verb/avoir/present/je"), [])
        XCTAssertEqual(Catalog.examples(for: "sentence/t607731"), [])
    }
}
