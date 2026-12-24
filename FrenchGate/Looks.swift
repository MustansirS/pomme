import SwiftUI

extension Look {
    static func named(_ id: ThemeID) -> Look {
        switch id {
        case .medieval: medieval
        case .cyberpunk: cyberpunk
        case .parchment: parchment
        case .olympus: olympus
        case .eclipse: eclipse
        }
    }

    /// Falls back to the first theme if the name is missing or from a newer version.
    static func saved(as name: String?) -> Look { named(name.flatMap(ThemeID.init) ?? .medieval) }

    private static func rgb(_ red: Double, _ green: Double, _ blue: Double) -> Color { Color(red: red, green: green, blue: blue) }

    static let medieval = Look(
        id: .medieval, name: "Medieval", summary: "A storybook castle by moonlight", isDark: true,
        background: rgb(0.030, 0.045, 0.125), backgroundEnd: rgb(0.125, 0.150, 0.330),
        panel: rgb(0.065, 0.085, 0.200), line: rgb(0.56, 0.64, 0.60), text: rgb(0.96, 0.94, 0.90), muted: rgb(0.72, 0.72, 0.85),
        action: rgb(0.98, 0.82, 0.77), good: rgb(0.62, 0.86, 0.72), bad: rgb(0.95, 0.43, 0.52), accent: rgb(0.66, 0.62, 0.93),
        onAction: rgb(0.030, 0.045, 0.125), ink: rgb(0.030, 0.045, 0.125),
        display: "BodoniSvtyTwoITCTT-Bold", body: .serif, corners: .scooped, frame: .vines,
        mascot: .dragon(.init(body: rgb(0.47, 0.42, 0.80), belly: rgb(0.73, 0.72, 0.96), wing: rgb(0.86, 0.50, 0.62), bone: rgb(0.62, 0.57, 0.92),
                      eye: rgb(1.0, 0.86, 0.55), flame: rgb(1.0, 0.56, 0.42), flameCore: rgb(1.0, 0.90, 0.68), outline: rgb(0.030, 0.045, 0.125))),
        disc: [rgb(1.0, 0.90, 0.86), rgb(0.80, 0.55, 0.62)])

    static let cyberpunk = Look(
        id: .cyberpunk, name: "Cyberpunk", summary: "A neon city that never sleeps", isDark: true,
        background: rgb(0.035, 0.020, 0.080), backgroundEnd: rgb(0.190, 0.040, 0.260),
        panel: rgb(0.080, 0.050, 0.150), line: rgb(0.20, 0.72, 0.80), text: rgb(0.94, 0.97, 1.0), muted: rgb(0.70, 0.70, 0.88),
        action: rgb(0.15, 0.93, 0.95), good: rgb(0.55, 0.98, 0.50), bad: rgb(1.0, 0.36, 0.50), accent: rgb(1.0, 0.45, 0.85),
        onAction: rgb(0.035, 0.020, 0.080), ink: rgb(0.035, 0.020, 0.080),
        display: "AvenirNextCondensed-Heavy", body: .default, corners: .cut, frame: .circuits,
        mascot: .chatBot(.init(shell: rgb(0.78, 0.84, 0.98), shade: rgb(0.44, 0.48, 0.80), chest: rgb(0.95, 0.98, 1.0), screen: rgb(0.08, 0.05, 0.18),
                               glow: rgb(0.20, 0.96, 0.92), plug: rgb(1.0, 0.26, 0.66), outline: rgb(0.035, 0.020, 0.080))),
        disc: [rgb(1.0, 0.80, 0.35), rgb(0.95, 0.20, 0.60)])

    static let parchment = Look(
        id: .parchment, name: "Parchment", summary: "A light theme: the castle by day", isDark: false,
        background: rgb(0.965, 0.930, 0.850), backgroundEnd: rgb(0.900, 0.835, 0.710),
        panel: rgb(0.990, 0.970, 0.915), line: rgb(0.58, 0.45, 0.28), text: rgb(0.20, 0.14, 0.10), muted: rgb(0.40, 0.32, 0.25),
        action: rgb(0.60, 0.15, 0.17), good: rgb(0.16, 0.40, 0.25), bad: rgb(0.67, 0.13, 0.10), accent: rgb(0.22, 0.32, 0.55),
        onAction: rgb(0.995, 0.975, 0.930), ink: rgb(0.20, 0.13, 0.10),
        display: "Cochin-Bold", body: .serif, corners: .round, frame: .vines,
        mascot: .dragon(.init(body: rgb(0.36, 0.56, 0.40), belly: rgb(0.80, 0.86, 0.60), wing: rgb(0.80, 0.42, 0.28), bone: rgb(0.62, 0.74, 0.46),
                      eye: rgb(1.0, 0.86, 0.45), flame: rgb(0.93, 0.42, 0.18), flameCore: rgb(1.0, 0.84, 0.42), outline: rgb(0.20, 0.13, 0.10))),
        disc: [rgb(1.0, 0.90, 0.62), rgb(0.96, 0.70, 0.42)])

    static let olympus = Look(
        id: .olympus, name: "Greek Myths", summary: "Gods and monsters by the Aegean", isDark: false,
        background: rgb(0.800, 0.900, 0.955), backgroundEnd: rgb(0.960, 0.930, 0.860),
        panel: rgb(0.985, 0.985, 0.970), line: rgb(0.70, 0.53, 0.26), text: rgb(0.08, 0.14, 0.26), muted: rgb(0.25, 0.33, 0.45),
        action: rgb(0.04, 0.30, 0.56), good: rgb(0.20, 0.38, 0.14), bad: rgb(0.64, 0.17, 0.09), accent: rgb(0.48, 0.30, 0.03),
        onAction: rgb(0.995, 0.990, 0.970), ink: rgb(0.08, 0.14, 0.26),
        display: "Optima-Bold", body: .serif, corners: .notched, frame: .meander,
        mascot: .pegasus, disc: [rgb(1.0, 0.94, 0.70), rgb(0.98, 0.78, 0.46)])

    static let eclipse = Look(
        id: .eclipse, name: "Eclipse", summary: "Eight worlds under a black sun", isDark: true,
        background: rgb(0.016, 0.020, 0.027), backgroundEnd: rgb(0.050, 0.062, 0.082),
        panel: rgb(0.045, 0.053, 0.070), line: rgb(0.45, 0.53, 0.62), text: rgb(0.91, 0.93, 0.95), muted: rgb(0.60, 0.65, 0.72),
        action: rgb(0.784, 1.0, 0.30), good: rgb(0.25, 0.95, 0.70), bad: rgb(1.0, 0.36, 0.34), accent: rgb(0.71, 0.61, 1.0),
        onAction: rgb(0.020, 0.024, 0.031), ink: rgb(0.020, 0.024, 0.031),
        display: "Futura-Medium", body: .default, corners: .round, frame: .orbits,
        mascot: .ray(.init(light: rgb(0.91, 0.93, 0.95), back: rgb(0.784, 1.0, 0.30), body: rgb(0.13, 0.155, 0.195), deep: rgb(0.03, 0.036, 0.046))),
        disc: [rgb(0.80, 0.85, 0.92), rgb(0.30, 0.35, 0.44)])
}
