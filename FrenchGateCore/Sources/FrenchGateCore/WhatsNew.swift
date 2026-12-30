import Foundation

/// One version of the app, and what it brought.
public struct Release: Hashable, Identifiable, Sendable {
    public struct Change: Hashable, Sendable {
        public let title: String
        public let details: String
    }

    public let version: String
    public let changes: [Change]
    public var id: String { version }
}

/// Reads `whats_new.md`. Its first line is the version of the app, as Xcode's setting has to say too,
/// and GitHub takes the text of the release from it.
public enum WhatsNew {
    /// What had been given out before this page existed.
    public static let firstVersion = "1.0.0"

    /// The newest first.
    public static let releases: [Release] = {
        guard let url = Bundle.module.url(forResource: "whats_new", withExtension: "md"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { fatalError("The notes of this version are missing") }
        return parse(text)
    }()

    public static var version: String { releases[0].version }

    /// What a user of this older version hasn't seen yet.
    public static func since(_ version: String) -> [Release] { since(version, in: releases) }

    static func since(_ version: String, in releases: [Release]) -> [Release] {
        releases.filter { numbers(version).lexicographicallyPrecedes(numbers($0.version)) }
    }

    /// 1.10.0 comes after 1.9.0.
    private static func numbers(_ version: String) -> [Int] { version.split(separator: ".").map { Int($0) ?? 0 } }

    /// `# 1.2.3`, then `- **Title.** Details` for each change.
    static func parse(_ text: String) -> [Release] {
        var releases: [(version: String, changes: [Release.Change])] = []
        for line in text.split(separator: "\n") {
            if line.hasPrefix("# ") {
                releases.append((String(line.dropFirst(2)), []))
            } else {
                let parts = line.dropFirst(4).components(separatedBy: ".** ")
                guard line.hasPrefix("- **"), parts.count == 2, !releases.isEmpty else { fatalError("Can't read: \(line)") }
                releases[releases.count - 1].changes.append(.init(title: parts[0], details: parts[1].replacing("*", with: "")))
            }
        }
        return releases.map { Release(version: $0.version, changes: $0.changes) }
    }
}
