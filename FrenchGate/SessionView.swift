import FrenchGateCore
import SwiftUI

struct SessionView: View {
    private struct Answered {
        let exercise: Exercise
        /// Kept here because the session is gone after its last answer.
        let host: CastMember
        let typed: String
        var verdict: Verdict
        /// The user added this wording themselves, now or earlier.
        var isOwnAnswer: Bool
        let tables: [VerbCatalog.TenseTable]
        let showsWholeTense: Bool

        /// The right answer nearest to what was typed.
        var matched: String {
            switch verdict {
            case let .correct(spelling, _): spelling
            case let .wrong(answer, _): answer
            }
        }

        /// Word by word, when the answer is a sentence and enough of it is right for that to help.
        var comparison: (typed: [AnswerDiff.Piece], answer: [AnswerDiff.Piece])? {
            guard exercise.isSentence, !typed.isEmpty, !isOwnAnswer else { return nil }
            if case .correct(_, []) = verdict { return nil }
            let result = AnswerDiff.compare(typed: typed, with: matched, language: exercise.answerLanguage)
            return result.answer.count { !$0.isDifferent } * 3 >= result.answer.count ? result : nil
        }
    }

    @Environment(AppModel.self) private var model
    @State private var typed = ""
    /// The word just answered, kept on screen while its feedback is read.
    @State private var answered: Answered?
    @State private var ears = makeEars()
    @State private var isListening = false
    /// The microphone takes a moment to start.
    @State private var isMicrophoneOn = false
    @State private var heardNothing = false
    @State private var listening: Task<Void, Never>?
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
                            Text(prompt(of: exercise))
                                .font(exercise.prompt.count > 22 ? Theme.title : Theme.hero)
                                .foregroundStyle(Theme.text)
                                .minimumScaleFactor(0.6)
                                .multilineTextAlignment(.center)
                                .accessibilityIdentifier("prompt")
                            if let detail = exercise.detail {
                                Text(detail).font(Theme.body).foregroundStyle(Theme.muted)
                                    .accessibilityIdentifier("detail")
                            }
                            if let verb = shownVerb(of: exercise) {
                                Tag(text: "group \(verb.group)" + (verb.baseKind == .irregular ? ", irregular" : ""), color: color(of: verb))
                                    .accessibilityIdentifier("verb-group")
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
                            if answered == nil, !hidesHost(of: exercise) {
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
                        if exercise.choices.isEmpty { answerField(for: exercise) } else { choices(for: exercise) }
                        if answered == nil, isListening || heardNothing {
                            Text(!isListening ? "I heard nothing. Try again, or type it." : isMicrophoneOn ? "Listening… Tap the button when you are done." : "Getting ready…")
                                .font(Theme.caption).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                                .accessibilityIdentifier("listening")
                        }
                    }
                    if let answered {
                        FeedbackView(verdict: answered.verdict, exercise: answered.exercise, comparison: answered.comparison, isOwnAnswer: answered.isOwnAnswer,
                                     slang: answered.exercise.slang(in: answered.matched))
                            .overlay(alignment: .leading) {
                                if answered.verdict.isCorrect { StarBurst(host: answered.host).frame(width: 190, height: 130).offset(x: -65) }
                            }
                        if let change = model.changedWord { ChangedWord(change: change) }
                        let isChoice = !answered.exercise.choices.isEmpty
                        let verb = VerbLinks.of(answered.exercise, answer: answered.matched).flatMap { $0.needsExplaining || isChoice || model.showsVerbLinks ? $0 : nil }
                        if isChoice, let verb { VerbLinksPanel(verb: verb) }
                        if let rule = ArticleRule.of(answered.exercise) { ArticleRulePanel(rule: rule) }
                        let others = alternatives(answered)
                        if !others.isEmpty { AlternativesPanel(alternatives: others, isSentence: answered.exercise.isSentence) }
                        ExamplesPanel(examples: Catalog.examples(for: answered.exercise.id))
                        if answered.showsWholeTense { TensePanel(tables: answered.tables.filter { $0.isAsked || $0.tense == .present }) }
                        // Forms and examples are nearer to what was asked, so this comes after them.
                        if !isChoice, let verb { VerbLinksPanel(verb: verb) }
                        HostView(host: answered.host, mood: answered.verdict.isCorrect ? .happy : .sad)
                            .frame(width: 130, height: 130)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                        if !answered.tables.isEmpty { EveryTensePanel(person: answered.exercise.id.components(separatedBy: "/").last ?? "", tables: answered.tables) }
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
                        if model.canOverrule, !typed.isEmpty, answered?.exercise.choices.isEmpty == true {
                            Button("I was right", action: overrule)
                                .buttonStyle(GateButtonStyle(kind: .outlined))
                        }
                    } else {
                        if exercise?.choices.isEmpty != false {
                            Button("Check") { check(typed) }
                                .buttonStyle(GateButtonStyle())
                                .disabled(isListening || typed.trimmingCharacters(in: .whitespaces).isEmpty)
                        }
                        Button("I don't know") { submit("") }
                            .buttonStyle(GateButtonStyle(kind: .outlined))
                            .disabled(isListening)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                // Whatever scrolls behind the buttons fades out.
                .background {
                    LinearGradient(stops: [.init(color: Theme.backgroundEnd.opacity(0), location: 0), .init(color: Theme.backgroundEnd.opacity(0.96), location: 0.25)],
                                   startPoint: .top, endPoint: .bottom)
                        .opacity(answered == nil ? 0 : 1)
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                }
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
        // The screen finishes opening before it speaks.
        .task {
            try? await Task.sleep(for: .seconds(0.4))
            if !Task.isCancelled, answered == nil { readQuestion() }
        }
        .onDisappear {
            Speaker.shared.stop()
            ears.stop()
            listening?.cancel()
        }
    }

    private func answerField(for exercise: Exercise) -> some View {
        HStack(alignment: .top, spacing: 8) {
            TextField("Your answer", text: $typed,
                      prompt: Text("Your answer").foregroundStyle(Theme.muted), axis: .vertical)
                .lineLimit(1...4)
                .font(.system(.title3, design: Theme.look.body))
                // Once checked, the same text is drawn on top with the wrong words marked.
                .foregroundStyle(answered?.comparison == nil ? Theme.text : .clear)
                .tint(Theme.action)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .focused($fieldFocused)
                // It is new after a question with choices.
                .onAppear { if answered == nil { fieldFocused = true } }
                .disabled(answered != nil || isListening)
                // A field that can grow treats Return as a new line, so it is caught here.
                .onChange(of: typed) { _, text in
                    model.keepTime()
                    guard text.contains("\n") else { return }
                    typed = text.replacing("\n", with: "")
                    check(typed)
                }
                .accessibilityIdentifier("answer")
                .overlay(alignment: .topLeading) {
                    if let pieces = answered?.comparison?.typed {
                        Text(pieces.marked(in: Theme.bad, strikesOut: true))
                            .font(.system(.title3, design: Theme.look.body))
                            .foregroundStyle(Theme.text)
                            .accessibilityHidden(true)
                    }
                }
                .frame(maxWidth: .infinity)
            if answered == nil, model.answersBySpeaking, exercise.answerLanguage == .french { microphone(for: exercise) }
        }
        .panel(edge: fieldEdge)
    }

    /// A few buttons instead of a text field. A tap is the answer.
    private func choices(for exercise: Exercise) -> some View {
        HStack(spacing: exercise.choices.count > 3 ? 7 : 10) {
            ForEach(exercise.choices, id: \.self) { choice in
                let isRight = answered != nil && exercise.accepted.contains(choice), isMissed = answered?.typed == choice && !isRight
                Button { submit(choice) } label: {
                    Text(choice == "rien" ? "nothing" : choice)
                        .font(choice == "rien" ? Theme.heading : Theme.title)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .padding(.horizontal, 6)
                        .frame(maxWidth: .infinity, minHeight: 64)
                        .foregroundStyle(isRight || isMissed ? Theme.onAction : Theme.text)
                        .background(isRight ? Theme.good : isMissed ? Theme.bad : Theme.panel, in: PlateCorners())
                        .overlay { PlateCorners().strokeBorder(isRight || isMissed ? .clear : Theme.line, lineWidth: 1.5) }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .opacity(answered == nil || isRight || isMissed ? 1 : 0.4)
                // Disabling them would wash out the colours.
                .allowsHitTesting(answered == nil)
                .accessibilityIdentifier("choice-\(choice)")
            }
        }
    }

    private func microphone(for exercise: Exercise) -> some View {
        Button { isListening ? ears.stop() : listen(for: exercise) } label: {
            Image(systemName: isListening ? "stop.circle.fill" : "mic.fill")
                .font(.system(size: isListening ? 26 : 20, weight: .semibold))
                .foregroundStyle(Theme.action)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.vertical, -8)
        .accessibilityLabel(isListening ? "Stop listening" : "Answer by speaking")
        .accessibilityIdentifier("microphone")
    }

    /// Only fills in the answer box. Checking it stays up to the user, so being misheard never counts.
    private func listen(for exercise: Exercise) {
        Speaker.shared.stop()
        fieldFocused = false
        heardNothing = false
        isMicrophoneOn = false
        isListening = true
        listening = Task {
            do {
                let heard = try await ears.listen(hint: nil) { isMicrophoneOn = true }
                let text = Spoken.written(heard.freely, accepted: exercise.accepted)
                if !Task.isCancelled {
                    if text.isEmpty { heardNothing = true } else { typed = text }
                }
            } catch {
                if !Task.isCancelled { model.errorMessage = error.localizedDescription }
            }
            isListening = false
        }
    }

    /// In a mixed session, each question brings the host of its own section.
    private func host(of exercise: Exercise) -> CastMember {
        if let kind = model.session?.type.cognateKind(of: exercise) { return ThemePack.current.host(of: kind) }
        let section = model.session?.type.section ?? .mixed
        return (section == .mixed ? Catalog.section(ofExercise: exercise.id) ?? .mixed : section).host
    }

    /// The good and the evil host would give the answer away, so they wait until it is in.
    private func hidesHost(of exercise: Exercise) -> Bool {
        guard let type = model.session?.type else { return false }
        return type.cognateKind(of: exercise) != nil && !type.tellsCognateKind
    }

    /// The verb whose group to point out. An infinitive that is still to be found stays secret.
    private func shownVerb(of exercise: Exercise) -> Verb? {
        guard exercise.choices.isEmpty, let verb = VerbCatalog.verb(ofExercise: exercise.id) else { return nil }
        return answered != nil || exercise.prompt.contains(verb.infinitive) ? verb : nil
    }

    private func color(of verb: Verb) -> Color { [Theme.good, Theme.action, Theme.accent][verb.group - 1] }

    /// The question, with a verb's ending in the colour of its group.
    private func prompt(of exercise: Exercise) -> AttributedString {
        var text = AttributedString(exercise.prompt)
        if let verb = shownVerb(of: exercise), exercise.prompt.hasSuffix(verb.infinitive), let ending = text.range(of: verb.ending, options: .backwards) {
            text[ending].foregroundColor = color(of: verb)
        }
        if model.showsVerbLinks, !exercise.isSentence, exercise.choices.isEmpty, let links = VerbLinks.of(exercise, answer: ""),
           exercise.prompt.hasSuffix(links.infinitive), let brackets = links.inBrackets {
            text.append(brackets: brackets, font: Theme.body)
        }
        return text
    }

    private var fieldEdge: Color {
        guard let answered else { return fieldFocused ? Theme.action : Theme.edge }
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

    private func alternatives(_ answered: Answered) -> [Alternative] {
        // A missed word already shows all its meanings.
        guard answered.exercise.isSentence || answered.verdict.isCorrect else { return [] }
        return answered.exercise.alternatives(to: answered.matched)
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
              case let host = host(of: exercise),
              let verdict = model.submit(text) else { return }
        let reference = session.type.verbs.presentReference
        var isOwnAnswer = false
        if case let .correct(spelling, _) = verdict { isOwnAnswer = model.ownAnswers(to: exercise).contains(spelling) }
        let answered = Answered(
            exercise: exercise, host: host, typed: text, verdict: verdict, isOwnAnswer: isOwnAnswer,
            tables: reference == .off ? [] : VerbCatalog.tables(for: exercise),
            showsWholeTense: reference == .allPersons && !VerbCatalog.tables(for: exercise).isEmpty)
        self.answered = answered
        // A French question has been read already.
        if model.readsAloud, exercise.questionToSay == nil { Speaker.shared.say(exercise.answerToSay(after: isOwnAnswer ? nil : verdict), wasAsked: false) }
    }

    private func overrule() {
        model.overruleLastMiss()
        answered?.isOwnAnswer = true
        answered?.verdict = .correct(spelling: typed, slips: [])
    }

    private func next() {
        Speaker.shared.stop()
        if model.session?.current == nil {
            model.closeSession()
        } else {
            answered = nil
            typed = ""
            heardNothing = false
            fieldFocused = true
            model.continueSession()
            readQuestion()
        }
    }

    private func readQuestion() {
        if model.readsAloud, let text = model.session?.current?.questionToSay { Speaker.shared.say(text, wasAsked: false) }
    }
}

private extension [AnswerDiff.Piece] {
    /// The sentence with its differing words picked out. Words that are only in another place get a softer colour.
    func marked(in color: Color, strikesOut: Bool = false) -> AttributedString {
        reduce(into: AttributedString()) { result, piece in
            let word = piece.text.trimmingCharacters(in: .whitespaces)
            var part = AttributedString(word)
            if piece.mark == .moved { part.foregroundColor = Theme.accent }
            if piece.isDifferent {
                part.foregroundColor = color
                if strikesOut { part.strikethroughStyle = .single } else { part.underlineStyle = .single }
            }
            result += part + AttributedString(String(piece.text.dropFirst(word.count)))
        }
    }
}

/// Tells that a word is now among the known ones, or no longer, and lets the user undo that.
private struct ChangedWord: View {
    @Environment(AppModel.self) private var model
    let change: AppModel.WordChange

    var body: some View {
        let isKnown = model.marks[change.id]?.isKnown == true
        VStack(spacing: 4) {
            Text(text(isKnown))
                .font(Theme.caption).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                .accessibilityIdentifier("changed-word")
            if isKnown == change.becameKnown {
                if isKnown {
                    WordButton(title: "Keep practising") { model.removeMark(change.id) }.accessibilityIdentifier("keep-practising")
                } else {
                    KeepKnownButton(id: change.id)
                }
            }
        }
    }

    private func text(_ isKnown: Bool) -> String {
        if change.becameKnown { return isKnown ? "Added to the words you know." : "It stays in your practice." }
        return isKnown ? "It stays marked as known." : "This was one of the words you know. It's back in your practice now."
    }
}

struct KeepKnownButton: View {
    @Environment(AppModel.self) private var model
    let id: String

    var body: some View {
        WordButton(title: "Keep as known") { model.mark(id, isKnown: true) }
            .accessibilityIdentifier("keep-known")
    }
}

private struct WordButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(title, action: action)
            .font(Theme.body)
            .foregroundStyle(Theme.action)
            .frame(minHeight: 44)
    }
}

/// Other right answers, to learn from.
private struct AlternativesPanel: View {
    let alternatives: [Alternative]
    let isSentence: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(isSentence ? "Other ways to say it" : "Also right").font(Theme.heading).foregroundStyle(Theme.muted)
            ForEach(alternatives) { other in
                VStack(alignment: .leading, spacing: 1) {
                    let slang = Slang.ranges(in: other.text)
                    Text(isSentence ? marked(other.text, slang) : AttributedString(other.text)).foregroundStyle(Theme.text)
                    if isSentence, !slang.isEmpty {
                        Tag(text: "slang", color: Theme.accent).padding(.top, 2)
                    } else if let label = other.label {
                        Text(label).font(Theme.caption).foregroundStyle(Theme.muted)
                    }
                }
            }
        }
        .font(Theme.body)
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel()
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("alternatives")
    }

    private func marked(_ text: String, _ slang: [Range<String.Index>]) -> AttributedString {
        var result = AttributedString(text)
        for range in slang {
            guard let range = Range(range, in: result) else { continue }
            result[range].foregroundColor = Theme.accent
            result[range].underlineStyle = .single
        }
        return result
    }
}

