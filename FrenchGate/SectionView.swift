import FrenchGateCore
import SwiftUI

extension FrenchGateCore.Section {
    var summary: String {
        switch self {
        case .vocabulary: "Words by theme"
        case .verbs: "Infinitives, participles, every tense"
        case .nouns: "Gender, plurals, meanings"
        case .prepositions: "Place, time, à and de"
        case .adverbs: "Meanings, forming, placing"
        case .cognates: "Helpful and treacherous lookalikes"
        case .grammar: "Articles, pronouns, negation and more"
        case .sentences: "Translate whole sentences"
        case .mixed: "Combine any sections"
        }
    }
}

/// One section's saved sessions.
struct SectionView: View {
    @Environment(AppModel.self) private var model
    @State private var editing: SessionType?
    let section: FrenchGateCore.Section

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 10) {
                    HStack(spacing: 14) {
                        SectionHostView(section: section).frame(width: 112, height: 112)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(section.title)
                                .font(Theme.hero)
                                .lineLimit(2)
                                .minimumScaleFactor(0.5)
                                .foregroundStyle(Theme.text)
                                .accessibilityAddTraits(.isHeader)
                            Text("Level \(model.level.name)").font(Theme.body).foregroundStyle(Theme.muted)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    VStack(spacing: 2) {
                        Text("« \(section.greeting.french) »").font(Theme.body.italic()).foregroundStyle(Theme.action)
                        Text(section.greeting.english).font(Theme.caption).foregroundStyle(Theme.muted)
                    }
                    .multilineTextAlignment(.center)
                    .accessibilityElement(children: .combine)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 18)
                .overlay { CornerFrame(corner: 56) }

                if section == .grammar {
                    NavigationLink { ArticleGuideView() } label: { LinkRow(title: "De or du, à or au?", details: "The rules, with examples") }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("article-guide")
                }
                ForEach(model.types(in: section)) { type in
                    SessionRow(type: type) { editing = type }
                }
                Button("New exercise") {
                    editing = SessionType(name: "", section: section) {
                        if section == .cognates { $0.direction = .frenchToEnglish }
                    }
                }
                .buttonStyle(GateButtonStyle(kind: .outlined))
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background { ThemeBackground() }
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editing) { SessionEditor(type: $0) }
    }
}

private struct SessionRow: View {
    @Environment(AppModel.self) private var model
    let type: SessionType
    let edit: () -> Void

    var body: some View {
        let resumes = model.canResume(type)
        HStack(spacing: 14) {
            Button { model.startSession(type) } label: {
                HStack(spacing: 14) {
                    // The shield carries the length; practice shields are plain.
                    Text(type.wordCount, format: .number)
                        .font(Theme.heading)
                        .minimumScaleFactor(0.6)
                        .foregroundStyle(type.unlocksApps ? Theme.onAction : Theme.accent)
                        .padding(.bottom, 6)
                        .frame(width: 40, height: 48)
                        .background { Shield().fill(type.unlocksApps ? Theme.accent : .clear) }
                        .overlay { Shield().stroke(Theme.accent, lineWidth: 1.5) }
                        .accessibilityLabel("\(type.wordCount) questions")
                    VStack(alignment: .leading, spacing: 2) {
                        Text(type.name).font(Theme.heading).foregroundStyle(Theme.text)
                            // A single long word gets smaller rather than breaking in two.
                            .lineLimit(type.name.contains(" ") ? nil : 1).minimumScaleFactor(0.7)
                        Text(details).font(Theme.caption).foregroundStyle(Theme.muted)
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    Text(resumes ? "Resume" : "Start").font(Theme.heading).foregroundStyle(Theme.action)
                }
                .contentShape(Rectangle())
            }
            .accessibilityIdentifier("session-\(type.name)")
            Button(action: edit) {
                Image(systemName: "slider.horizontal.3")
                    .foregroundStyle(Theme.muted)
                    .frame(width: 32, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Edit \(type.name)")
        }
        .buttonStyle(.plain)
        .panel(edge: resumes ? Theme.action : Theme.edge)
    }

    /// Named only when some verbs are left out.
    private var groups: String? {
        let kinds = type.verbs.kinds
        guard !Set(Verb.Kind.allCases).subtracting(kinds).subtracting([.reflexive]).isEmpty else { return nil }
        if kinds == [.reflexive] { return "reflexive" }
        let numbers = Set(kinds.compactMap(\.group)).sorted().map(String.init)
        return numbers.isEmpty ? nil : (numbers.count == 1 ? "group " : "groups ") + numbers.joined(separator: " and ")
    }

    private var details: String {
        var parts: [String] = []
        if type.section == .verbs, type.verbs.practice.contains(.conjugations) {
            let tenses = type.verbs.activeTenses(at: model.level)
            parts.append(tenses.count == 1 ? tenses[0].name : "\(tenses.count) tenses")
        }
        if type.section == .verbs {
            if let groups { parts.append(groups) }
        } else if let topics = type.topics {
            parts.append(topics.count == 1 ? topics.first! : "\(topics.count) topics")
        }
        if model.blockingOn { parts.append(type.unlocksApps ? "unlocks \(type.unlockMinutes) min" : "practice only") }
        return parts.isEmpty ? "\(type.wordCount) questions" : parts.joined(separator: " · ")
    }
}
