import FrenchGateCore
import SwiftUI

/// Swipe right on words you know and left on words you don't.
struct WordSortView: View {
    private struct Sorted {
        let word: Entry
        let isKnown: Bool
    }

    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var word: Entry?
    @State private var offset = CGSize.zero
    @State private var isLeaving = false
    @State private var history: [Sorted] = []
    @State private var levelChange: String?
    /// On the smallest iPhones, everything moves closer together.
    @State private var isShort = false
    /// Opens the words of this level still to learn.
    @State private var shownLevel: Level?

    private var isStill: Bool { reduceMotion || Motion.isStill }

    var body: some View {
        VStack(spacing: isShort ? 9 : 16) {
            VStack(spacing: 4) {
                Text("Do you know it?").font(Theme.title).foregroundStyle(Theme.text).accessibilityAddTraits(.isHeader)
                Text(levelNote)
                    .font(Theme.caption).foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier("sort-level")
            }
            HStack(spacing: 8) {
                ForEach(Catalog.levels) { level in
                    ChoiceButton(text: level.name, isChosen: level == model.sortOnly) { choose(level) }
                        .accessibilityLabel("Only \(level.name) words")
                }
            }
            Spacer(minLength: 0)
            if let word {
                SwipeCard(word: word, right: "I know it", left: "I don't", isShort: isShort, isLeaving: isLeaving, offset: $offset) { sort(isKnown: $0) }
                    .layoutPriority(1)
            } else {
                SittingMascot(wake: 1, flame: 1).frame(height: 170)
                Text("You've sorted every word there is.").font(Theme.body).foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 0)
            Text(tally)
                .font(Theme.caption).foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
                // The card stays where it is when this gets shorter.
                .lineLimit(history.isEmpty ? 2 : 1, reservesSpace: true)
                .accessibilityIdentifier("tally")
            if word != nil {
                HStack(spacing: 12) {
                    Button("I don't") { sort(isKnown: false) }.buttonStyle(GateButtonStyle(kind: .outlined))
                    Button("I know it") { sort(isKnown: true) }.buttonStyle(GateButtonStyle())
                }
            }
            HStack(spacing: 12) {
                NavigationLink { KnownWordsView() } label: { LinkRow(title: "Known", details: Self.size(model.knownWords)) }
                    .accessibilityIdentifier("known-words")
                NavigationLink { LearningWordsView() } label: { LinkRow(title: "Learning", details: Self.size(model.learningWords)) }
                    .accessibilityIdentifier("learning-words")
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, isShort ? 8 : 16)
        .frame(minHeight: 0, maxHeight: .infinity)
        .onGeometryChange(for: Bool.self) { $0.size.height < 620 } action: { isShort = $0 }
        .background { ThemeBackground() }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("Undo", systemImage: "arrow.uturn.backward", action: undo).disabled(history.isEmpty || isLeaving)
        }
        .alert("No more \(model.finishedLevel?.level.name ?? "") words to sort", isPresented: Binding(
            get: { model.finishedLevel != nil }, set: { if !$0 { model.finishedLevel = nil } })
        ) {
            if let finished = model.finishedLevel, finished.isLearningSome { Button("Show them") { shownLevel = finished.level } }
            Button("OK", role: .cancel) {}
        } message: { Text(model.finishedLevel?.note ?? "") }
        .navigationDestination(item: $shownLevel) { LearningWordsView(level: $0) }
        // A word marked elsewhere meanwhile, such as in the list, must not be offered again.
        .onAppear { if word.map({ model.marks[$0.id] != nil }) ?? true { word = model.nextWordToSort() } }
        .onDisappear {
            Speaker.shared.stop()
            model.refresh()
        }
        .onChange(of: word?.id) {
            if model.readsAloud, let word { Speaker.shared.say(word.answers(in: .french)[0], wasAsked: false) }
        }
    }

    private static func size(_ words: [Entry]) -> String { words.count == 1 ? "1 word" : "\(words.count) words" }

    private var levelNote: String {
        if let only = model.sortOnly { return "Only \(only.name) words. Tap \(only.name) again for all levels" }
        return levelChange ?? word?.level.map { "Level \($0.name)" } ?? ""
    }

    /// Choosing the chosen level again goes back to all levels.
    private func choose(_ level: Level) {
        guard !isLeaving else { return }
        model.sortOnly = level == model.sortOnly ? nil : level
        levelChange = nil
        show(model.nextWordToSort())
    }

