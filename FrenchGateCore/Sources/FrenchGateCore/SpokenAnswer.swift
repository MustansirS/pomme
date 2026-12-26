import Foundation

extension Spoken {
    /// What to put in the answer box. Whatever sounds like a right answer is written like it: nobody can hear that "parlent" ends in "ent".
    public static func written(_ heard: String, accepted: [String]) -> String {
        let text = spelledOut(heard.trimmingCharacters(in: .whitespacesAndNewlines))
        guard text.contains(where: \.isLetter) else { return "" }
        return accepted.first { matches(text, $0) } ?? text
    }

    /// Phones write "2 chats" and "8h30" for what was said as "deux chats" and "huit heures trente".
    static func spelledOut(_ text: String) -> String {
        let hours = text.replacing(/\b(\d{1,2}) ?h ?(\d{2})?\b/) { match in
            let hour = Int(match.1)!
            return (hour == 1 ? "une heure" : "\(hour) heures") + (match.2.map { $0 == "00" ? "" : " \(Int($0)!)" } ?? "")
        }
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "fr_FR")
        formatter.numberStyle = .spellOut
        return hours.replacing(/\d+/) { match in
            Int(match.0).flatMap { formatter.string(from: $0 as NSNumber) } ?? String(match.0)
        }
    }
}

/// Decides when someone has finished speaking. New words can take a while to appear, so the sound counts too.
public struct EndOfSpeech: Sendable {
    /// Much softer than the loudest moment so far is taken for silence, in decibels.
    static let softer = 20.0
    /// In seconds. Noise in the room can keep it listening for `longestWait` at most.
    static let afterWords = 1.5, afterSound = 1.0, longestWait = 4.0

    private var loudest = -Double.infinity
    private var lastSound: Double?

    public init() {}

    public mutating func hear(level: Double, at time: Double) {
        loudest = max(loudest, level)
        if level > loudest - Self.softer { lastSound = time }
    }

    /// - Parameter lastWord: when the text last changed. Until then it keeps listening.
    public func isOver(at time: Double, lastWord: Double?) -> Bool {
        guard let lastWord, time - lastWord > Self.afterWords else { return false }
        return time - lastWord > Self.longestWait || time - (lastSound ?? lastWord) > Self.afterSound
    }
}
