import FrenchGateCore
import SwiftUI

/// How much was practised lately, on what, and how each level is going.
struct PracticeView: View {
    @Environment(AppModel.self) private var model
    @State private var report = PracticeReport()
    @State private var totals = AnswerTotals()
    @State private var days = 7
    @State private var chosenDay: Date?
    @State private var now = Date()

    var body: some View {
        let shown = report.days(days, now: now), total = report.total(days, now: now)
        ScrollView {
            VStack(spacing: 12) {
                Text("Your progress").font(Theme.hero).foregroundStyle(Theme.text).multilineTextAlignment(.center).accessibilityAddTraits(.isHeader)
                HStack(spacing: 8) {
                    ForEach([7, 30], id: \.self) { count in
                        ChoiceButton(text: "\(count) days", isChosen: count == days) {
                            days = count
                            chosenDay = nil
                        }
                    }
                }
                Overview(days: days, total: total, before: report.total(days, skipping: days, now: now))
                SectionLabel("Time per day").padding(.top, 12)
                DayChart(days: shown, chosen: $chosenDay)
                SectionLabel("Time per section").padding(.top, 12)
                SectionChart(total: total)
                if let advice = model.levelAdvice {
                    SectionLabel("Your next level").padding(.top, 12)
                    NextLevelPanel(advice: advice)
                }
                SectionLabel("How each level is going").padding(.top, 12)
                LevelTable(levels: model.levels, own: model.level)
                SectionLabel("Questions answered").padding(.top, 12)
                TotalsTable(totals: totals, own: model.level)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background { ThemeBackground() }
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            now = Date()
            report = model.practiceReport()
            totals = model.answerTotals()
        }
    }
}

private struct Overview: View {
    let days: Int
    let total: PracticeReport.Total
    let before: PracticeReport.Total

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Practised in the last \(days) days" + (total.isEstimated ? ", roughly" : "")).font(Theme.caption).foregroundStyle(Theme.muted)
                Text(PracticeReport.text(total.time))
                    .font(Theme.hero).foregroundStyle(Theme.text).lineLimit(1).minimumScaleFactor(0.6)
                    .accessibilityIdentifier("practice-time")
                if let comparison = PracticeReport.comparison(total.time, before: before.time, days: days) {
                    Text(comparison).font(Theme.caption).foregroundStyle(Theme.muted)
                }
            }
            HStack(alignment: .top, spacing: 10) {
                figure("\(total.exercises)", total.exercises == 1 ? "exercise" : "exercises", before.exercises > 0 ? "\(before.exercises)" : nil)
                figure("\(total.questions)", total.questions == 1 ? "question" : "questions", before.questions > 0 ? "\(before.questions)" : nil)
                figure(total.percentRight.map { "\($0)%" } ?? "–", "right first time", before.percentRight.map { "\($0)%" })
            }
            if total.isEstimated || before.isEstimated {
                Text("Time from before version 1.3.0 is estimated from when you answered.").font(Theme.caption).foregroundStyle(Theme.muted)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel()
    }