    private var tally: String {
        guard !history.isEmpty else { return "Swipe right if you know it, left if you don't. Stop whenever you like." }
        let known = history.filter(\.isKnown).count
        return "This time: \(known) known, \(history.count - known) to learn"
    }

    private func sort(isKnown: Bool) {
        guard let sorted = word, !isLeaving else { return }
        isLeaving = true
        withAnimation(isStill ? nil : .easeIn(duration: 0.2)) {
            offset = CGSize(width: isKnown ? 600 : -600, height: offset.height)
        } completion: {
            let before = model.sortLevel
            model.mark(sorted.id, isKnown: isKnown)
            history.append(Sorted(word: sorted, isKnown: isKnown))
            let after = model.sortLevel
            if after != before {
                levelChange = after > before ? "You know most of these, so here come \(after.name) words too" : "Back to \(after.name) words"
            } else if history.count.isMultiple(of: 4) {
                levelChange = nil
            }
            show(model.nextWordToSort())
        }
    }

    private func undo() {
        guard let last = history.popLast() else { return }
        model.removeMark(last.word.id)
        levelChange = nil
        show(last.word)
    }

    private func show(_ next: Entry?) {
        offset = .zero
        withAnimation(isStill ? nil : .easeOut(duration: 0.2)) { word = next }
        isLeaving = false
    }
}

/// A word to swipe right or left.
private struct SwipeCard: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let word: Entry
    let right: String, left: String
    let isShort: Bool, isLeaving: Bool
    @Binding var offset: CGSize
    /// Shows the meaning and the example only after a tap.
    var asksFirst = false
    let decide: (Bool) -> Void
    @State private var shownID: String?

    private var isShown: Bool { !asksFirst || shownID == word.id }
    private var isStill: Bool { reduceMotion || Motion.isStill }

    var body: some View {
        let pull = min(1, abs(offset.width) / 110)
        return VStack(spacing: 0) {
            WordFace(word: word, show: isShown ? nil : { shownID = word.id })
            // The shorter one, so that the card fits on a small screen.
            if let example = Catalog.examples(for: word.id).min(by: { $0.french.count < $1.french.count }) {
                let text = ExampleText(example: example, alignment: .center).padding(.bottom, 24)
                if isShown { text } else { text.hidden() }
            }
        }
            .padding(.horizontal, 30)
            // Much the same height for every word.
            .frame(maxWidth: .infinity, minHeight: isShort ? 200 : 270)
            .background(Theme.panel, in: PlateCorners())
            .overlay { CornerFrame(corner: 72) }
            .overlay(alignment: offset.width > 0 ? .topLeading : .topTrailing) {
                Text(offset.width > 0 ? right : left)
                    .font(Theme.heading)
                    .foregroundStyle(Theme.onAction)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(offset.width > 0 ? Theme.good : Theme.bad, in: Capsule())
                    .padding(14)
                    .opacity(pull)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
            .onTapGesture { if asksFirst { shownID = word.id } }
            .offset(x: offset.width, y: offset.height * 0.3)
            .rotationEffect(.degrees(offset.width / 22))
            .gesture(DragGesture()
                .onChanged { if !isLeaving { offset = $0.translation } }
                .onEnded { drag in
                    let end = abs(drag.predictedEndTranslation.width) > abs(drag.translation.width) ? drag.predictedEndTranslation.width : drag.translation.width
                    // A quick flick counts too, as long as it is clearly sideways.
                    if abs(end) > 130, abs(drag.translation.width) > 30, end * drag.translation.width > 0 {
                        decide(end > 0)
                    } else {
                        withAnimation(isStill ? nil : .spring(duration: 0.35)) { offset = .zero }
                    }
                })
            .id(word.id)
            .transition(isStill ? .identity : .scale(scale: 0.9).combined(with: .opacity))
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("sort-card")
    }
}

