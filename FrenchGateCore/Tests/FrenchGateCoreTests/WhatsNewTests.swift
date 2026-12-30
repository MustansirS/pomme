import XCTest
@testable import FrenchGateCore

final class WhatsNewTests: XCTestCase {
    func testEveryVersionHasNotes() {
        let releases = WhatsNew.releases
        XCTAssertTrue(releases.allSatisfy { !$0.changes.isEmpty && !$0.changes.contains { ($0.title + $0.details).contains("*") } })
        for (newer, older) in zip(releases, releases.dropFirst()) {
            XCTAssertEqual(WhatsNew.since(older.version, in: [newer, older]), [newer], "the newest comes first")
        }
    }

    /// Xcode keeps the version in its project file, where it is easily forgotten.
    func testXcodeHasTheSameVersion() throws {
        let project = URL(filePath: #filePath).appending(path: "../../../../FrenchGate.xcodeproj/project.pbxproj").standardized
        let lines = try String(contentsOf: project, encoding: .utf8).split(separator: "\n").filter { $0.contains("MARKETING_VERSION") }
        XCTAssertEqual(lines.count, 4)
        XCTAssertTrue(lines.allSatisfy { $0.hasSuffix(" = \(WhatsNew.version);") }, "MARKETING_VERSION should be \(WhatsNew.version)")
    }

    func testOnlyWhatWasMissedIsShown() {
        let releases = WhatsNew.parse("# 1.10.0\n\n- **C.** c\n\n# 1.9.1\n- **B.** b\n- **B2.** *b2*\n\n# 1.9.0\n- **A.** a\n")
        func since(_ version: String) -> [String] { WhatsNew.since(version, in: releases).map(\.version) }
        XCTAssertEqual(since("1.0.0"), ["1.10.0", "1.9.1", "1.9.0"])
        XCTAssertEqual(since("1.9.1"), ["1.10.0"])
        XCTAssertEqual(since("1.10.0"), [])
        XCTAssertEqual(since("2.0.0"), [])
        XCTAssertEqual(releases[1].changes, [.init(title: "B", details: "b"), .init(title: "B2", details: "b2")])
        XCTAssertEqual(WhatsNew.since(WhatsNew.firstVersion), WhatsNew.releases)
    }
}
