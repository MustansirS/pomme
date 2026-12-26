import Observation
import SwiftUI

/// The themes to choose from. To add one: a case here, a `Look` in Looks.swift and a `ThemePack` in ThemePacks.swift.
/// The compiler points out whatever is missing.
enum ThemeID: String, CaseIterable, Identifiable, Sendable {
    case transhumans, medieval, cyberpunk, olympus, eclipse, catKing
    /// In use until the user chooses one. Its icon is the main one in Assets.xcassets.
    static let standard = transhumans
    var id: Self { self }
}

/// The part of a theme that the app and the widget share: colours, lettering and shapes.
struct Look: Sendable {
    enum Corners: Sendable { case scooped, cut, round, notched, brushed }
    enum Frame: Sendable { case vines, circuits, meander, orbits, strokes, nails }

    let id: ThemeID
    let name, summary: String
    let isDark: Bool

    /// Screens fade from one to the other, downwards.
    let background, backgroundEnd: Color
    let panel, line, text, muted: Color
    /// Things to press.
    let action: Color
    /// Unlocked, correct, progress.
    let good: Color
    /// Locked, wrong.
    let bad: Color
    let accent: Color
    /// Writing on top of `action`, `accent`, `good` or `bad`.
    let onAction: Color
    /// Outlines in the drawings.
    let ink: Color

    /// The font for headings, by its PostScript name, and the style of everything else.
    let display: String
    let body: Font.Design
    let corners: Corners
    let frame: Frame

    let mascot: Mascot
    /// The moon or sun behind the widget's mascot, from top to bottom.
    let disc: [Color]
    /// The word picked out in an example, where `action` looks too much like the text.
    var highlight: Color?
}

/// Remembers the look in use. Views that read it are redrawn when it changes.
@Observable
private final class CurrentLook: @unchecked Sendable {
    // Only ever changed on the main thread, by the user or as a widget starts.
    static let shared = CurrentLook()
    var look = Look.named(.standard)
}

/// The current theme's colours and fonts.
enum Theme {
    static var look: Look {
        get { CurrentLook.shared.look }
        set { CurrentLook.shared.look = newValue }
    }

    static var background: Color { look.background }
    static var backgroundEnd: Color { look.backgroundEnd }
    static var panel: Color { look.panel }
    static var line: Color { look.line }
    /// Around panels. Ink doesn't fade.
    static var edge: Color { look.corners == .brushed ? line : line.opacity(0.55) }
    static var text: Color { look.text }
    static var muted: Color { look.muted }
    static var action: Color { look.action }
    static var highlight: Color { look.highlight ?? look.action }
    static var good: Color { look.good }
    static var bad: Color { look.bad }
    static var accent: Color { look.accent }
    static var onAction: Color { look.onAction }
    static var ink: Color { look.ink }

    private static func display(_ size: CGFloat, _ style: Font.TextStyle) -> Font {
        .custom(look.display, size: size, relativeTo: style)
    }
    static var hero: Font { display(40, .largeTitle) }
    static var title: Font { display(28, .title2) }
    static var heading: Font { display(20, .headline) }
    static var readout: Font { display(38, .largeTitle) }
    /// Exact sizes for the widget, which has no room to grow.
    static func word(_ size: CGFloat) -> Font { .custom(look.display, fixedSize: size) }
    static var body: Font { .system(.body, design: look.body) }
    static var caption: Font { .system(.footnote, design: look.body) }
}
