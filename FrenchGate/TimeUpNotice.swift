import FrenchGateCore
import UserNotifications

/// An optional notification at the moment an unlock ends.
enum TimeUpNotice {
    private static let id = "time-is-up"

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// Replaces any earlier notice, so earning more time moves it.
    static func schedule(for unlock: Unlock?, now: Date = Date()) {
        cancel()
        guard let left = unlock?.timeLeft(at: now), left > 1 else { return }
        let content = UNMutableNotificationContent()
        content.title = "Time is up"
        content.body = "\(BlockedApp.allNames) are locked again. Another exercise earns more time."
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: left, repeats: false)
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    static func cancel() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }
}
