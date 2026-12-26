import FrenchGateCore
import SwiftUI

/// Every option of one saved session.
struct SessionEditor: View {
    typealias FormSection = SwiftUI.Section

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State var type: SessionType
    @State private var confirmingDelete = false

    private var isNew: Bool { !model.sessionTypes.contains { $0.id == type.id } }

    var body: some View {
        let available = model.exerciseCount(type)
        NavigationStack {
            Form {
                FormSection {
                    TextField("Name", text: $type.name, prompt: Text("Name").foregroundStyle(Theme.muted))
                    Stepper("Questions: \(type.wordCount)", value: $type.wordCount, in: SessionType.wordCountRange)
                    Picker("Lean towards", selection: $type.focus) {
                        ForEach(SessionType.Focus.allCases) { Text($0.name).tag($0) }
                    }
                } footer: {
                    Text(available == 0
                         ? "Nothing matches these choices at level \(model.level.name)."
                         : "\(available) questions to draw from at level \(model.level.name).")
                        .foregroundStyle(available == 0 ? Theme.bad : Theme.muted)
                        .accessibilityIdentifier("available")
                }
                .listRowBackground(Theme.panel)

                Group {
                    if type.section == .mixed { mixedSections }
                    if type.section == .verbs || (type.section == .mixed && type.mixedSections.contains(.verbs)) {
                        VerbControls(verbs: $type.verbs, level: model.level)
                    } else if type.section != .mixed {
                        topics
                    }
                    answers
                    unlocking
                    if !isNew {
                        FormSection {
                            Button("Delete exercise", role: .destructive) { confirmingDelete = true }
                                .foregroundStyle(Theme.bad)
                        }
                    }
                }
                .listRowBackground(Theme.panel)
            }
            .themedForm()
            .navigationTitle(isNew ? "New exercise" : "Edit exercise")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        type.name = type.name.trimmingCharacters(in: .whitespaces)
                        model.saveType(type)
                        dismiss()
                    }
                    .disabled(available == 0 || type.name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .confirmationDialog("Delete \(type.name)?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                Button("Delete exercise", role: .destructive) {
                    model.deleteType(type.id)
                    dismiss()
                }
            } message: {
                Text("What you have learned is kept.")
            }
        }
        .tint(Theme.action)
        .preferredColorScheme(Theme.look.isDark ? .dark : .light)
    }

    private var mixedSections: some View {
        FormSection("Sections to combine") {
            ForEach(FrenchGateCore.Section.withContent) { Toggle($0.title, isOn: $type.mixedSections.includes($0)) }
        }
    }

    private var topics: some View {
        let names = Catalog.topics(in: type.section, level: model.level)
        return FormSection("Topics") {
            Toggle("All topics", isOn: Binding(
                get: { type.topics == nil }, set: { type.topics = $0 ? nil : Set(names) }))
            if type.topics != nil {
                ForEach(names, id: \.self) { name in
                    Toggle(name, isOn: Binding(
                        get: { type.topics?.contains(name) ?? true },
                        set: { if $0 { type.topics?.insert(name) } else { type.topics?.remove(name) } }))
                }
            }
        }
    }

    private var answers: some View {
        FormSection {
            Picker("Checking", selection: $type.checking.strictness) {
                ForEach(CheckingRules.Strictness.allCases) { Text($0.name).tag($0) }
            }
            .accessibilityIdentifier("strictness")
            Picker("Translate", selection: $type.direction) {
                Text("Into French").tag(SessionType.Direction.englishToFrench)
                Text("Into English").tag(SessionType.Direction.frenchToEnglish)
                Text("Both ways").tag(SessionType.Direction.mixed)
            }
            Toggle("Articles must be right", isOn: $type.checking.requireArticle)
            Toggle("Repeat misses until right", isOn: $type.repeatMissedWords)
        } header: {
            Text("Answers")
        } footer: {
            Text("\(type.checking.strictness.explanation) Verb and grammar forms must always be exact.").foregroundStyle(Theme.muted)
        }
    }

    private var unlocking: some View {
        FormSection("Unlocking") {
            Toggle("Unlocks \(BlockedApp.allNames)", isOn: $type.unlocksApps)
            if type.unlocksApps {
                Stepper("For \(type.unlockMinutes) minutes", value: $type.unlockMinutes, in: SessionType.unlockMinutesRange, step: 5)
            }
        }
    }
}

