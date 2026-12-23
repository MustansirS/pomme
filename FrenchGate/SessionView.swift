import FrenchGateCore
import SwiftUI

struct SessionView: View {
    private struct Answered {
        let exercise: Exercise
        var verdict: Verdict
        let presentForms: [VerbCatalog.PresentForm]
        var wasOverruled = false
    }

    @Environment(AppModel.self) private var model
    @State private var typed = ""
    /// The word just answered, kept on screen while its feedback is read.
    @State private var answered: Answered?
    @FocusState private var fieldFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let exercise = answered?.exercise ?? model.session?.current
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    if let exercise {
                        VStack(spacing: 8) {
                            Text(exercise.instruction)
                                .accessibilityIdentifier("instruction")
                                .font(Theme.body)
                                .foregroundStyle(Theme.muted)
                            Text(exercise.prompt)
                                .font(exercise.prompt.count > 22 ? Theme.title : Theme.hero)
                                .foregroundStyle(Theme.text)
                                .minimumScaleFactor(0.6)
                                .multilineTextAlignment(.center)
                                .accessibilityIdentifier("prompt")
                            if let detail = exercise.detail {
                                Text(detail).font(Theme.body).foregroundStyle(Theme.muted)
                                    .accessibilityIdentifier("detail")
                            }
                            if answered == nil, let text = exercise.questionToSay { SpeakerButton(text: text) }
                        }
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity, minHeight: 130)
                        .padding(.horizontal, 30)
                        .padding(.vertical, 24)
                        .overlay { CornerFrame(corner: 72) }
                        .overlay(alignment: .top) {
                            // The host watches over the edge while you think.
                            if answered == nil {
                                VStack(spacing: 0) {
                                    HostView(host: host(of: exercise))
                                        .frame(width: 66, height: 66)
                                        .frame(height: 40, alignment: .top)
                                        .clipped()
                                    Capsule().fill(Theme.line).frame(width: 104, height: 2)
                                }
                                .offset(y: -36)
                                .transition(.opacity)
                            }
                        }
                        TextField("Your answer", text: $typed,
                                  prompt: Text("Your answer").foregroundStyle(Theme.muted), axis: .vertical)
                            .lineLimit(1...4)
                            .font(.system(.title3, design: Theme.look.body))
                            .foregroundStyle(Theme.text)
                            .tint(Theme.action)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .submitLabel(.done)
                            .focused($fieldFocused)
                            .disabled(answered != nil)
                            // A field that can grow treats Return as a new line, so it is caught here.
                            .onChange(of: typed) { _, text in
                                guard text.contains("\n") else { return }
                                typed = text.replacing("\n", with: "")
                                check(typed)
                            }
                            .accessibilityIdentifier("answer")
                            .panel(edge: fieldEdge)
                    }
                    if let answered {
                        FeedbackView(verdict: answered.verdict, exercise: answered.exercise, wasOverruled: answered.wasOverruled)
                            .overlay(alignment: .leading) {
                                if answered.verdict.isCorrect { StarBurst(host: host(of: answered.exercise)).frame(width: 190, height: 130).offset(x: -65) }
                            }
                        if model.returnedToPractice {
                            Text("You had marked this word as known. It's back in your practice now.")
                                .font(Theme.caption).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                                .accessibilityIdentifier("returned")
                        }
                        if !answered.presentForms.isEmpty { PresentPanel(forms: answered.presentForms) }
                        HostView(host: host(of: answered.exercise), mood: answered.verdict.isCorrect ? .happy : .sad)
                            .frame(width: 130, height: 130)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .padding(24)
                .animation(reduceMotion || Motion.isStill ? nil : .spring(duration: 0.45, bounce: 0.3), value: answered == nil)
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 8) {
                    if answered != nil {
                        Button("Continue", action: next)
                            .buttonStyle(GateButtonStyle())
                        if model.canOverrule, !typed.isEmpty {
                            Button("I was right", action: overrule)
                                .buttonStyle(GateButtonStyle(kind: .outlined))
                        }
                    } else {
                        Button("Check") { check(typed) }
                            .buttonStyle(GateButtonStyle())
                            .disabled(typed.trimmingCharacters(in: .whitespaces).isEmpty)
                        Button("I don't know") { submit("") }
                            .buttonStyle(GateButtonStyle(kind: .outlined))
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
            }
            .background { ThemeBackground() }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    // After the last answer there is nothing left to leave.
                    if model.summary == nil { Button("Leave") { model.leaveSession() } }
                }
                ToolbarItem(placement: .principal) { progress }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
        .onAppear { fieldFocused = true }
        .onDisappear { Speaker.shared.stop() }
    }

    /// In a mixed session, each question brings the host of its own section.
    private func host(of exercise: Exercise) -> CastMember {
        // After the last answer the session is over, and its summary takes its place.
        let section = model.session?.type.section ?? model.summary?.section ?? .mixed
        return (section == .mixed ? Catalog.section(ofExercise: exercise.id) ?? .mixed : section).host
    }

    private var fieldEdge: Color {
        guard let answered else { return fieldFocused ? Theme.action : Theme.line.opacity(0.55) }
        return answered.verdict.isCorrect ? Theme.good : Theme.bad
    }

    @ViewBuilder private var progress: some View {
        let total = model.session?.total ?? model.summary?.total ?? 1
        let done = model.session?.done ?? total
        MascotProgress(done: Double(done), total: Double(total))
            .animation(reduceMotion || Motion.isStill ? nil : .easeInOut(duration: 0.9), value: done)
            .frame(width: 190, height: 44)
            .accessibilityElement()
            .accessibilityLabel("\(done) of \(total) done")
    }

    private func check(_ text: String) {
        guard !text.trimmingCharacters(in: .whitespaces).isEmpty else {
            fieldFocused = true
            return
        }
        submit(text)
    }

    private func submit(_ text: String) {
        // The session is gone once its last answer is in, so its options are read first.
        guard answered == nil, let session = model.session, let exercise = session.current,
              let verdict = model.submit(text) else { return }
        answered = Answered(
            exercise: exercise, verdict: verdict,
            presentForms: VerbCatalog.presentForms(for: exercise, session.type.verbs.presentReference))
        if model.readsAnswersAloud { Speaker.shared.say(exercise.answerToSay(after: verdict), wasAsked: false) }
    }

    private func overrule() {
        model.overruleLastMiss()
        answered?.wasOverruled = true
        answered?.verdict = .correct(spelling: typed, slips: [])
    }

    private func next() {
        Speaker.shared.stop()
        if model.session?.current == nil {
            model.closeSession()
        } else {
            answered = nil
            typed = ""
            fieldFocused = true
        }
    }
}

