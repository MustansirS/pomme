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
                        Picker("Session to unlock", selection: Binding(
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
            SwiftUI.Section {
                Toggle("Read answers aloud", isOn: $model.readsAnswersAloud)
            } header: {
                Text("Pronunciation")
            } footer: {
                Text("Says the French after each answer, unless your iPhone is on silent. The speaker button always works. For a better voice, download a French one in the iPhone's Settings, under Accessibility.")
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
        }
        .themedForm()
        .navigationTitle("Settings")
    }
}