private struct VerbControls: View {
    @Binding var verbs: VerbOptions
    let level: Level

    var body: some View {
        SwiftUI.Section("What to practise") {
            ForEach(VerbOptions.Practice.allCases) { Toggle($0.name, isOn: $verbs.practice.includes($0)) }
        }
        SwiftUI.Section {
            ForEach([Verb.Kind.er, .ir, .irregular, .re, .reflexive]) { kind in
                Toggle(isOn: $verbs.kinds.includes(kind)) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(kind.groupName)
                        Text(kind.examples).font(Theme.caption).foregroundStyle(Theme.muted)
                    }
                }
                .accessibilityIdentifier("kind-\(kind.rawValue)")
            }
        } header: {
            Text("Verb groups")
        } footer: {
            let count = VerbCatalog.verbCount(verbs, level: level)
            Text("\(count) \(count == 1 ? "verb" : "verbs") at level \(level.name). Reflexive verbs come from the groups you choose, or from all of them if you choose nothing else.")
                .foregroundStyle(Theme.muted)
        }
        if verbs.practice.contains(.conjugations) {
            SwiftUI.Section {
                Toggle("Match my level (\(level.name))", isOn: Binding(
                    get: { verbs.tenses == nil },
                    set: { verbs.tenses = $0 ? nil : Set(verbs.activeTenses(at: level)) }))
                if verbs.tenses != nil {
                    ForEach(Tense.allCases) { tense in
                        Toggle(isOn: Binding(
                            get: { verbs.tenses?.contains(tense) ?? false },
                            set: { if $0 { verbs.tenses?.insert(tense) } else { verbs.tenses?.remove(tense) } })
                        ) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(tense.name)
                                Text("\(tense.level.name) · \(tense.example)").font(Theme.caption).foregroundStyle(Theme.muted)
                            }
                        }
                        .accessibilityIdentifier("tense-\(tense.rawValue)")
                    }
                }
            } header: {
                Text("Tenses")
            } footer: {
                if verbs.tenses == nil {
                    Text(verbs.activeTenses(at: level).map(\.name).joined(separator: ", ")).foregroundStyle(Theme.muted)
                }
            }
        }
        if verbs.practice.contains(.conjugations) {
            SwiftUI.Section {
                Picker("Show conjugations", selection: $verbs.presentReference) {
                    ForEach(VerbOptions.PresentReference.allCases) { Text($0.name).tag($0) }
                }
                .accessibilityIdentifier("present-reference-choice")
            } header: {
                Text("After each answer")
            } footer: {
                switch verbs.presentReference {
                case .allPersons: Text("The whole tense next to the présent, then every other tense.").foregroundStyle(Theme.muted)
                case .samePerson: Text("Every tense, for the person you were asked about.").foregroundStyle(Theme.muted)
                case .off: EmptyView()
                }
            }
        }
    }
}

private extension CheckingRules.Strictness {
    var explanation: String {
        switch self {
        case .relaxed: "Small typos and missing accents are forgiven, and so is casual French such as “J'aime pas”."
        case .normal: "Missing accents are forgiven, and so is a small typo in a sentence. Both are pointed out."
        case .strict: "Spelling and accents must be right. Any correct wording still counts."
        }
    }
}

extension Binding {
    /// A switch for whether a set contains a value.
    func includes<Element: Hashable & Sendable>(_ element: Element) -> Binding<Bool> where Value == Set<Element> {
        Binding<Bool>(
            get: { wrappedValue.contains(element) },
            set: { if $0 { wrappedValue.insert(element) } else { wrappedValue.remove(element) } })
    }
}
