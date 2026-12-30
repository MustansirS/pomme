import FrenchGateCore
import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        Form {
            SwiftUI.Section {
                Toggle("Block \(BlockedApp.allNames)", isOn: $model.blockingOn)
            } footer: {
                Text("Turn this off to use French Gate just for learning.")
                    .foregroundStyle(Theme.muted)
            }
            .listRowBackground(Theme.panel)
            if model.blockingOn {
                SwiftUI.Section {
                    if let current = model.unlockTypeID {
                        Picker("Exercise to unlock", selection: Binding(
                            get: { current }, set: { model.useForUnlocking($0) })
                        ) {
                            ForEach(model.unlockTypes) { Text("\($0.section.title): \($0.name)").tag($0.id) }
                        }
                        .pickerStyle(.navigationLink)
                    }
                    Toggle("Tell me when time is up", isOn: Binding(
                        get: { model.timeUpNoticeOn }, set: { on in Task { await model.setTimeUpNotice(on) } }))
                    NavigationLink("Set up blocking") { SetupView() }
                }
                .listRowBackground(Theme.panel)
            }
            SwiftUI.Section {
                NavigationLink { ThemesView() } label: { LabeledContent("Theme", value: Theme.look.name) }
                    .accessibilityIdentifier("themes")
            }
            .listRowBackground(Theme.panel)
            if !model.ownAnswers.isEmpty {
                SwiftUI.Section {
                    NavigationLink { OwnAnswersView() } label: { LabeledContent("Answers you added", value: "\(model.ownAnswers.count)") }
                        .accessibilityIdentifier("own-answers")
                }
                .listRowBackground(Theme.panel)
            }
            SwiftUI.Section {
                Toggle("Show à and de after verbs", isOn: $model.showsVerbLinks)
            } header: {
                Text("Verbs")
            } footer: {
                Text("Adds what a verb takes in brackets, as in “penser (– / à / de)”. A dash means that nothing can go there too. After you answer, you also see what each one means. Verbs whose meaning changes are always explained.")
                    .foregroundStyle(Theme.muted)
            }
            .listRowBackground(Theme.panel)
            SwiftUI.Section {
                Toggle("Read French aloud", isOn: $model.readsAloud)
            } header: {
                Text("Pronunciation")
            } footer: {
                Text("Says French questions as they appear, French answers once you have answered, and each word you sort. Nothing is read while your iPhone is on silent. The speaker button always works. For a better voice, download a French one in the iPhone's Settings, under Accessibility.")
                    .foregroundStyle(Theme.muted)
            }
            .listRowBackground(Theme.panel)
            SwiftUI.Section {
                Toggle("Answer by speaking", isOn: $model.answersBySpeaking)
                NavigationLink("Speaking test") { SpeakingTestView() }.accessibilityIdentifier("speaking-test")
            } header: {
                Text("Speaking")
            } footer: {
                Text("Adds a microphone button wherever the answer is in French. What it hears goes into the answer box, so you can correct it before you check. The test shows how well your iPhone understands you. It does so by itself, without sending anything anywhere.")
                    .foregroundStyle(Theme.muted)
            }
            .listRowBackground(Theme.panel)
            SwiftUI.Section {
                Link("Tatoeba", destination: TatoebaContent.website)
                Link("Licence: CC BY 2.0 FR", destination: TatoebaContent.licence)
            } header: {
                Text("Sentences")
            } footer: {
                Text(TatoebaContent.credit).foregroundStyle(Theme.muted)
            }
            .listRowBackground(Theme.panel)
            SwiftUI.Section {
                NavigationLink { WhatsNewView() } label: { LabeledContent("What's new", value: "Version \(WhatsNew.version)") }
                    .accessibilityIdentifier("whats-new-link")
            }
            .listRowBackground(Theme.panel)
        }
        .themedForm()
        .navigationTitle("Settings")
    }
}

/// Every answer added with "I was right", so a mistake can be taken back.
struct OwnAnswersView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                Text("Answers you added").font(Theme.hero).foregroundStyle(Theme.text).accessibilityAddTraits(.isHeader)
                Text(model.ownAnswers.isEmpty
                    ? "Answers you add with “I was right” are listed here."
                    : "You said these were right, so they are accepted from now on. Remove any you are no longer sure about.")
                    .font(Theme.caption).foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                    .padding(.bottom, 8)
                ForEach(model.ownAnswers) { answer in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(answer.text).font(Theme.heading).foregroundStyle(Theme.text)
                            Text(answer.question).font(Theme.caption).foregroundStyle(Theme.muted)
                        }
                        .accessibilityElement(children: .combine)
                        Spacer(minLength: 8)
                        Button("Remove") { withAnimation(Motion.isStill ? nil : .default) { model.removeOwnAnswer(answer) } }
                            .font(Theme.body)
                            .foregroundStyle(Theme.action)
                            .frame(minWidth: 44, minHeight: 44)
                            .accessibilityLabel("Remove \(answer.text)")
                    }
                    .panel()
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background { ThemeBackground() }
        .navigationBarTitleDisplayMode(.inline)
    }
}
