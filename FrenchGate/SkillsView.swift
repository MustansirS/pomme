import FrenchGateCore
import SwiftUI

/// What the user knows well and what needs work.
struct SkillsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let skills = model.skills
        ScrollView {
            VStack(spacing: 12) {
                Text("Your skills").font(Theme.hero).foregroundStyle(Theme.text).accessibilityAddTraits(.isHeader)
                if skills.skills(.weak).isEmpty {
                    SittingMascot(wake: 0).frame(height: 150).padding(.top, -40)
                    Text("No weak spots found yet. A skill is judged after five answers.")
                        .font(Theme.body)
                        .foregroundStyle(Theme.muted)
                        .multilineTextAlignment(.center)
                } else {
                    Button("Practise my weak spots") { model.startSession(.weakSpots) }
                        .buttonStyle(GateButtonStyle())
                }
                group("Needs work", skills.skills(.weak), Theme.bad)
                group("Getting there", skills.skills(.learning), Theme.accent)
                group("Strong", skills.skills(.strong).reversed(), Theme.good)
                group("Too early to tell", skills.skills(.unknown), Theme.muted)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background { ThemeBackground() }
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder private func group(_ title: String, _ scores: [SkillScore], _ color: Color) -> some View {
        if !scores.isEmpty {
            SectionLabel(title).padding(.top, 12)
            ForEach(scores) { SkillRow(score: $0, color: color) }
        }
    }
}

private struct SkillRow: View {
    let score: SkillScore
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(score.skill).font(Theme.body).foregroundStyle(Theme.text)
                Spacer(minLength: 8)
                Text(score.answers == 1 ? "1 answer" : "\(score.answers) answers")
                    .font(Theme.caption).foregroundStyle(Theme.muted)
            }
            if score.standing != .unknown {
                GeometryReader { space in
                    Capsule().fill(Theme.line.opacity(0.25))
                        .overlay(alignment: .leading) { Capsule().fill(color).frame(width: space.size.width * score.score) }
                }
                .frame(height: 6)
            }
        }
        .panel()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(score.skill)
        .accessibilityValue(score.standing == .unknown ? "too few answers to judge" : score.score.formatted(.percent.precision(.fractionLength(0))))
    }
}