/// Goes through the known words, one card at a time: does the user still remember them?
struct RecallView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Which known words to go through.
    let type: SessionType
    /// Set once, as forgotten words leave the list of known ones.
    @State private var words: [Entry]?
    @State private var history: [AppModel.Recalled] = []
    @State private var offset = CGSize.zero
    @State private var isLeaving = false
    @State private var isShort = false

    private var isStill: Bool { reduceMotion || Motion.isStill }
    private var word: Entry? { words.flatMap { $0.indices.contains(history.count) ? $0[history.count] : nil } }

    var body: some View {
        VStack(spacing: isShort ? 9 : 16) {
            VStack(spacing: 4) {
                Text("Do you remember it?").font(Theme.title).foregroundStyle(Theme.text).accessibilityAddTraits(.isHeader)
                Text(word == nil ? "" : "\(history.count + 1) of \(words?.count ?? 0)")
                    .font(Theme.caption).foregroundStyle(Theme.muted)
                    .accessibilityIdentifier("recall-place")
            }
            Spacer(minLength: 0)
            if let word {
                SwipeCard(word: word, right: "I remember", left: "I forgot", isShort: isShort, isLeaving: isLeaving, offset: $offset, asksFirst: true) { recall($0) }
                    .layoutPriority(1)
            } else if words != nil {
                SittingMascot(wake: 1, flame: 1).frame(height: 170)
                Text("Those were all of them.").font(Theme.body).foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 0)
            Text(tally)
                .font(Theme.caption).foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
                .lineLimit(2, reservesSpace: true)
                .accessibilityIdentifier("tally")
            if word != nil {
                HStack(spacing: 12) {
                    Button("I forgot") { recall(false) }.buttonStyle(GateButtonStyle(kind: .outlined))
                    Button("I remember") { recall(true) }.buttonStyle(GateButtonStyle())
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, isShort ? 8 : 16)
        .frame(minHeight: 0, maxHeight: .infinity)
        .onGeometryChange(for: Bool.self) { $0.size.height < 620 } action: { isShort = $0 }
        .background { ThemeBackground() }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("Undo", systemImage: "arrow.uturn.backward", action: undo).disabled(history.isEmpty || isLeaving)
        }
        .onAppear { if words == nil { words = model.wordsToRecall(type) } }
        .onDisappear {
            Speaker.shared.stop()
            model.refresh()
        }
        .onChange(of: word?.id) {
            if model.readsAloud, let word { Speaker.shared.say(word.answers(in: .french)[0], wasAsked: false) }
        }
    }

    private var tally: String {
        guard !history.isEmpty else { return "Swipe right if you remember it, left if you forgot it. Stop whenever you like." }
        let remembered = history.filter(\.remembers).count
        return "This time: \(remembered) remembered, \(history.count - remembered) forgotten"
    }

    private func recall(_ remembers: Bool) {
        guard let word, !isLeaving else { return }
        isLeaving = true
        withAnimation(isStill ? nil : .easeIn(duration: 0.2)) {
            offset = CGSize(width: remembers ? 600 : -600, height: offset.height)
        } completion: {
            move { history.append(model.recall(word, remembers: remembers)) }
            isLeaving = false
        }
    }

    private func undo() {
        guard let last = history.last else { return }
        model.undo(last)
        move { history.removeLast() }
    }

    private func move(_ change: () -> Void) {
        offset = .zero
        withAnimation(isStill ? nil : .easeOut(duration: 0.2), change)
    }
}

/// A word with its meaning and a speaker button.
private struct WordFace: View {
    @Environment(AppModel.self) private var model
    let word: Entry
    /// While there is one, it stands in for the meaning.
    var show: (() -> Void)?

    var body: some View {
        VStack(spacing: 8) {
            let french = word.answers(in: .french)[0]
            Text(AttributedString(verb: french, showsLinks: model.showsVerbLinks, linkFont: Theme.body))
                .font(french.count > 16 ? Theme.title : Theme.hero)
                .foregroundStyle(Theme.text)
                .minimumScaleFactor(0.6)
                .accessibilityIdentifier("word")
            let meaning = Text(word.answers(in: .english).prefix(2).joined(separator: " / ")).font(Theme.body).foregroundStyle(Theme.action)
            if let show {
                // The meaning keeps its place, so that nothing moves when it appears.
                ZStack {
                    meaning.hidden()
                    Button("Tap to see the meaning", action: show).font(Theme.caption).foregroundStyle(Theme.muted)
                }
            } else {
                meaning.accessibilityIdentifier("meaning")
            }
            SpeakerButton(text: french)
        }
        .multilineTextAlignment(.center)
        .padding(.vertical, 20)
    }
}

