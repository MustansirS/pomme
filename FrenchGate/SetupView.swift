import SwiftUI

/// How to connect French Gate to Shortcuts, which is what sends the user here.
struct SetupView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL

    private let steps: [(title: String, details: String)] = [
        ("Make a new automation", "In Shortcuts, tap Automation at the bottom. Then tap New Automation, or + if you already have some."),
        ("Choose when it runs", "Pick App. Choose \(BlockedApp.allNames). Tick Is Opened and untick Is Closed. Choose Run Immediately, then tap Next."),
        ("Start from blank", "Tap New Blank Automation or Create New Shortcut."),
        ("Add the question", "Search for French Gate and add Are My Apps Unlocked?"),
        ("Add an If", "Search for If and add it below. It fills itself in: If Are My Apps Unlocked? is Yes. Leave it like that."),
        ("Send yourself here", "Search for French Gate again and add Start French Exercise. It lands at the bottom, so hold it and drag it up, between Otherwise and End If."),
        ("Save and try it", "Tap Done, then open \(BlockedApp.instagram.name). You should land back here in an exercise."),
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                HostView(host: ThemePack.current.guardian).frame(width: 110, height: 110)
                Text("Set up blocking").font(Theme.hero).foregroundStyle(Theme.text).accessibilityAddTraits(.isHeader)
                status
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .top, spacing: 14) {
                        Text("\(index + 1)").font(Theme.title).foregroundStyle(Theme.accent).frame(width: 26)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(step.title).font(Theme.heading).foregroundStyle(Theme.text)
                            Text(step.details).font(Theme.body).foregroundStyle(Theme.muted)
                        }
                        Spacer(minLength: 0)
                    }
                    .panel()
                    .accessibilityElement(children: .combine)
                }
                Text("To stop blocking for a while, use the switch in Settings. The automation can stay.")
                    .font(Theme.caption).foregroundStyle(Theme.muted).multilineTextAlignment(.center).padding(.top, 4)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .safeAreaInset(edge: .bottom) {
            Button("Open Shortcuts") { openURL(URL(string: "shortcuts://")!) }
                .buttonStyle(GateButtonStyle())
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(Theme.background.opacity(0.9))
        }
        .background { ThemeBackground() }
        .navigationBarTitleDisplayMode(.inline)
    }

    private var status: some View {
        Group {
            if let last = model.lastGateCheck {
                Label("Connected. Last checked \(last.formatted(.relative(presentation: .named))).", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(Theme.good)
            } else {
                Label("Not connected yet. It takes about five minutes, once.", systemImage: "circle.dashed")
                    .foregroundStyle(Theme.muted)
            }
        }
        .font(Theme.body)
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel()
        .accessibilityIdentifier("setup-status")
    }
}
