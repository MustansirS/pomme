import FrenchGateCore
import SwiftUI

/// Twenty things to say, to find out how well the iPhone understands its user. Nothing here counts as practice.
struct SpeakingTestView: View {
    private struct Attempt: Identifiable {
        let id = UUID()
        let index: Int
        let heard: Heard
        let isFirst: Bool
        var line: Spoken.Line { Spoken.lines[index] }
    }
    private enum Phase { case ready, preparing, listening }

    @Environment(AppModel.self) private var model
    @State private var ears: any Ears = makeEars()
    @State private var index = 0
    @State private var attempts: [Attempt] = []
    @State private var phase = Phase.ready
    @State private var work: Task<Void, Never>?

    private var isFinished: Bool { index == Spoken.lines.count }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Text("Speaking test").font(Theme.hero).foregroundStyle(Theme.text).accessibilityAddTraits(.isHeader)
                if isFinished { results } else { question }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .safeAreaInset(edge: .bottom) { buttons.padding(.horizontal, 20).padding(.vertical, 12).background(Theme.backgroundEnd) }
        .background { ThemeBackground() }
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear {
            ears.stop()
            work?.cancel()
        }
    }

    private func caption(_ text: String) -> some View {
        Text(text).font(Theme.caption).foregroundStyle(Theme.muted).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder private var question: some View {
        let line = Spoken.lines[index]
        if index == 0 { caption("Say 20 things, to see how well your iPhone understands you. It all stays on your iPhone, and none of it counts as practice.") }
        caption("\(index + 1) of \(Spoken.lines.count)").accessibilityIdentifier("speaking-progress")
        VStack(spacing: 8) {
            caption("Say this")
            Text(line.say).font(Theme.title).foregroundStyle(Theme.text).multilineTextAlignment(.center).accessibilityIdentifier("say")
            SpeakerButton(text: line.say)
            if line.isTrick { caption("This one is a trick. The app expects “\(line.expected)” and should notice the difference.").accessibilityIdentifier("trick") }
        }
        .frame(maxWidth: .infinity)
        .panel()
        if let latest, phase == .ready { ears(latest).frame(maxWidth: .infinity, alignment: .leading).panel() }
    }

    private var latest: Attempt? { attempts.last { $0.index == index } }

    @ViewBuilder private var buttons: some View {
        VStack(spacing: 8) {
            if isFinished {
                Button("Copy the results") { UIPasteboard.general.string = report }.buttonStyle(GateButtonStyle())
                Button("Start again") { attempts = []; index = 0 }.buttonStyle(GateButtonStyle(kind: .outlined))
            } else {
                if latest != nil, phase == .ready {
                    Button("Next") { Speaker.shared.stop(); index += 1 }.buttonStyle(GateButtonStyle())
                }
                switch phase {
                case .ready: Button(latest == nil ? "Speak" : "Try again", action: listen).buttonStyle(GateButtonStyle(kind: latest == nil ? .filled : .outlined))
                case .preparing: Button("Getting ready…") {}.buttonStyle(GateButtonStyle()).disabled(true)
                case .listening: Button("Listening… tap when done") { ears.stop() }.buttonStyle(GateButtonStyle())
                }
            }
        }
    }

    private func listen() {
        Speaker.shared.stop()
        phase = .preparing
        let index = index
        work = Task {
            do {
                let heard = try await ears.listen(hint: Spoken.lines[index].expected) { phase = .listening }
                if !Task.isCancelled { attempts.append(Attempt(index: index, heard: heard, isFirst: !attempts.contains { $0.index == index })) }
            } catch {
                if !Task.isCancelled { model.errorMessage = error.localizedDescription }
            }
            phase = .ready
        }
    }

    private func ears(_ attempt: Attempt) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            ear("Listening freely", attempt.heard.freely, attempt.line)
            ear("Knowing the answer", attempt.heard.withHint, attempt.line)
        }
    }

    private func ear(_ title: String, _ heard: String, _ line: Spoken.Line) -> some View {
        let isRight = line.isUnderstood(heard)
        return VStack(alignment: .leading, spacing: 2) {
            Label(title, systemImage: isRight ? "checkmark.circle.fill" : "xmark.circle.fill").font(Theme.heading).foregroundStyle(isRight ? Theme.good : Theme.bad)
            Text(heard.isEmpty ? "Heard nothing" : "Heard “\(heard)”").font(Theme.body).foregroundStyle(Theme.text)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(isRight ? "Right" : "Wrong")
    }

    @ViewBuilder private var results: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Listening freely: \(score(\.freely))").font(Theme.heading).foregroundStyle(Theme.text)
            Text("Knowing the answer: \(score(\.withHint))").font(Theme.heading).foregroundStyle(Theme.text)
            Text("Counting your first try at each. In a trick, noticing the difference is what counts.").font(Theme.caption).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel()
        ForEach(attempts.filter(\.isFirst)) { attempt in
            VStack(alignment: .leading, spacing: 8) {
                Text(attempt.line.say + (attempt.line.isTrick ? " (trick)" : "")).font(Theme.heading).foregroundStyle(Theme.text)
                ears(attempt)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .panel()
        }
    }

    private func score(_ heard: KeyPath<Heard, String>) -> String {
        "\(attempts.count { $0.isFirst && $0.line.isUnderstood($0.heard[keyPath: heard]) }) of \(Spoken.lines.count)"
    }

    /// Everything that was tried, to paste into a message.
    private var report: String {
        let lines = attempts.map { attempt in
            func ear(_ heard: String) -> String { (attempt.line.isUnderstood(heard) ? "✓" : "✗") + " “\(heard)”" }
            return attempt.line.say + (attempt.line.isTrick ? " (trick, expected: \(attempt.line.expected))" : "") + (attempt.isFirst ? "" : " (again)")
                + ": freely \(ear(attempt.heard.freely)), with hint \(ear(attempt.heard.withHint))"
        }
        return (["French Gate speaking test, iPhone", "Freely: \(score(\.freely)). Knowing the answer: \(score(\.withHint))."] + lines).joined(separator: "\n")
    }
}
