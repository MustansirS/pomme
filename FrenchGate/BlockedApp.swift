import Foundation

/// The apps that need a finished session. One unlock covers all of them.
enum BlockedApp: String, CaseIterable, Identifiable {
    case instagram = "Instagram"
    case youtube = "YouTube"

    var id: Self { self }
    var name: String { rawValue }
    var url: URL { URL(string: self == .instagram ? "instagram://" : "youtube://")! }

    static let allNames = allCases.map(\.name).formatted(.list(type: .and))
}
