import Foundation
import WordDeck

/// Picks words for the widget that the user doesn't know well yet.
public enum DeckBuilder {
    static let size = 40

    /// A new deck, or `nil` if the old one still fits: same level, made today, with nothing learned or marked since.
    /// - Parameter level: the user's own. The deck goes above it once they know most of its words.
    public static func refreshed(
        _ old: WordDeck?, level: Level, records: [String: ReviewRecord], marks: [String: WordMark] = [:],
        now: Date, using generator: inout some RandomNumberGenerator
    ) -> WordDeck? {
        let level = WordSorter.level(from: level, marks: marks)
        let isDone = { (id: String) in records[id]?.isLearned == true || marks[id]?.isKnown == true }
        if let old, !old.cards.isEmpty, old.level == level.rawValue, abs(now.timeIntervalSince(old.made)) < 86_400,
           !old.cards.contains(where: { isDone($0.id) }), !marks.contains(where: { id, mark in !mark.isKnown && mark.date > old.made && !old.cards.contains { $0.id == id } }) { return nil }

        let words = Catalog.wordsToKnow
        // Practised but shaky, the least known first; then what the user said they don't know;
        // then never seen, from the highest level down.
        let shaky = words.filter { !isDone($0.id) && records[$0.id] != nil }.shuffled(using: &generator)
            .sorted { records[$0.id]!.step < records[$1.id]!.step }
            .filter { $0.level ?? .a1 <= level || marks[$0.id] != nil }
        let unknown = Catalog.wordsToSort.filter { marks[$0.id]?.isKnown == false && records[$0.id] == nil }.shuffled(using: &generator)
        let unseen = words.filter { $0.level ?? .a1 <= level && marks[$0.id] == nil && records[$0.id] == nil }.shuffled(using: &generator)
            .sorted { $0.level ?? .a1 > $1.level ?? .a1 }
        let fresh = unknown + unseen
        var chosen = Array(shaky.prefix(max(size / 2, size - fresh.count)))
        chosen += fresh.prefix(size - chosen.count)
        // Someone who knows every word still gets a widget.
        if chosen.isEmpty { chosen = Array(words.shuffled(using: &generator).prefix(size)) }

        let cards = chosen.shuffled(using: &generator).map { entry in
            WordDeck.Card(id: entry.id, french: entry.answers(in: .french)[0],
                          english: entry.answers(in: .english).prefix(2).joined(separator: " / "))
        }
        return WordDeck(cards: cards, level: level.rawValue, made: now)
    }
}
