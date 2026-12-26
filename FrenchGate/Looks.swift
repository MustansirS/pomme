import SwiftUI

extension Look {
    static func named(_ id: ThemeID) -> Look {
        switch id {
        case .medieval: medieval
        case .cyberpunk: cyberpunk
        case .olympus: olympus
        case .eclipse: eclipse
        case .transhumans: transhumans
        case .catKing: catKing
        }
    }

    /// Falls back to the standard theme if the name is missing or from a newer version.
    static func saved(as name: String?) -> Look { named(name.flatMap(ThemeID.init) ?? .standard) }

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

    static let transhumans = Look(
        id: .transhumans, name: "Transhumans", summary: "Ink, paper and spare parts", isDark: false,
        background: rgb(0.965, 0.949, 0.914), backgroundEnd: rgb(0.937, 0.906, 0.847),
        panel: rgb(1.0, 0.998, 0.992), line: rgb(0.078, 0.071, 0.063), text: rgb(0.078, 0.071, 0.063), muted: rgb(0.35, 0.33, 0.30),
        action: rgb(0.078, 0.071, 0.063), good: rgb(0.10, 0.42, 0.235), bad: rgb(0.725, 0.17, 0.08), accent: rgb(0.17, 0.31, 0.77),
        onAction: rgb(0.995, 0.985, 0.960), ink: rgb(0.078, 0.071, 0.063),
        display: "Futura-CondensedExtraBold", body: .default, corners: .brushed, frame: .strokes,
        mascot: .robo, disc: [rgb(1.0, 0.788, 0.157), rgb(1.0, 0.788, 0.157)], highlight: rgb(0.725, 0.17, 0.08))

    static let catKing = Look(
        id: .catKing, name: "Cat King", summary: "A stolen crown and a gate nailed shut", isDark: true,
        background: rgb(0.078, 0.031, 0.071), backgroundEnd: rgb(0.170, 0.055, 0.120),
        panel: rgb(0.133, 0.055, 0.114), line: rgb(0.68, 0.27, 0.40), text: rgb(1.0, 0.925, 0.870), muted: rgb(0.83, 0.68, 0.69),
        action: rgb(1.0, 0.76, 0.235), good: rgb(0.42, 0.88, 0.62), bad: rgb(1.0, 0.45, 0.41), accent: rgb(0.36, 0.82, 0.93),
        onAction: rgb(0.133, 0.040, 0.090), ink: rgb(0.133, 0.040, 0.090),
        display: "Futura-Bold", body: .default, corners: .round, frame: .nails,
        mascot: .plainCat, disc: [rgb(1.0, 0.71, 0.18), rgb(1.0, 0.48, 0.17)])
}
