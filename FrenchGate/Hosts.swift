import FrenchGateCore
import SwiftUI

extension FrenchGateCore.Section {
    /// Who runs this section in the current theme.
    var host: CastMember { ThemePack.current.host(of: self).character }

    /// The host's greeting, with its translation.
    var greeting: (french: String, english: String) {
        let host = ThemePack.current.host(of: self)
        return (host.french, host.english)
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
            let hop = mood == .happy && host != .mascot ? -5 * abs(sin(time * 5)) : 0
            let float = host == .ghost || host == .drone || host == .hermes ? 2.5 * sin(time * 1.8) - 2 : 0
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
        let _ = Theme.look
        Canvas { context, size in
            context.scaleBy(x: size.width / 100, y: size.height / 100)
            CharacterArt.draw(host, context)
        }
        .accessibilityHidden(true)
    }
}

/// Whoever runs a section, in a square: one host, or the good and the evil one side by side.
struct SectionHostView: View {
    let section: FrenchGateCore.Section
    var mood = CastMember.Mood.calm
    /// In lists nobody moves.
    var isPortrait = false

    var body: some View {
        let hosts = section == .cognates ? ThemePack.current.cognateHosts : [section.host]
        GeometryReader { space in
            let side = min(space.size.width, space.size.height), one = hosts.count == 1 ? side : side * 0.68
            ZStack {
                ForEach(Array(hosts.enumerated()), id: \.element) { index, host in
                    Group {
                        if isPortrait { HostPortrait(host: host) } else { HostView(host: host, mood: mood) }
                    }
                    .frame(width: one, height: one)
                    // The evil one lurks a step behind.
                    .offset(x: hosts.count == 1 ? 0 : (side - one) * (index == 0 ? -0.6 : 0.6), y: hosts.count == 1 ? 0 : side * (index == 0 ? 0.13 : -0.13))
                    .zIndex(Double(-index))
                }
            }
            .frame(width: space.size.width, height: space.size.height)
        }
    }
}