/// A word in a list, with its meaning, an example and something to do with it.
private struct WordRow: View {
    @Environment(AppModel.self) private var model
    let word: Entry
    let action: String
    let perform: () -> Void

    var body: some View {
        let french = word.answers(in: .french)[0]
        VStack(spacing: 4) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(AttributedString(verb: french, showsLinks: model.showsVerbLinks, linkFont: Theme.caption)).font(Theme.heading).foregroundStyle(Theme.text)
                    Text(word.answers(in: .english).prefix(2).joined(separator: " / ")).font(Theme.caption).foregroundStyle(Theme.muted)
                }
                .accessibilityElement(children: .combine)
                Spacer(minLength: 8)
                Button(action) { withAnimation(Motion.isStill ? nil : .default, perform) }
                    .font(Theme.body)
                    .foregroundStyle(Theme.action)
                    .frame(minWidth: 44, minHeight: 44)
                    .accessibilityLabel("\(action) \(french)")
            }
            if let example = Catalog.examples(for: word.id).first { ExampleText(example: example) }
        }
        .panel()
    }
}

/// The words still to learn, of all levels or of one.
struct LearningWordsView: View {
    @Environment(AppModel.self) private var model
    /// `nil` means every level.
    @State var level: Level?

    var body: some View {
        let all = model.learningWords
        let words = all.filter { level == nil || $0.level ?? .a1 == level }
        let type = LearningWords.type(level: level), count = min(words.count, type.wordCount)
        ScrollView {
            LazyVStack(spacing: 10) {
                Text("Words you're learning").font(Theme.hero).foregroundStyle(Theme.text).multilineTextAlignment(.center).accessibilityAddTraits(.isHeader)
                Text(all.isEmpty
                    ? "Words you say you don't know, or meet in an exercise without knowing them yet, are listed here."
                    : "You said you don't know these, or met them in an exercise. Get one right first time, and it joins the words you know.")
                    .font(Theme.caption).foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                    .padding(.bottom, 8)
                if !all.isEmpty {
                    HStack(spacing: 8) {
                        ForEach(Catalog.levels) { one in
                            ChoiceButton(text: one.name, isChosen: one == level) { level = one == level ? nil : one }
                                .accessibilityLabel("Only \(one.name) words")
                        }
                    }
                    Button(model.canResume(type) ? "Resume the exercise" : count == 0 ? "No such words" : count == 1 ? "Practise this word"
                        : words.count > count ? "Practise \(count) of these words" : "Practise these \(count) words") { model.startSession(type) }
                        .buttonStyle(GateButtonStyle())
                        .disabled(count == 0)
                        .accessibilityIdentifier("practise")
                    SectionLabel(words.count == 1 ? "1 word" : "\(words.count) words").padding(.top, 8)
                }
                ForEach(words) { word in
                    WordRow(word: word, action: "I know it now") { model.mark(word.id, isKnown: true) }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background { ThemeBackground() }
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Every word marked as known, in the order and groups the user likes.
struct KnownWordsView: View {
    @Environment(AppModel.self) private var model
    /// Empty means every kind.
    @State private var kinds: Set<WordKind> = []
    /// Empty means every level.
    @State private var levels: Set<Level> = []
    /// `nil` means anything.
    @State private var topic: String?
    @State private var count = 10
    @State private var direction = SessionType.Direction.englishToFrench
    @AppStorage("knownWordsOrder", store: Storage.defaults) private var order = WordList.Order.newest
    @AppStorage("knownWordsGrouping", store: Storage.defaults) private var grouping = WordList.Grouping.none

    var body: some View {
        let all = model.knownWords
        let type = KnownWordTest.type(kinds: kinds, levels: levels, topic: topic, count: count, direction: direction)
        let words = all.filter { KnownWordTest.asks($0, in: type) }
        ScrollView {
#if SPLIT
            VStack(spacing: 10) {
                Text("Words you know").font(Theme.hero).foregroundStyle(Theme.text).accessibilityAddTraits(.isHeader)
                Text(all.isEmpty
                    ? "Words you mark as known or get right first time are listed here."
                    : "These stay out of the widget and your exercises. Now and then one comes back as a check, and if you miss it, it returns to normal practice. Verbs you know are still conjugated.")
                    .font(Theme.caption).foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                    .padding(.bottom, 8)
                if !all.isEmpty {
                    test(all, type, chosen: words.count)
                    SectionLabel(words.count == 1 ? "1 word" : "\(words.count) words").padding(.top, 8)
                    HStack {
                        Picker("Order", selection: $order) { ForEach(WordList.Order.allCases, id: \.self) { Text($0.rawValue) } }.accessibilityIdentifier("order")
                        Spacer(minLength: 0)
                        Picker("Groups", selection: $grouping) { ForEach(WordList.Grouping.allCases, id: \.self) { Text($0.rawValue) } }.accessibilityIdentifier("grouping")
                    }
                    .tint(Theme.action)
                }
                LazyVStack(spacing: 10) {
#if FLAT
                ForEach(WordList.arrange(words, order: order, by: grouping).flatMap { g in
                    (g.title.isEmpty ? [] : [FlatRow(id: "group/" + g.title, title: "\(g.title) (\(g.words.count))", word: nil)]) + g.words.map { FlatRow(id: g.title + "/" + $0.id, title: "", word: $0) }
                }) { row in
                    if let word = row.word {
                        WordRow(word: word, action: "Undo") { model.removeMark(word.id) }
                    } else {
                        Text(row.title).font(Theme.heading).foregroundStyle(Theme.text)
                            .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 10)
                            .accessibilityAddTraits(.isHeader).accessibilityIdentifier("group")
                    }
                }
#else
                ForEach(WordList.arrange(words, order: order, by: grouping)) { group in
                    if !group.title.isEmpty {
                        Text("\(group.title) (\(group.words.count))").font(Theme.heading).foregroundStyle(Theme.text)
                            .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 10)
                            .accessibilityAddTraits(.isHeader).accessibilityIdentifier("group")
                    }
                    // A word can be in several groups, and a lazy list leaves out rows it takes for the same.
                    ForEach(group.words.map { (id: group.title + "/" + $0.id, word: $0) }, id: \.id) { word in
                        WordRow(word: word.word, action: "Undo") { model.removeMark(word.word.id) }
                    }
                }
#endif
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
#else
            LazyVStack(spacing: 10) {
                Text("Words you know").font(Theme.hero).foregroundStyle(Theme.text).accessibilityAddTraits(.isHeader)
                Text(all.isEmpty
                    ? "Words you mark as known or get right first time are listed here."
                    : "These stay out of the widget and your exercises. Now and then one comes back as a check, and if you miss it, it returns to normal practice. Verbs you know are still conjugated.")
                    .font(Theme.caption).foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                    .padding(.bottom, 8)
                if !all.isEmpty {
                    test(all, type, chosen: words.count)
                    SectionLabel(words.count == 1 ? "1 word" : "\(words.count) words").padding(.top, 8)
                    HStack {
                        Picker("Order", selection: $order) { ForEach(WordList.Order.allCases, id: \.self) { Text($0.rawValue) } }.accessibilityIdentifier("order")
                        Spacer(minLength: 0)
                        Picker("Groups", selection: $grouping) { ForEach(WordList.Grouping.allCases, id: \.self) { Text($0.rawValue) } }.accessibilityIdentifier("grouping")
                    }
                    .tint(Theme.action)
                }
#if FLAT
                ForEach(WordList.arrange(words, order: order, by: grouping).flatMap { g in
                    (g.title.isEmpty ? [] : [FlatRow(id: "group/" + g.title, title: "\(g.title) (\(g.words.count))", word: nil)]) + g.words.map { FlatRow(id: g.title + "/" + $0.id, title: "", word: $0) }
                }) { row in
                    if let word = row.word {
                        WordRow(word: word, action: "Undo") { model.removeMark(word.id) }
                    } else {
                        Text(row.title).font(Theme.heading).foregroundStyle(Theme.text)
                            .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 10)
                            .accessibilityAddTraits(.isHeader).accessibilityIdentifier("group")
                    }
                }
#else
                ForEach(WordList.arrange(words, order: order, by: grouping)) { group in
                    if !group.title.isEmpty {
                        Text("\(group.title) (\(group.words.count))").font(Theme.heading).foregroundStyle(Theme.text)
                            .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 10)
                            .accessibilityAddTraits(.isHeader).accessibilityIdentifier("group")
                    }
                    // A word can be in several groups, and a lazy list leaves out rows it takes for the same.
                    ForEach(group.words.map { (id: group.title + "/" + $0.id, word: $0) }, id: \.id) { word in
                        WordRow(word: word.word, action: "Undo") { model.removeMark(word.word.id) }
                    }
                }
#endif
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
#endif
        }
        .background { ThemeBackground() }
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Choosing a kind, a level or a topic narrows down both the test and the list below it.
    private func test(_ all: [Entry], _ type: SessionType, chosen: Int) -> some View {
        let sizes = Dictionary(grouping: all, by: \.wordKind).mapValues(\.count)
        let topics = Dictionary(all.flatMap { $0.facts?.topics ?? [] }.map { ($0, 1) }, uniquingKeysWith: +)
        return VStack(spacing: 12) {
            SectionLabel("Test yourself")
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 8)], spacing: 8) {
                ChoiceButton(text: "All \(all.count)", isChosen: kinds.isEmpty) { kinds = [] }
                ForEach(WordKind.allCases) { kind in
                    ChoiceButton(text: "\(kind.name) \(sizes[kind] ?? 0)", isChosen: kinds.contains(kind)) { kinds.formSymmetricDifference([kind]) }
                        .accessibilityIdentifier("kind-\(kind.rawValue)")
                }
            }
            HStack(spacing: 8) {
                ForEach(Catalog.levels) { level in
                    ChoiceButton(text: level.name, isChosen: levels.contains(level)) { levels.formSymmetricDifference([level]) }
                        .accessibilityLabel("Level \(level.name)")
                }
            }
            Picker("Topic", selection: $topic) {
                Text("Any topic").tag(String?.none)
                // The chosen one stays, even once its last word is gone.
                ForEach(WordList.topics.filter { topics[$0] != nil || $0 == topic }, id: \.self) { Text("\($0) (\(topics[$0] ?? 0))").tag(String?.some($0)) }
            }
            .tint(Theme.action)
            .accessibilityIdentifier("topic")
            HStack {
                Picker("Questions", selection: $count) { ForEach([10, 20, 50], id: \.self) { Text("Up to \($0) words").tag($0) } }
                Spacer(minLength: 0)
                Picker("Translate", selection: $direction) {
                    Text("Into French").tag(SessionType.Direction.englishToFrench)
                    Text("Into English").tag(SessionType.Direction.frenchToEnglish)
                    Text("Both ways").tag(SessionType.Direction.mixed)
                }
            }
            .tint(Theme.action)
            Text("A word you miss is no longer marked as known, unless you choose to keep it.")
                .font(Theme.caption).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
            Button(model.canResume(type) ? "Resume the test" : chosen == 0 ? "No such words" : "Test me on \(min(count, chosen)) \(min(count, chosen) == 1 ? "word" : "words")") { model.startSession(type) }
                .buttonStyle(GateButtonStyle())
                .disabled(chosen == 0)
                .accessibilityIdentifier("start-test")
            NavigationLink { RecallView(type: type) } label: { Text(chosen == 1 ? "Go through 1 word" : "Go through all \(chosen) words") }
                .buttonStyle(GateButtonStyle(kind: .outlined))
                .disabled(chosen == 0)
                .accessibilityIdentifier("recall")
            Text("Going through them is like sorting: swipe right if you still remember a word. What you forgot goes back to your practice.")
                .font(Theme.caption).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
        }
        .panel()
    }
}

/// One word, opened by tapping the Lock Screen widget.
struct WordSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let word: Entry

    var body: some View {
        VStack(spacing: 16) {
            WordFace(word: word)
                .frame(maxWidth: .infinity, minHeight: 200)
                .padding(.horizontal, 30)
                .overlay { CornerFrame(corner: 72) }
            Button("I know this") { choose(isKnown: true) }.buttonStyle(GateButtonStyle())
            Button("Keep showing me") { choose(isKnown: false) }.buttonStyle(GateButtonStyle(kind: .outlined))
        }
        .padding(24)
        .frame(maxHeight: .infinity)
        .background { ThemeBackground() }
        .onAppear { if model.readsAloud { Speaker.shared.say(word.answers(in: .french)[0], wasAsked: false) } }
        .onDisappear { Speaker.shared.stop() }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func choose(isKnown: Bool) {
        model.mark(word.id, isKnown: isKnown)
        model.refresh()
        dismiss()
    }
}

private struct FlatRow: Identifiable { let id: String; let title: String; let word: Entry? }