    private func figure(_ value: String, _ name: String, _ before: String?) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value).font(Theme.title).foregroundStyle(Theme.text)
            Text(name).font(Theme.caption).foregroundStyle(Theme.muted)
            if let before { Text("before: \(before)").font(Theme.caption).foregroundStyle(Theme.muted) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

private struct DayChart: View {
    let days: [PracticeReport.Day]
    @Binding var chosen: Date?
    private let height = 120.0, axis = 28.0

    var body: some View {
        let longest = days.map(\.total.time).max() ?? 0, step = PracticeReport.chartStep(longest: longest)
        let top = max(longest / 60, Double(step * 2))
        VStack(alignment: .leading, spacing: 8) {
            Text("Minutes").font(Theme.caption).foregroundStyle(Theme.muted).accessibilityHidden(true)
            ZStack(alignment: .topLeading) {
                ForEach([0, step, step * 2], id: \.self) { minutes in
                    HStack(spacing: 6) {
                        Text("\(minutes)").font(Theme.caption).foregroundStyle(Theme.muted).lineLimit(1).minimumScaleFactor(0.6).frame(width: axis - 6, alignment: .leading)
                        Rectangle().fill(Theme.text.opacity(0.16)).frame(height: 1)
                    }
                    .frame(height: 16)
                    .offset(y: height * (1 - Double(minutes) / top) - 8)
                    .accessibilityHidden(true)
                }
                HStack(alignment: .bottom, spacing: 0) {
                    ForEach(days) { day in
                        Button { chosen = chosen == day.id ? nil : day.id } label: { bar(day, height: height * day.total.time / 60 / top) }
                            .buttonStyle(.plain)
                            .accessibilityLabel(day.date.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                            .accessibilityValue(PracticeReport.text(day.total.time))
                            .accessibilityIdentifier("day")
                    }
                }
                .padding(.leading, axis)
            }
            Text(details)
                .font(Theme.caption).foregroundStyle(Theme.muted)
                .lineLimit(2...4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("day-details")
        }
        .panel()
    }

    private func bar(_ day: PracticeReport.Day, height bar: Double) -> some View {
        let isLast = day.id == days.last?.id, index = days.firstIndex { $0.id == day.id } ?? 0
        return VStack(spacing: 6) {
            UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4)
                .fill(Theme.accent.opacity(chosen == nil || chosen == day.id ? 1 : 0.4))
                .frame(maxWidth: 22)
                .padding(.horizontal, 1)
                // The shortest time still shows.
                .frame(height: day.total.time > 0 ? max(bar, 2) : 0)
                .frame(height: height, alignment: .bottom)
            // A month has room for one label a week.
            Text(days.count <= 7 ? day.date.formatted(.dateTime.weekday(.abbreviated)) : day.date.formatted(.dateTime.day()))
                .font(isLast ? Theme.caption.bold() : Theme.caption).foregroundStyle(isLast ? Theme.text : Theme.muted)
                .lineLimit(1).fixedSize()
                .frame(width: 0)
                .opacity(days.count <= 7 || (days.count - 1 - index).isMultiple(of: 7) ? 1 : 0)
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }

    private var details: String {
        guard let day = days.first(where: { $0.id == chosen }) else { return "Tap a day to see more." }
        let total = day.total, name = day.date.formatted(.dateTime.weekday(.wide).day().month(.wide))
        guard total.time > 0 || total.questions > 0 || total.sorting > 0 else { return "\(name): no practice." }
        var parts = [(total.isEstimated ? "about " : "") + PracticeReport.text(total.time)]
        if total.exercises > 0 { parts.append(total.exercises == 1 ? "1 exercise" : "\(total.exercises) exercises") }
        if let percent = total.percentRight { parts.append("\(percent)% right first time") }
        let sections = total.seconds.sorted { ($0.value, $1.key.rawValue) > ($1.value, $0.key.rawValue) }.prefix(3).map { "\($0.key.title) \(PracticeReport.text($0.value))" }
        return "\(name): \(parts.joined(separator: ", "))." + (sections.isEmpty ? "" : " \(sections.joined(separator: ", ")).")
    }
}

private struct SectionChart: View {
    let total: PracticeReport.Total

    var body: some View {
        // Every section is there, so that a neglected one shows. Mixed exercises count for the sections of their questions.
        let rows = (FrenchGateCore.Section.withContent + (total.seconds[.mixed] == nil ? [] : [.mixed])).map { ($0, total.seconds[$0] ?? 0) }.sorted { $0.1 > $1.1 }
        let longest = max(rows[0].1, 1)
        Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 10) {
            ForEach(rows, id: \.0) { section, time in
                GridRow {
                    Text(section.shortTitle).font(Theme.body).foregroundStyle(Theme.text)
                    GeometryReader { space in
                        UnevenRoundedRectangle(bottomTrailingRadius: 4, topTrailingRadius: 4).fill(Theme.accent)
                            .frame(width: time > 0 ? max(space.size.width * time / longest, 2) : 0, height: 12)
                            .frame(maxHeight: .infinity)
                    }
                    Text(PracticeReport.text(time)).font(Theme.caption).foregroundStyle(Theme.text).gridColumnAlignment(.trailing).fixedSize()
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(section.title)
                .accessibilityValue(PracticeReport.text(time))
            }
            if total.sorting > 0 {
                Rectangle().fill(Theme.text.opacity(0.16)).frame(height: 1).gridCellUnsizedAxes(.horizontal)
                GridRow {
                    Text("Sorting").font(Theme.body).foregroundStyle(Theme.text)
                    Text("not in the total").font(Theme.caption).foregroundStyle(Theme.muted).lineLimit(1)
                    Text(PracticeReport.text(total.sorting)).font(Theme.caption).foregroundStyle(Theme.text).fixedSize()
                }
                .accessibilityElement(children: .combine)
            }
        }
        .panel()
    }
}

/// Whether it is time to move up, and what is still missing if not.
struct NextLevelPanel: View {
    @Environment(AppModel.self) private var model
    let advice: LevelAdvice
    /// On the home screen, where it comes up by itself.
    var canPostpone = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text(advice.title).font(Theme.heading).foregroundStyle(Theme.text)
                Text(advice.text).font(Theme.body).foregroundStyle(Theme.text)
                if advice.isReady {
                    Text(note).font(Theme.caption).foregroundStyle(Theme.muted)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("next-level")
            if advice.isReady {
                Button("Move up to \(advice.next.name)") { model.level = advice.next }.buttonStyle(GateButtonStyle())
                if canPostpone { Button("Not yet") { model.postponeNextLevel() }.buttonStyle(GateButtonStyle(kind: .outlined)) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel()
    }

    private var note: String {
        let few = advice.hardlyPractised.map(\.title)
        return (few.isEmpty ? "" : "You have hardly practised this at \(advice.level.name): \(few.joined(separator: ", ")). ")
            + "Easier questions keep coming back after you move up, and you can always go back."
    }
}

private struct LevelNames: View {
    let own: Level

    var body: some View {
        GridRow {
            Text("").accessibilityHidden(true)
            ForEach(Catalog.levels) { level in
                Text(level.name).font(Theme.heading).foregroundStyle(Theme.text)
                    .overlay(alignment: .bottom) { if level == own { Rectangle().fill(Theme.accent).frame(height: 3).offset(y: 2) } }
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.bottom, 4)
        .accessibilityHidden(true)
    }
}

private struct TotalsTable: View {
    let totals: AnswerTotals
    let own: Level

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("How many you got right, out of all you ever answered. A question counts each time it comes up, but only your first try.")
                .font(Theme.caption).foregroundStyle(Theme.muted)
            Grid(alignment: .leading, horizontalSpacing: 3, verticalSpacing: 8) {
                LevelNames(own: own)
                ForEach(FrenchGateCore.Section.withContent) { row($0.shortTitle, $0) }
                Rectangle().fill(Theme.text.opacity(0.16)).frame(height: 1).gridCellUnsizedAxes(.horizontal)
                row("All", nil)
            }
        }
        .panel()
    }

    private func row(_ name: String, _ section: FrenchGateCore.Section?) -> some View {
        let counts = Catalog.levels.map { ($0, totals.count(section, $0)) }
        let spoken = counts.filter { $0.1.all > 0 }.map { "\($0.name) \($1.right) right of \($1.all)" }
        return GridRow {
            Text(name).font(Theme.body).foregroundStyle(Theme.text).fixedSize().padding(.trailing, 6)
            ForEach(counts, id: \.0) { _, count in
                VStack(spacing: 0) {
                    if count.all > 0 {
                        Text("\(count.right)").font(Theme.caption.bold()).foregroundStyle(Theme.text)
                        Text("of \(count.all)").font(Theme.caption).foregroundStyle(Theme.muted)
                    } else {
                        Text("–").font(Theme.caption).foregroundStyle(Theme.muted)
                    }
                }
                .lineLimit(1).minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(section?.title ?? "All sections")
        .accessibilityValue(spoken.isEmpty ? "none yet" : spoken.joined(separator: ", "))
        .accessibilityIdentifier("totals-\(section?.rawValue ?? "all")")
    }
}

private struct LevelTable: View {
    let levels: LevelReport
    let own: Level
    @State private var chosen: FrenchGateCore.Section?
    @Environment(\.self) private var environment

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("How many in 100 you get right the first time. Your level is underlined.").font(Theme.caption).foregroundStyle(Theme.muted)
            Grid(alignment: .leading, horizontalSpacing: 3, verticalSpacing: 3) {
                LevelNames(own: own)
                ForEach(FrenchGateCore.Section.withContent) { section in
                    GridRow {
                        Text(section.shortTitle).font(Theme.body).foregroundStyle(Theme.text).fixedSize().padding(.trailing, 6)
                        ForEach(Catalog.levels) { cell(levels.percentRight(section, $0)) }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { chosen = chosen == section ? nil : section }
                    .accessibilityElement(children: .ignore)
                    .accessibilityAddTraits(.isButton)
                    .accessibilityLabel(section.title)
                    .accessibilityValue(spoken(section))
                    .accessibilityIdentifier("levels-\(section.rawValue)")
                }
            }
            Text(chosen.map { "\($0.title): new questions are now \(levels.mix($0, around: own))." }
                 ?? "Tap a section to see which mix of levels it gives you. A dash means too few answers yet.")
                .font(Theme.caption).foregroundStyle(Theme.muted)
                .lineLimit(2...4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("mix")
        }
        .panel()
    }

    private func spoken(_ section: FrenchGateCore.Section) -> String {
        let parts = Catalog.levels.compactMap { level in levels.percentRight(section, level).map { "\(level.name) \($0) percent" } }
        return parts.isEmpty ? "too few answers" : parts.joined(separator: ", ")
    }

    @ViewBuilder private func cell(_ percent: Int?) -> some View {
        if let percent {
            // Half right or less is the palest.
            let strength = 0.1 + 0.8 * max(0, Double(percent - 50) / 50)
            Text("\(percent)").font(Theme.caption.bold()).foregroundStyle(ink(on: strength))
                .frame(maxWidth: .infinity, minHeight: 30)
                .background(Theme.accent.opacity(strength), in: RoundedRectangle(cornerRadius: 3))
        } else {
            Text("–").font(Theme.caption).foregroundStyle(Theme.muted).frame(maxWidth: .infinity, minHeight: 30)
        }
    }

    /// Whichever of the two text colours stands out more.
    private func ink(on strength: Double) -> Color {
        let panel = Theme.panel.resolve(in: environment), accent = Theme.accent.resolve(in: environment), share = Float(strength)
        let ground = Color.Resolved(red: panel.red + (accent.red - panel.red) * share, green: panel.green + (accent.green - panel.green) * share,
                                    blue: panel.blue + (accent.blue - panel.blue) * share).luminance
        let contrast = { (color: Color) in
            let own = color.resolve(in: environment).luminance
            return (max(own, ground) + 0.05) / (min(own, ground) + 0.05)
        }
        return contrast(Theme.onAction) > contrast(Theme.text) ? Theme.onAction : Theme.text
    }
}

private extension Color.Resolved {
    /// How bright it looks, from 0 to 1.
    var luminance: Float { 0.2126 * linearRed + 0.7152 * linearGreen + 0.0722 * linearBlue }
}

private extension FrenchGateCore.Section {
    /// Fits beside a chart.
    var shortTitle: String { self == .cognates ? "Cognates" : title }
}