/// The word just asked, in sentences.
private struct ExamplesPanel: View {
    let examples: [Example]

    var body: some View {
        if !examples.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("Examples").font(Theme.heading).foregroundStyle(Theme.muted)
                ForEach(examples, id: \.self) { example in
                    HStack(spacing: 8) {
                        ExampleText(example: example)
                        SpeakerButton(text: example.french)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .panel()
        }
    }
}

private struct Tag: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(Theme.caption)
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 1)
            .overlay { Capsule().stroke(color, lineWidth: 1) }
    }
}

/// The whole tense that was asked for, and the présent to compare it with.
private struct TensePanel: View {
    let tables: [VerbCatalog.TenseTable]

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            ForEach(tables.sorted { $0.isAsked && !$1.isAsked }) { table in
                VStack(alignment: .leading, spacing: 10) {
                    Text(table.tense.name).font(Theme.heading).foregroundStyle(Theme.muted)
                    TenseForms(table: table)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel()
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("present-reference")
    }
}

private struct TenseForms: View {
    let table: VerbCatalog.TenseTable

    var body: some View {
        // Singular on the left, plural on the right.
        HStack(alignment: .top, spacing: 16) {
            column(table.forms.prefix(3))
            if table.forms.count > 3 { column(table.forms.dropFirst(3)) }
        }
    }

