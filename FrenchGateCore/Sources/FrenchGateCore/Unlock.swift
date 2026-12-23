import Foundation

/// An unlock stored as a fixed end time, so it needs no running timer.
public struct Unlock: Codable, Hashable, Sendable {
    public let start: Date
    public let end: Date

    public init(start: Date, end: Date) {
        self.start = start
        self.end = end
    }

    /// Zero once expired. Also zero if the clock was turned back to before the unlock began,
    /// with a minute's grace for ordinary clock corrections.
    public func timeLeft(at now: Date) -> TimeInterval {
        guard now >= start - 60 else { return 0 }
        return max(0, min(end.timeIntervalSince(now), end.timeIntervalSince(start)))
    }
}

/// How an unlock is granted and checked. Version 1 answers a Shortcut; Version 2 could
/// lift a real block instead, without touching the session code.
public protocol Gate: Sendable {
    func currentUnlock() -> Unlock?
    /// Must have saved the unlock by the time it returns, because opening Instagram
    /// immediately asks whether it is unlocked.
    @discardableResult
    func unlock(minutes: Int, at now: Date) throws -> Unlock
}

extension Gate {
    public func timeLeft(at now: Date = Date()) -> TimeInterval { currentUnlock()?.timeLeft(at: now) ?? 0 }
    public func isUnlocked(at now: Date = Date()) -> Bool { timeLeft(at: now) > 0 }
}

/// Keeps the unlock in one small file, written in full before `unlock` returns.
public struct FileGate: Gate {
    private let url: URL

    public init(url: URL) { self.url = url }

    /// A missing or unreadable file means locked.
    public func currentUnlock() -> Unlock? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Unlock.self, from: data)
    }

    @discardableResult
    public func unlock(minutes: Int, at now: Date = Date()) throws -> Unlock {
        let minutes = minutes.clamped(to: SessionType.unlockMinutesRange)
        // A second session never shortens time already earned.
        let remaining = timeLeft(at: now)
        let new = Unlock(start: now, end: now + max(TimeInterval(minutes * 60), remaining))
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(new).write(to: url, options: .atomic)
        return new
    }
}
