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
                PlateCorners(inset: 4)
                    .strokeBorder(filled ? Theme.onAction.opacity(0.35) : Theme.line.opacity(0.6), lineWidth: 1)
            }
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.7 : 1)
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
    func panel(edge: Color = Theme.line.opacity(0.55)) -> some View {
        padding(16)
            .background(Theme.panel, in: PlateCorners())
            .overlay { PlateCorners().strokeBorder(edge, lineWidth: 1.5) }
            .overlay { PlateCorners(inset: 4).strokeBorder(edge.opacity(0.4), lineWidth: 0.75) }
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
