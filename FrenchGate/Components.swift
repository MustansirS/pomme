import FrenchGateCore
import SwiftUI

/// Behind every screen.
struct ThemeBackground: View {
    var body: some View {
        LinearGradient(colors: [Theme.background, Theme.backgroundEnd], startPoint: .center, endPoint: .bottom)
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }
}

struct GateButtonStyle: ButtonStyle {
    enum Kind { case filled, outlined }
    var kind = Kind.filled
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let filled = kind == .filled && isEnabled
        configuration.label
            .font(Theme.heading)
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, 12)
            .foregroundStyle(filled ? Theme.onAction : (isEnabled ? Theme.action : Theme.muted))
            .background(filled ? Theme.action : Theme.panel, in: PlateCorners())
            .overlay {
                if Theme.look.corners == .brushed {
                    PlateCorners().strokeBorder(filled ? .clear : Theme.line.opacity(isEnabled ? 1 : 0.35), lineWidth: 2)
                } else {
                    PlateCorners(inset: 4)
                        .strokeBorder(filled ? Theme.onAction.opacity(0.35) : Theme.line.opacity(0.6), lineWidth: 1)
                }
            }
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// A sentence with the word picked out, and its translation.
struct ExampleText: View {
    let example: Example
    var alignment = HorizontalAlignment.leading

    var body: some View {
        var word = AttributedString(example.word)
        word.foregroundColor = Theme.highlight
        return VStack(alignment: alignment, spacing: 2) {
            Text(AttributedString(example.before) + word + AttributedString(example.after)).font(Theme.body).foregroundStyle(Theme.text)
            Text(example.english).font(Theme.caption).foregroundStyle(Theme.muted)
        }
        .multilineTextAlignment(alignment == .center ? .center : .leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: Alignment(horizontal: alignment, vertical: .center))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("example")
    }
}

extension AttributedString {
    /// A French word, with what it takes in quiet brackets if it is a verb and the user wants that.
    init(verb french: String, showsLinks: Bool, linkFont: Font) {
        self.init(french)
        guard showsLinks, let verb = VerbLinks.of(french), verb.infinitive == french, let brackets = verb.inBrackets else { return }
        append(brackets: brackets, font: linkFont)
    }

    mutating func append(brackets: String, font: Font) {
        // The brackets stay in one piece when the line is full.
        var part = AttributedString(" " + brackets.replacing(" ", with: "\u{A0}"))
        part.font = font
        part.foregroundColor = Theme.muted
        self += part
    }
}

/// What a verb takes and what it then means, one line for each.
struct VerbLinksPanel: View {
    let verb: VerbLinks

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("After “\(verb.infinitive)”").font(Theme.heading).foregroundStyle(Theme.muted)
            ForEach(verb.uses, id: \.self) { use in
                VStack(alignment: .leading, spacing: 1) {
                    Text(use.pieces.reduce(into: AttributedString()) { text, piece in
                        var part = AttributedString(piece.text)
                        if piece.isLink {
                            part.foregroundColor = Theme.highlight
                            part.font = Theme.body.bold()
                        }
                        text += part
                    }).font(Theme.body).foregroundStyle(Theme.text)
                    Text(use.meaning).font(Theme.caption).foregroundStyle(Theme.muted)
                }
            }
            if let tip = verb.tip { Text(tip).font(Theme.caption).foregroundStyle(Theme.text) }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel()
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("verb-links")
    }
}

/// One of several options side by side.
struct ChoiceButton: View {
    let text: String
    let isChosen: Bool
    let choose: () -> Void

    var body: some View {
        Button(action: choose) {
            Text(text)
                .font(Theme.heading)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 6)
                .frame(maxWidth: .infinity, minHeight: 46)
                .foregroundStyle(isChosen ? Theme.onAction : Theme.text)
                .background(isChosen ? Theme.accent : Theme.panel, in: PlateCorners(size: 7))
                .overlay { PlateCorners(size: 7).strokeBorder(Theme.line.opacity(isChosen ? 0 : 0.55), lineWidth: 1.5) }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

extension View {
    /// A dark plate with a fine double border.
    func panel(edge: Color = Theme.edge) -> some View {
        padding(16)
            .background(Theme.panel, in: PlateCorners())
            .overlay { PlateCorners().strokeBorder(edge, lineWidth: Theme.look.corners == .brushed ? 2.5 : 1.5) }
            .overlay { if Theme.look.corners != .brushed { PlateCorners(inset: 4).strokeBorder(edge.opacity(0.4), lineWidth: 0.75) } }
    }
}

extension View {
    func themedForm() -> some View {
        font(Theme.body)
            .foregroundStyle(Theme.text)
            .scrollContentBackground(.hidden)
            .scrollDismissesKeyboard(.immediately)
            .background { ThemeBackground() }
            .navigationBarTitleDisplayMode(.inline)
    }
}

struct SectionLabel: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(Theme.heading)
            .foregroundStyle(Theme.muted)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}