/// The présent as a point of comparison, with the person just asked for picked out.
private struct PresentPanel: View {
    let forms: [VerbCatalog.PresentForm]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Présent").font(Theme.heading).foregroundStyle(Theme.muted)
            // Singular on the left, plural on the right.
            HStack(alignment: .top, spacing: 16) {
                column(forms.prefix(3))
                if forms.count > 3 { column(forms.dropFirst(3)) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel()
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("present-reference")
    }

    private func column(_ forms: ArraySlice<VerbCatalog.PresentForm>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(forms) { form in
                Text(form.text)
                    .font(form.isAsked ? Theme.body.bold() : Theme.body)
                    .foregroundStyle(form.isAsked ? Theme.action : Theme.text)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct FeedbackView: View {
    let verdict: Verdict
    let exercise: Exercise
    let wasOverruled: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            explanation
            // The user's own wording may not be good French, so an overruled answer is not read back.
            SpeakerButton(text: exercise.answerToSay(after: wasOverruled ? nil : verdict))
        }
        .panel(edge: (verdict.isCorrect ? Theme.good : Theme.bad).opacity(0.7))
    }

    private var explanation: some View {
        VStack(alignment: .leading, spacing: 6) {
            switch verdict {
            case let .correct(spelling, slips):
                Label(wasOverruled ? "Counted as correct" : "Correct", systemImage: "checkmark.circle.fill").font(Theme.heading).foregroundStyle(Theme.good)
                if !slips.isEmpty {
                    Text("Spelled \(Text(spelling).bold())")
                    Text(slips.map(\.explanation).joined(separator: " ")).foregroundStyle(Theme.muted)
                }
            case let .wrong(answer, mistake):
                Label("Not quite", systemImage: "xmark.circle.fill").font(Theme.heading).foregroundStyle(Theme.bad)
                Text(mistake == .different ? exercise.answer : answer).font(Theme.title)
                if let explanation = mistake.explanation { Text(explanation).foregroundStyle(Theme.muted) }
            }
            if let note = exercise.note { Text(note).foregroundStyle(Theme.muted) }
        }
        .font(Theme.body)
        .foregroundStyle(Theme.text)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("feedback")
    }
}

private extension Verdict.Slip {
    var explanation: String {
        switch self {
        case .accent: "Watch the accents."
        case .typo: "One letter was off."
        case .article: "Check the article."
        }
    }
}

private extension Verdict.Mistake {
    var explanation: String? {
        switch self {
        case .accent: "The accents matter here."
        case .article: "Right word, but check the article."
        case .different: nil
        }
    }
}
