import XCTest
@testable import FrenchGateCore

final class CognateTests: XCTestCase {
    private func words(_ type: SessionType) -> [Exercise] { Catalog.entries(for: type, level: .c1).map { $0.exercise(toFrench: false) } }

    func testEveryWordIsOneOrTheOther() {
        let topics = Dictionary(grouping: CognateContent.entries, by: \.id).mapValues { Set($0.map(\.topic)) }
        XCTAssertEqual(topics.filter { $0.value.count > 1 }.keys.sorted(), [], "in both lists")
        let all = SessionType(section: .cognates)
        XCTAssertEqual(Set(words(all).map { all.cognateKind(of: $0) }), [.cognate, .falseFriend])
        XCTAssertFalse(all.tellsCognateKind)
    }

    func testCognatesOnly() {
        let type = SessionType.cognatesOnly
        XCTAssertFalse(words(type).isEmpty)
        XCTAssertTrue(words(type).allSatisfy { type.cognateKind(of: $0) == .cognate })
        XCTAssertTrue(type.tellsCognateKind)
        XCTAssertEqual(SessionType.starters.filter { $0.section == .cognates }.map(\.name), ["Cognates and faux amis", "Cognates only", "Faux amis only"])
    }

    func testMixedSessionsOnlyTellWhenTheyPractiseCognates() {
        let word = words(.cognatesOnly)[0]
        XCTAssertEqual(SessionType(section: .mixed) { $0.mixedSections = [.cognates, .verbs] }.cognateKind(of: word), .cognate)
        XCTAssertNil(SessionType(section: .mixed) { $0.mixedSections = [.vocabulary] }.cognateKind(of: word))
        XCTAssertNil(SessionType(section: .vocabulary).cognateKind(of: word))
    }
}
