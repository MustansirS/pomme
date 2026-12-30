import FrenchGateCore
import SwiftData
import SwiftUI

@main
struct FrenchGateApp: App {
    private let container: ModelContainer
    @State private var model: AppModel
    @Environment(\.scenePhase) private var scenePhase

    init() {
        if Motion.isStill { UIView.setAnimationsEnabled(false) }
        do {
            container = try Storage.makeContainer()
            try Storage.addStarterData(to: container.mainContext)
        } catch {
            // Stopping is safer than starting empty, which could overwrite saved words.
            fatalError("Could not open saved words: \(error)")
        }
        _model = State(initialValue: AppModel(context: container.mainContext, gate: Storage.gate))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .modelContainer(container)
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                model.returnedToFront()
                model.replaceRetiredIcon()
            case .background: model.wentToBackground()
            default: break
            }
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model
    /// Kept here so that leaving a session returns to the section it began in.
    @State private var path: [FrenchGateCore.Section] = []

    private var showsNews: Bool {
        !model.news.isEmpty && !model.isInSession && model.summary == nil && path.isEmpty && model.openedWord == nil
    }

    var body: some View {
        @Bindable var model = model
        Group {
            if model.isInSession {
                SessionView()
            } else if let summary = model.summary {
                FinishedView(summary: summary)
            } else {
                NavigationStack(path: $path) {
                    HomeView().navigationDestination(for: FrenchGateCore.Section.self) { SectionView(section: $0) }
                }
            }
        }
        .tint(Theme.action)
        .transaction { if Motion.isStill { $0.animation = nil; $0.disablesAnimations = true } }
        .preferredColorScheme(Theme.look.isDark ? .dark : .light)
        .onOpenURL { model.openWord(from: $0) }
        .sheet(item: $model.openedWord) { WordSheet(word: $0) }
        .background {
            // A view takes only one sheet. This one is never in the way of an exercise, or of a word opened from the widget.
            Color.clear.sheet(isPresented: Binding(get: { showsNews }, set: { if !$0, showsNews { model.readNews() } })) { WhatsNewSheet(releases: model.news) }
        }
        .alert("Something went wrong", isPresented: Binding(
            get: { model.errorMessage != nil }, set: { if !$0 { model.errorMessage = nil } })
        ) {} message: { Text(model.errorMessage ?? "") }
    }
}
