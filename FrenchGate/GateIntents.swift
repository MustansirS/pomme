import AppIntents
import Foundation
import FrenchGateCore

/// What the Shortcuts automation asks each time Instagram or YouTube opens.
struct AppsUnlockedIntent: AppIntent {
    static let title: LocalizedStringResource = "Are My Apps Unlocked?"
    static let description = IntentDescription("True while you have earned time, or when blocking is turned off in French Gate.")

    func perform() async throws -> some IntentResult & ReturnsValue<Bool> {
        GateCheck.recordRun()
        return .result(value: GateCheck.isUnlocked())
    }
}

/// Opens French Gate at the session that earns time.
struct StartFrenchSessionIntent: AppIntent {
    static let title: LocalizedStringResource = "Start French Exercise"
    static let description = IntentDescription("Opens French Gate and starts the exercise that unlocks your apps.")
    static let openAppWhenRun = true

    @MainActor func perform() async throws -> some IntentResult {
        AppModel.current?.startUnlockSession()
        return .result()
    }
}

/// Lists both actions in Shortcuts as soon as the app is installed.
struct GateShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: StartFrenchSessionIntent(), phrases: ["Start a \(.applicationName) exercise"],
                    shortTitle: "Start French Exercise", systemImageName: "lock.open.fill")
        AppShortcut(intent: AppsUnlockedIntent(), phrases: ["Is \(.applicationName) unlocked"],
                    shortTitle: "Are My Apps Unlocked?", systemImageName: "questionmark.circle.fill")
    }
}

/// Reads only small saved values, so it can answer while the app is in the background.
enum GateCheck {
    static let blockingKey = "blockingOn", lastRunKey = "lastGateCheck"

    static func isBlockingOn(_ defaults: UserDefaults = Storage.defaults) -> Bool {
        defaults.object(forKey: blockingKey) == nil || defaults.bool(forKey: blockingKey)
    }

    static func isUnlocked() -> Bool { !isBlockingOn() || Storage.gate.isUnlocked() }

    static func recordRun() { Storage.defaults.set(Date(), forKey: lastRunKey) }
    /// When Shortcuts last asked, which shows that the automation is connected.
    static var lastRun: Date? { Storage.defaults.object(forKey: lastRunKey) as? Date }
}
