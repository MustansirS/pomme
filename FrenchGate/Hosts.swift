import FrenchGateCore
import SwiftUI

extension FrenchGateCore.Section {
    /// Who runs this section.
    var host: CastMember {
        switch self {
        case .vocabulary: .wizard
        case .verbs: .knight
        case .nouns: .queen
        case .prepositions: .ghost
        case .adverbs: .werewolf
        case .cognates: .vampire
        case .grammar: .witch
        case .sentences: .bard
        case .mixed: .dragon
        }
    }

    /// The host's greeting, with its translation.
    var greeting: (french: String, english: String) {
        switch self {
        case .vocabulary: ("Chaque mot est un sort.", "Every word is a spell.")
        case .verbs: ("En avant !", "Forward!")
        case .nouns: ("Le ou la ? Choisis bien.", "Le or la? Choose well.")
        case .prepositions: ("Je passe à travers les murs.", "I pass through walls.")
        case .adverbs: ("Je cours vite, surtout la nuit.", "I run fast, especially at night.")
        case .cognates: ("Méfie-toi des faux amis.", "Beware of false friends.")
        case .grammar: ("Une bonne phrase, c'est une recette.", "A good sentence is a recipe.")
        case .sentences: ("Écoute bien mon histoire.", "Listen well to my story.")
        case .mixed: ("Un peu de tout, s'il te plaît !", "A bit of everything, please!")
        }
    }
}

/// A host that breathes, blinks and reacts.
struct HostView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let host: CastMember
    var mood = CastMember.Mood.calm

    var body: some View {
        MovingHost(host: host, mood: mood, lift: mood == .happy ? 1 : 0)
            .animation(reduceMotion || Motion.isStill ? nil : .spring(duration: 0.5, bounce: 0.4), value: mood)
    }
}

private struct MovingHost: View, Animatable {
    let host: CastMember, mood: CastMember.Mood
    var lift: Double

    nonisolated var animatableData: Double {
        get { lift }
        set { lift = newValue }
    }

    init(host: CastMember, mood: CastMember.Mood, lift: Double) { (self.host, self.mood, self.lift) = (host, mood, lift) }

    var body: some View {
        let (host, mood, lift) = (host, mood, lift)
        Moving(still: 0) { context, size, time in
            let side = min(size.width, size.height)
            var figure = context
            figure.translateBy(x: (size.width - side) / 2, y: size.height - side)
            figure.scaleBy(x: side / 100, y: side / 100)
            // Cheering hops, the ghost floats, and everyone else just breathes.
            let hop = mood == .happy && host != .dragon ? -5 * abs(sin(time * 5)) : 0
            let float = host == .ghost ? 2.5 * sin(time * 1.8) - 2 : 0
            figure.translateBy(x: 0, y: hop + float)
            let wave = lift * (0.85 + 0.15 * sin(time * 10))
            CharacterArt.draw(host, figure, mood: mood, lift: wave, sway: sin(time * 1.6),
                              blink: time.truncatingRemainder(dividingBy: 3.7) > 3.55)
        }
    }
}

/// A host standing still, for lists.
struct HostPortrait: View {
    let host: CastMember

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 100, y: size.height / 100)
            CharacterArt.draw(host, context)
        }
        .accessibilityHidden(true)
    }
}
