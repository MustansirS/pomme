import FrenchGateCore
import SwiftUI

struct FinishedView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var missingApp: BlockedApp?
    @State private var gateIsUp = false
    @State private var flame = 0.0
    let summary: AppModel.Summary

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 8) {
                    if summary.unlockedMinutes != nil {
                        LivingScene(openness: gateIsUp ? 1 : 0).frame(height: 190)
                            .overlay(alignment: .bottomTrailing) { cheeringHost.frame(width: 96, height: 96) }
                    } else {
                        // Practice wakes the dragon instead of raising the gate.
                        HStack(alignment: .bottom, spacing: 0) {
                            if summary.section != .mixed { cheeringHost.frame(width: 130, height: 130) }
                            SittingMascot(wake: gateIsUp ? 1 : 0, flame: flame).frame(height: 170)
                        }
                        .frame(height: 170, alignment: .bottom)
                    }
                    Text("\(summary.correct) of \(summary.total)")
                        .font(Theme.hero)
                        .foregroundStyle(Theme.text)
                    Text("right first time").font(Theme.body).foregroundStyle(Theme.muted)
                    if let minutes = summary.unlockedMinutes {
                        Label("Unlocked for \(minutes) minutes", systemImage: "lock.open.fill")
                            .font(Theme.body.weight(.bold))
                            .foregroundStyle(Theme.good)
                            .padding(.top, 8)
                    }
                }
                .frame(maxWidth: .infinity)
                .panel()

                Text(whatHappensNext)
                    .font(Theme.caption)
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
                    .accessibilityIdentifier("what-happens-next")

                if !summary.missed.isEmpty {
                    SectionLabel(summary.testedKnownWords ? "Words you missed" : "To review").padding(.top, 8)
                    ForEach(summary.missed) { exercise in
                        HStack(alignment: .top, spacing: 8) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(exercise.answer).font(Theme.heading).foregroundStyle(Theme.text)
                                Text(exercise.instruction + ": " + exercise.prompt).font(Theme.body).foregroundStyle(Theme.muted)
                                if summary.testedKnownWords {
                                    if model.marks[exercise.id]?.isKnown == true {
                                        Text("Kept as known").font(Theme.body).foregroundStyle(Theme.good).frame(minHeight: 44)
                                    } else {
                                        KeepKnownButton(id: exercise.id)
                                    }
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            SpeakerButton(text: exercise.answerToSay())
                        }
                        .panel()
                    }
                }
            }
            .padding(20)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 12) {
                if summary.unlockedMinutes != nil {
                    // The unlock was saved before this screen appeared.
                    ForEach(BlockedApp.allCases) { app in
                        Button("Open \(app.name)") {
                            openURL(app.url) { opened in if !opened { missingApp = app } }
                        }
                        .buttonStyle(GateButtonStyle())
                    }
                }
                Button("Done") { model.closeSummary() }
                    .buttonStyle(GateButtonStyle(kind: .outlined))
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(Theme.background.opacity(0.9))
        }
        .background { ThemeBackground() }
        .onAppear {
            withAnimation(reduceMotion || Motion.isStill ? nil : .easeInOut(duration: 1.4).delay(0.3)) { gateIsUp = true }
            withAnimation(reduceMotion || Motion.isStill ? nil : .easeOut(duration: 0.5).delay(1.6)) { flame = 1 }
        }
        .alert("\(missingApp?.name ?? "The app") isn't installed", isPresented: Binding(
            get: { missingApp != nil }, set: { if !$0 { missingApp = nil } })
        ) {} message: {
            Text("Your time is still unlocked.")
        }
    }

    private var whatHappensNext: String {
        if summary.testedKnownWords {
            return summary.missed.isEmpty ? "You still know all of these."
                : "\(summary.missed.count == 1 ? "The one" : "The \(summary.missed.count)") you missed will come up in your normal practice again. If it was only a slip, keep the word as known."
        }
        let known = summary.rightIDs.count { model.marks[$0]?.isKnown == true }
        var parts: [String] = []
        switch summary.missed.count {
        case 0: break
        case 1: parts.append("The one you missed is ready again in ten minutes.")
        default: parts.append("The \(summary.missed.count) you missed are ready again in ten minutes.")
        }
        if known > 0 { parts.append("\(known == 1 ? "1 word you got right is" : "\(known) words you got right are") now among the words you know.") }
        if summary.rightIDs.count > known || parts.isEmpty {
            parts.append("\(known > 0 ? "Anything else" : "What") you got right comes back after a day, then less and less often.")
        }
        return parts.joined(separator: " ")
    }

    /// Proud of at least half right, and sympathetic otherwise.
    private var cheeringHost: some View {
        SectionHostView(section: summary.section, mood: gateIsUp ? (summary.correct * 2 >= summary.total ? .happy : .sad) : .calm)
    }
}
