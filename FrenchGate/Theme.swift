import SwiftUI

/// Every colour and font in the app. Change the look here; the drawings are in Artwork.swift.
enum Theme {
    static let night = Color(red: 0.030, green: 0.045, blue: 0.125)
    static let dusk = Color(red: 0.125, green: 0.150, blue: 0.330)
    static let panel = Color(red: 0.065, green: 0.085, blue: 0.200)
    static let vine = Color(red: 0.56, green: 0.64, blue: 0.60)
    static let text = Color(red: 0.96, green: 0.94, blue: 0.90)
    static let muted = Color(red: 0.72, green: 0.72, blue: 0.85)

    /// Things to press: moonlight.
    static let action = Color(red: 0.98, green: 0.82, blue: 0.77)
    /// Unlocked, correct, progress: sage.
    static let good = Color(red: 0.62, green: 0.86, blue: 0.72)
    /// Locked, wrong: pomegranate.
    static let bad = Color(red: 0.95, green: 0.43, blue: 0.52)
    static let lilac = Color(red: 0.66, green: 0.62, blue: 0.93)

    private static func display(_ size: CGFloat, _ style: Font.TextStyle) -> Font {
        .custom("BodoniSvtyTwoITCTT-Bold", size: size, relativeTo: style)
    }
    static let hero = display(40, .largeTitle)
    static let title = display(28, .title2)
    static let heading = display(20, .headline)
    static let readout = display(38, .largeTitle)
    /// Exact sizes for the widget, which has no room to grow.
    static func word(_ size: CGFloat) -> Font { .custom("BodoniSvtyTwoITCTT-Bold", fixedSize: size) }
    static let body = Font.system(.body, design: .serif)
    static let caption = Font.system(.footnote, design: .serif)
}
