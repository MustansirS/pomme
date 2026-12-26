import Foundation

/// The apps that need a finished session. One unlock covers all of them.
enum BlockedApp: String, CaseIterable, Identifiable {
    case instagram = "Instagram"
    case youtube = "YouTube"

    var id: Self { self }
    var name: String { rawValue }

    static let allNames = allCases.map(\.name).formatted(.list(type: .and))
    static let anyName = allCases.map(\.name).formatted(.list(type: .or))
}
