import XCTest
@testable import FrenchGateCore

final class WordListTests: XCTestCase {
    private func words(_ french: String...) -> [Entry] { french.map { word in Catalog.wordsToSort.first { $0.answers(in: .french)[0] == word }! } }
    private func arranged(_ words: [Entry], _ order: WordList.Order, _ grouping: WordList.Grouping) -> [String] {
        WordList.arrange(words, order: order, by: grouping).flatMap { group in (group.title.isEmpty ? [] : ["# " + group.title]) + group.words.map { $0.answers(in: .french)[0] } }
    }

    func testEveryWordHasATopicAndEveryNounAGender() {
        let shown = Catalog.wordsToSort.map { $0.answers(in: .french)[0] }
        XCTAssertEqual(Set(shown), Set(WordList.facts.keys))
        XCTAssertEqual(WordList.topics.count, 21)
        for word in Catalog.wordsToSort {
            let french = word.answers(in: .french)[0]
            let topics = word.facts?.topics ?? []
            XCTAssertTrue((1...3).contains(topics.count) && Set(topics).count == topics.count, french)
            XCTAssertEqual(word.facts?.gender != nil, word.wordKind == .nouns, french)
            if french.hasPrefix("le ") { XCTAssertEqual(word.facts?.gender, .masculine, french) }
            if french.hasPrefix("la ") { XCTAssertEqual(word.facts?.gender, .feminine, french) }
            XCTAssertEqual(word.facts?.singular != nil, french.hasPrefix("les "), french)
            // Otherwise the two could never stand side by side.
            if let singular = word.facts?.singular.flatMap({ WordList.facts[$0] }) {
                XCTAssertEqual(singular.topics, word.facts?.topics, french)
                XCTAssertEqual(singular.gender, word.facts?.gender, french)
            }
        }
    }

    func testOrder() {
        let some = words("les cheveux", "se laver", "la voiture", "l'œil", "manger", "l'été", "le cheveu", "les chaussures")
        XCTAssertEqual(arranged(some, .alphabetical, .none), ["les chaussures", "le cheveu", "les cheveux", "l'été", "se laver", "manger", "l'œil", "la voiture"])
        XCTAssertEqual(arranged(some, .newest, .none), ["se laver", "la voiture", "l'œil", "manger", "l'été", "le cheveu", "les cheveux", "les chaussures"])
        XCTAssertEqual(arranged(words("les cheveux", "manger"), .newest, .none), ["les cheveux", "manger"], "no singular to stand beside")
    }

    func testGroups() {
        let some = words("les vacances", "l'eau", "manger", "le pain", "l'élève", "l'échapper belle")
        XCTAssertEqual(arranged(some, .alphabetical, .gender), ["# Masculine nouns", "le pain", "# Feminine nouns", "l'eau", "les vacances", "# Nouns that can be both", "l'élève",
                                                                 "# Other words", "l'échapper belle", "manger"])
        XCTAssertEqual(arranged(some, .newest, .topic), ["# Arts and leisure", "les vacances", "# Everyday actions", "manger", "# Food and drink", "l'eau", "manger", "le pain", "# Sayings", "l'échapper belle", "# School and work", "l'élève", "# Town and travel", "les vacances"])
    }

    func testAskingOnlyOneTopic() {
        let type = KnownWordTest.type(kinds: [.verbs], topic: "Food and drink", count: 50, direction: .mixed)
        XCTAssertEqual(words("manger", "le pain", "parler").map { KnownWordTest.asks($0, in: type) }, [true, false, false])
        let anyKind = KnownWordTest.type(kinds: [], topic: "Food and drink", count: 50, direction: .mixed)
        XCTAssertEqual(words("manger", "le pain", "parler").map { KnownWordTest.asks($0, in: anyKind) }, [true, true, false])
    }
}
