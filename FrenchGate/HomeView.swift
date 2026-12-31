import FrenchGateCore
import SwiftUI

struct HomeView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text("French Gate")
                    .font(Theme.hero)
                    .foregroundStyle(Theme.text)
                    .accessibilityAddTraits(.isHeader)
                if model.blockingOn {
                    // Redraws each second; the unlock itself is a saved end time.
                    TimelineView(.periodic(from: .now, by: 1)) { timeline in
                        LockStatus(timeLeft: model.unlock?.timeLeft(at: timeline.date) ?? 0)
                    }
                    if model.lastGateCheck == nil {
                        NavigationLink { SetupView() } label: {
                            LinkRow(title: "Finish setting up blocking", details: "\(BlockedApp.allNames) still open freely")
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("setup")
                    }
                } else {
                    LivingScene(openness: 1).frame(height: 170)
                }
                SectionLabel("Your level").padding(.top, 4)
                LevelPicker()
                if let advice = model.levelAdvice, model.suggestsNextLevel() { NextLevelPanel(advice: advice, canPostpone: true) }
                HStack(spacing: 12) {
                    Stat(value: model.progress.practised, label: "Practised")
                    NavigationLink { PracticeView() } label: { Stat(value: model.streak, label: "Day streak", opens: true) }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("practice")
                }
                if model.progress.practised > 0 { ProgressPanel(progress: model.progress) }
                NavigationLink { SkillsView() } label: { SkillsRow() }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("skills")
                NavigationLink { WordSortView() } label: { SortRow() }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("sort")
                SectionLabel("Sections").padding(.top, 4)
                ForEach(FrenchGateCore.Section.allCases) { section in
                    NavigationLink(value: section) { SectionRow(section: section) }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("section-\(section.rawValue)")
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background { ThemeBackground() }
        .toolbar {
            NavigationLink { SettingsView() } label: { Label("Settings", systemImage: "gearshape.fill") }
        }
    }
}

private struct LevelPicker: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        HStack(spacing: 8) {
            ForEach(Catalog.levels) { level in
                ChoiceButton(text: level.name, isChosen: level == model.level) { model.level = level }
                    .accessibilityLabel("Level \(level.name)")
            }
        }
    }
}

private struct SkillsRow: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let weak = model.skills.skills(.weak)
        LinkRow(title: "Your skills", details: weak.isEmpty
            ? "What you know well, and what needs work" : "To work on: \(weak.prefix(2).map(\.skill).joined(separator: ", "))")
    }
}

private struct SortRow: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let known = model.knownWords.count
        LinkRow(title: "Sort words", details: known == 0
            ? "Clear out the words you already know" : "\(known) marked as known")
    }
}

struct LinkRow: View {
    let title: String
    let details: String

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(Theme.heading).foregroundStyle(Theme.text)
                Text(details)
                    .font(Theme.caption).foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").foregroundStyle(Theme.action).accessibilityHidden(true)
        }
        .panel()
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

private struct SectionRow: View {
    let section: FrenchGateCore.Section

    var body: some View {
        HStack(spacing: 14) {
            SectionHostView(section: section, isPortrait: true)
                .frame(width: 58, height: 58)
                .padding(.vertical, -6)
            VStack(alignment: .leading, spacing: 2) {
                Text(section.title).font(Theme.heading).foregroundStyle(Theme.text)
                Text(section.summary).font(Theme.caption).foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").foregroundStyle(Theme.action).accessibilityHidden(true)
        }
        .panel()
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

private struct LockStatus: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let timeLeft: TimeInterval

    var body: some View {
        let unlocked = timeLeft > 0
        VStack(spacing: 14) {
            LivingScene(openness: unlocked ? 1 : 0)
                .frame(height: 170)
                .animation(reduceMotion ? nil : .easeInOut(duration: 1.2), value: unlocked)
            VStack(spacing: 2) {
                Label(unlocked ? "Unlocked" : "Locked", systemImage: unlocked ? "lock.open.fill" : "lock.fill")
                    .font(Theme.title)
                    .foregroundStyle(unlocked ? Theme.good : Theme.bad)
                Text(BlockedApp.allNames).font(Theme.caption).foregroundStyle(Theme.muted)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(BlockedApp.allNames) are \(unlocked ? "unlocked" : "locked")")
            .accessibilityAddTraits(.isStaticText)
            .accessibilityIdentifier("lock-status")
            if unlocked {
                Text(Duration.seconds(timeLeft.rounded(.up)).formatted(.time(pattern: .minuteSecond)))
                    .font(Theme.readout)
                    .foregroundStyle(Theme.text)
                    .accessibilityLabel("Time left")
                    .accessibilityValue(Duration.seconds(timeLeft.rounded(.up)).formatted(.units(width: .wide)))
            } else if let type = model.unlockType {
                Button("Unlock for \(type.unlockMinutes) minutes") { model.startSession(type) }
                    .buttonStyle(GateButtonStyle())
                Text("\(type.section.title) · \(type.name)").font(Theme.caption).foregroundStyle(Theme.muted)
            }
        }
        .frame(maxWidth: .infinity)
        .panel()
    }
}

/// Everything practised so far, split by how well it is known.
private struct ProgressPanel: View {
    let progress: LearningProgress

    var body: some View {
        let parts = [(progress.toRetry, "To retry", Theme.bad), (progress.onTheWay, "On the way", Theme.accent), (progress.learned, "Learned", Theme.good)]
        VStack(alignment: .leading, spacing: 12) {
            GeometryReader { space in
                let shown = parts.filter { $0.0 > 0 }
                let width = space.size.width - 3 * Double(shown.count - 1)
                HStack(spacing: 3) {
                    ForEach(shown, id: \.1) { count, _, color in
                        Capsule().fill(color).frame(width: width * Double(count) / Double(progress.practised))
                    }
                }
            }
            .frame(height: 8)
            .accessibilityHidden(true)
            HStack(alignment: .top) {
                ForEach(parts, id: \.1) { count, name, color in
                    VStack(alignment: .leading, spacing: 0) {
                        Text(count, format: .number).font(Theme.title).foregroundStyle(color)
                        Text(name).font(Theme.caption).foregroundStyle(Theme.muted)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityElement(children: .combine)
                }
            }
            Text("\(ready) Something is learned once you get it right three times, spread over at least four days. A single word is learned as soon as you get it right first time.")
                .font(Theme.caption)
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .panel()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("progress")
    }

    private var ready: String {
        switch progress.due {
        case 0: "Nothing needs reviewing right now."
        case 1: "1 is ready to review and will come up first."
        default: "\(progress.due) are ready to review and will come up first."
        }
    }
}

private struct Stat: View {
    let value: Int
    let label: String
    /// Whether a tap shows more.
    var opens = false

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(value, format: .number).font(Theme.readout).foregroundStyle(Theme.text)
                if opens {
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").foregroundStyle(Theme.action).accessibilityHidden(true)
                }
            }
            Text(label).font(Theme.caption).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel()
        .accessibilityElement(children: .combine)
    }
}
