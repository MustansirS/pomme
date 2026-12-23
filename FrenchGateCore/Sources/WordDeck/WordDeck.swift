import Foundation

/// The words shown by the widget. It knows nothing about progress, so looking or turning can't change any.
public struct WordDeck: Codable, Hashable, Sendable {
    public struct Card: Codable, Hashable, Sendable {
        public let id: String
        public let french: String
        public let english: String

        public init(id: String, french: String, english: String) {
            self.id = id
            self.french = french
            self.english = english
        }
    }

    public let cards: [Card]
    /// The level it was made for, and when, so the app can tell that it needs a new one.
    public let level: Int
    public let made: Date

    public init(cards: [Card], level: Int, made: Date) {
        self.cards = cards
        self.level = level
        self.made = made
    }

    /// The deck without words marked as known since it was made. If that is all of them, the old words stay.
    public func without(_ known: some Collection<String>) -> WordDeck {
        let left = cards.filter { !known.contains($0.id) }
        return left.isEmpty ? self : WordDeck(cards: left, level: level, made: made)
    }
}

/// The address that opens one word in the app, from a tap on the Lock Screen.
public enum WordLink {
    public static func url(for id: String) -> URL? {
        var parts = URLComponents()
        (parts.scheme, parts.host, parts.queryItems) = ("frenchgate", "word", [URLQueryItem(name: "id", value: id)])
        return parts.url
    }

    public static func id(in url: URL) -> String? {
        guard url.scheme == "frenchgate", url.host() == "word" else { return nil }
        return URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "id" }?.value
    }
}

/// Where the widget is in its deck. Words change by themselves, worked out from the time.
public struct WordTurn: Codable, Hashable, Sendable {
    public static let interval: TimeInterval = 10 * 60

    public private(set) var position: Int
    public private(set) var since: Date

    public init(position: Int = 0, since: Date) {
        self.position = position
        self.since = since
    }

    /// The turn as it stands at a later time: a new word every ten minutes.
    public func advanced(to now: Date) -> WordTurn {
        let steps = Int(max(0, now.timeIntervalSince(since)) / Self.interval)
        guard steps > 0 else { return self }
        return WordTurn(position: position + steps, since: since + Double(steps) * Self.interval)
    }

    /// A tap moves on to the next word, unless the word only just changed: that is a double tap.
    public func tapped(at now: Date) -> WordTurn {
        let current = advanced(to: now)
        guard abs(now.timeIntervalSince(current.since)) >= 1 else { return current }
        return WordTurn(position: current.position + 1, since: now)
    }

    /// The Lock Screen's turn. It comes from the clock alone, so separate widgets always agree.
    public static func byClock(at now: Date) -> WordTurn {
        let step = (now.timeIntervalSinceReferenceDate / interval).rounded(.down)
        return WordTurn(position: max(0, Int(step)), since: Date(timeIntervalSinceReferenceDate: step * interval))
    }

    public func card(in deck: WordDeck) -> WordDeck.Card? {
        deck.cards.isEmpty ? nil : deck.cards[position % deck.cards.count]
    }
}

/// A few small files in a folder that the app and the widget share.
public struct WordDeckStore: Sendable {
    private let folder: URL

    public init(folder: URL) { self.folder = folder }

    /// `nil` if the app was signed without the shared folder; everything else still works.
    public static var shared: WordDeckStore? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.frenchgate.personal").map(WordDeckStore.init)
    }

    public var deck: WordDeck? { read("deck.json") }
    public var turn: WordTurn? { read("turn.json") }

    /// Words marked as known on the widget, and when, until the app has taken them over.
    public var known: [String: Date] { read("known.json") ?? [:] }
    /// What the widget should show right now.
    public var currentDeck: WordDeck? { deck.map { $0.without(known.keys) } }

    public func markKnown(_ id: String, at now: Date) throws { try write(known.merging([id: now]) { first, _ in first }, "known.json") }
    /// The theme chosen in the app, so that the widget can match it.
    public var themeName: String? { read("theme.json") }
    public func save(themeName: String) throws { try write(themeName, "theme.json") }

    public func clearKnown() { try? FileManager.default.removeItem(at: folder.appending(path: "known.json")) }

    public func save(_ deck: WordDeck) throws { try write(deck, "deck.json") }
    public func save(_ turn: WordTurn) throws { try write(turn, "turn.json") }

    private func read<T: Decodable>(_ name: String) -> T? {
        (try? Data(contentsOf: folder.appending(path: name))).flatMap { try? JSONDecoder().decode(T.self, from: $0) }
    }

    private func write(_ value: some Encodable, _ name: String) throws {
        try JSONEncoder().encode(value).write(to: folder.appending(path: name), options: .atomic)
    }
}