    private func column(_ forms: ArraySlice<VerbCatalog.TenseTable.Form>) -> some View {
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

/// The same verb in every tense, for the person just asked about. A tap on a tense shows all its persons.
private struct EveryTensePanel: View {
    let person: String
    let tables: [VerbCatalog.TenseTable]
    @State private var opened: Set<Tense> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("“\(person)” in every tense").font(Theme.heading).foregroundStyle(Theme.muted)
            Text("Tap a tense to see everyone.").font(Theme.caption).foregroundStyle(Theme.muted).padding(.bottom, 4)
            ForEach(tables) { table in
                if table.id != tables.first?.id { Rectangle().fill(Theme.line.opacity(0.3)).frame(height: 1) }
                row(table)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("every-tense")
    }

    private func row(_ table: VerbCatalog.TenseTable) -> some View {
        let isOpen = opened.contains(table.tense)
        return Button {
            withAnimation(Motion.isStill ? nil : .easeOut(duration: 0.2)) {
                if isOpen { opened.remove(table.tense) } else { opened.insert(table.tense) }
            }
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(table.tense.name).font(Theme.caption).foregroundStyle(Theme.muted)
                    Spacer(minLength: 0)
                    if !isOpen {
                        // The impératif has no "elle", so it shows what it has.
                        Text(table.asked?.text ?? table.forms.map(\.text).joined(separator: ", "))
                            .font(table.isAsked ? Theme.body.bold() : Theme.body)
                            .foregroundStyle(table.isAsked ? Theme.action : Theme.text)
                            .multilineTextAlignment(.trailing)
                    }
                }
                if isOpen { TenseForms(table: table) }
            }
            .frame(maxWidth: .infinity, minHeight: 36, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("every-\(table.tense.rawValue)")
    }
}

private struct FeedbackView: View {
    let verdict: Verdict
    let exercise: Exercise
    /// The right answer with the words that differ from the user's marked.
    let comparison: (typed: [AnswerDiff.Piece], answer: [AnswerDiff.Piece])?
    let isOwnAnswer: Bool
    /// Slang in the French sentence just practised.
    let slang: [String]

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            explanation
            // The user's own wording may not be good French, so it is not read back.
            SpeakerButton(text: exercise.answerToSay(after: isOwnAnswer ? nil : verdict))
        }
        .panel(edge: (verdict.isCorrect ? Theme.good : Theme.bad).opacity(0.7))
    }

