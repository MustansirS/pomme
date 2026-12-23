import FrenchGateCore
import SwiftUI

/// Chooses a theme, and shows everything in it below.
struct ThemesView: View {
    @Environment(AppModel.self) private var model
    @State private var isOpen = false
    @State private var mood = CastMember.Mood.calm

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Text("Themes").font(Theme.hero).foregroundStyle(Theme.text).accessibilityAddTraits(.isHeader)
                ForEach(ThemeID.allCases) { id in
                    Button { model.useTheme(id) } label: { ThemeCard(look: .named(id), isChosen: Theme.look.id == id) }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("theme-\(id.rawValue)")
                        .accessibilityAddTraits(Theme.look.id == id ? .isSelected : [])
                }

                Text("The app icon changes when you leave this screen.").font(Theme.caption).foregroundStyle(Theme.muted)
                SectionLabel("Preview").padding(.top, 12)
                VStack(spacing: 12) {
                    LivingScene(openness: isOpen ? 1 : 0).frame(height: 170)
                        .animation(Motion.isStill ? nil : .easeInOut(duration: 1.2), value: isOpen)
                    Button(isOpen ? "Close the gate" : "Open the gate") { isOpen.toggle() }.buttonStyle(GateButtonStyle())
                }
                .panel()
                VStack(spacing: 12) {
                    Picker("Mood", selection: $mood) {
                        Text("Calm").tag(CastMember.Mood.calm)
                        Text("Happy").tag(CastMember.Mood.happy)
                        Text("Sad").tag(CastMember.Mood.sad)
                    }
                    .pickerStyle(.segmented)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 14) {
                        ForEach(FrenchGateCore.Section.allCases) { section in
                            VStack(spacing: 2) {
                                SectionHostView(section: section, mood: mood).frame(height: 88)
                                Text(section == .cognates ? "Cognates" : section.title)
                                    .font(Theme.caption).foregroundStyle(Theme.muted).lineLimit(1).minimumScaleFactor(0.7)
                            }
                        }
                    }
                }
                .panel()
                VStack(alignment: .leading, spacing: 8) {
                    Text("la grenouille").font(Theme.title).foregroundStyle(Theme.text)
                    Text("frog").font(Theme.body).foregroundStyle(Theme.action)
                    Label("Correct", systemImage: "checkmark.circle.fill").font(Theme.heading).foregroundStyle(Theme.good)
                    Label("Not quite", systemImage: "xmark.circle.fill").font(Theme.heading).foregroundStyle(Theme.bad)
                    Text("Small print and explanations").font(Theme.caption).foregroundStyle(Theme.muted)
                    Button("Another button") {}.buttonStyle(GateButtonStyle(kind: .outlined))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(24)
                .overlay { CornerFrame(corner: 56) }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background { ThemeBackground() }
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { model.matchIconToTheme() }
    }
}

/// A theme shown in its own colours and lettering, whichever is in use.
private struct ThemeCard: View {
    let look: Look
    let isChosen: Bool

    var body: some View {
        let plate = PlateCorners(style: look.corners)
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(look.name).font(.custom(look.display, size: 24, relativeTo: .title2)).foregroundStyle(look.text)
                Text(look.summary).font(.system(.footnote, design: look.body)).foregroundStyle(look.muted)
                HStack(spacing: 6) {
                    ForEach(Array([look.action, look.accent, look.good, look.bad].enumerated()), id: \.offset) { _, color in
                        Circle().fill(color).frame(width: 14, height: 14)
                    }
                }
                .accessibilityHidden(true)
            }
            Spacer(minLength: 0)
            Image(systemName: isChosen ? "checkmark.circle.fill" : "circle")
                .font(.title2)
                .foregroundStyle(isChosen ? look.action : look.muted)
                .accessibilityHidden(true)
        }
        .padding(16)
        .background(LinearGradient(colors: [look.background, look.backgroundEnd], startPoint: .top, endPoint: .bottom), in: plate)
        .overlay { plate.strokeBorder(isChosen ? look.action : look.line.opacity(0.6), lineWidth: isChosen ? 2.5 : 1.5) }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