    private var explanation: some View {
        VStack(alignment: .leading, spacing: 6) {
            switch verdict {
            case _ where !exercise.choices.isEmpty:
                Label(verdict.isCorrect ? "Correct" : "Not quite", systemImage: verdict.isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .font(Theme.heading).foregroundStyle(verdict.isCorrect ? Theme.good : Theme.bad)
                Text(completed).font(Theme.title)
                if exercise.completed().link.isEmpty { Text("Nothing goes in between.").foregroundStyle(Theme.muted) }
            case let .correct(spelling, slips):
                Label(isOwnAnswer ? "Counted as right" : slips.isEmpty ? "Correct" : "Almost perfect", systemImage: "checkmark.circle.fill")
                    .font(Theme.heading).foregroundStyle(Theme.good)
                if isOwnAnswer { Text("You added this answer, so it is accepted from now on.").foregroundStyle(Theme.muted) }
                if !slips.isEmpty {
                    answer(spelling)
                    Text(slips.map { $0.explanation(isSentence: exercise.isSentence) }.joined(separator: " ")).foregroundStyle(Theme.muted)
                }
            case let .wrong(closest, mistake):
                Label("Not quite", systemImage: "xmark.circle.fill").font(Theme.heading).foregroundStyle(Theme.bad)
                answer(mistake == .different && !exercise.isSentence ? exercise.answer : closest)
                if let comparison, comparison.answer.contains(where: { $0.mark == .moved }) {
                    Text((comparison.typed + comparison.answer).contains(where: \.isDifferent) ? "Words in this colour are right, but belong in another place." : "The right words, but in another order.")
                        .foregroundStyle(Theme.accent)
                }
                if let explanation = mistake.explanation(isSentence: exercise.isSentence) { Text(explanation).foregroundStyle(Theme.muted) }
            }
            if !slang.isEmpty {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Tag(text: "slang", color: Theme.accent)
                    Text(slang.map { "“\($0)”" }.joined(separator: ", ")).foregroundStyle(Theme.accent)
                }
            }
            if let note = exercise.note { Text(note).foregroundStyle(Theme.muted) }
        }
        .font(Theme.body)
        .foregroundStyle(Theme.text)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("feedback")
    }

    private var completed: AttributedString {
        // Of two right answers, the one that was tapped.
        let parts = if case let .correct(spelling, _) = verdict { exercise.completed(with: spelling) } else { exercise.completed() }
        // "à la" stays on one line.
        var link = AttributedString(parts.link.replacing(" ", with: "\u{A0}"))
        link.foregroundColor = Theme.good
        return AttributedString(parts.before) + link + AttributedString(parts.after)
    }

    private func answer(_ text: String) -> some View {
        Text(comparison?.answer.marked(in: Theme.good) ?? AttributedString(text)).font(Theme.title)
    }
}

private extension Verdict.Slip {
    func explanation(isSentence: Bool) -> String {
        switch self {
        case .accent: "Watch the accents."
        case .typo: isSentence ? "Check the spelling." : "One letter was off."
        case .article: "Check the article."
        }
    }
}

private extension Verdict.Mistake {
    func explanation(isSentence: Bool) -> String? {
        switch self {
        case .accent: "The accents matter here."
        case .article: isSentence ? "Check the article." : "Right word, but check the article."
        case .spoken: "People say it your way, but written French keeps “ne”. The Relaxed setting accepts it."
        case .different: nil
        }
    }
}
