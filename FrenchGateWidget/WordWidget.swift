import AppIntents
import SwiftUI
import WidgetKit
import WordDeck

@main
struct FrenchGateWidgets: WidgetBundle {
    var body: some Widget {
        WordWidget()
        WideWordWidget()
        WideMeaningWidget()
    }
}

private let explanation = "Words you don't know well yet, with a new one every ten minutes. On the Lock Screen, tap to open the word. On the Home Screen, tap for the next, or tick it if you know it."

struct WordWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "WordWidget", provider: WordProvider()) { WordView(entry: $0, part: .all) }
            .configurationDisplayName("French words")
            .description(explanation)
            .supportedFamilies([.accessoryRectangular, .systemSmall, .systemMedium])
            .contentMarginsDisabled()
    }
}

// An iPhone gives a Lock Screen widget half a row at most, so the wide version is two widgets side by side.
struct WideWordWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "WideWordWidget", provider: WordProvider()) { WordView(entry: $0, part: .word) }
            .configurationDisplayName("Wide, part 1: the word")
            .description("Add this first, then part 2, to fill the whole row.")
            .supportedFamilies([.accessoryRectangular])
            .contentMarginsDisabled()
    }
}

struct WideMeaningWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "WideMeaningWidget", provider: WordProvider()) { WordView(entry: $0, part: .meaning) }
            .configurationDisplayName("Wide, part 2: the meaning")
            .description("Goes to the right of part 1. Both change together every ten minutes.")
            .supportedFamilies([.accessoryRectangular])
            .contentMarginsDisabled()
    }
}

/// A tap shows the next word. Only on the Home Screen: a locked iPhone ignores widget buttons.
struct TurnWordIntent: AppIntent {
    static let title: LocalizedStringResource = "Next Word"
    static let isDiscoverable = false

    func perform() async throws -> some IntentResult {
        if let store = WordDeckStore.shared {
            let now = Date()
            try store.save((store.turn ?? WordTurn(since: now)).tapped(at: now))
            // Any other size on the Home Screen turns too.
            WidgetCenter.shared.reloadTimelines(ofKind: "WordWidget")
        }
        return .result()
    }
}

/// Takes a word out of the widget. The app moves it to the known words when it next opens.
struct KnowWordIntent: AppIntent {
    static let title: LocalizedStringResource = "I Know This Word"
    static let isDiscoverable = false
    @Parameter(title: "Word") var id: String

    init() {}
    init(id: String) { self.id = id }

    func perform() async throws -> some IntentResult {
        if let store = WordDeckStore.shared {
            try store.markKnown(id, at: Date())
            // The Lock Screen drops it too.
            WidgetCenter.shared.reloadAllTimelines()
        }
        return .result()
    }
}

struct WordEntry: TimelineEntry {
    let date: Date
    /// `nil` until the app has been opened once.
    var card: WordDeck.Card?
    /// The mascot naps through every other word, so each change is easy to see.
    var isAwake = true
}

struct WordProvider: TimelineProvider {
    private static let example = WordDeck.Card(id: "", french: "le seuil", english: "threshold")

    func placeholder(in context: Context) -> WordEntry { WordEntry(date: .now, card: Self.example) }

    func getSnapshot(in context: Context, completion: @escaping (WordEntry) -> Void) {
        completion(context.isPreview ? WordEntry(date: .now, card: Self.example) : entries(1, context.family)[0])
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WordEntry>) -> Void) {
        // Twelve hours of words at a time, so the iPhone rarely needs to wake the widget.
        completion(Timeline(entries: entries(72, context.family), policy: .atEnd))
    }

    private func entries(_ count: Int, _ family: WidgetFamily) -> [WordEntry] {
        Theme.look = .saved(as: WordDeckStore.shared?.themeName)
        let now = Date()
        guard let store = WordDeckStore.shared, let deck = store.currentDeck else { return [WordEntry(date: now)] }
        let first = family == .accessoryRectangular
            ? WordTurn.byClock(at: now) : (store.turn ?? WordTurn(since: deck.made)).advanced(to: now)
        return (0..<count).map { step in
            let date = step == 0 ? now : first.since + Double(step) * WordTurn.interval
            let turn = first.advanced(to: date)
            return WordEntry(date: date, card: turn.card(in: deck), isAwake: turn.position.isMultiple(of: 2))
        }
    }
}

struct WordView: View {
    enum Part { case all, word, meaning }
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetContentMargins) private var margins
    let entry: WordEntry
    let part: Part

    var body: some View {
        Group {
            if let card = entry.card {
                if isSmall {
                    scene(card)
                        .padding(EdgeInsets(top: 4, leading: 10, bottom: 4, trailing: 6))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background { Plate() }
                        .accessibilityElement(children: .combine)
                        .widgetURL(WordLink.url(for: card.id))
                } else {
                    Button(intent: TurnWordIntent()) {
                        scene(card)
                            .padding(margins)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(card.french)
                    .accessibilityValue(card.english)
                    .accessibilityHint("Next word")
                    .overlay(alignment: .bottomLeading) { knowButton(card) }
                }
            } else {
                Text("Open French Gate once to get words.").font(.footnote)
            }
        }
        .containerBackground(for: .widget) {
            NightSky(moon: family == .systemMedium ? UnitPoint(x: 0.76, y: 0.46) : UnitPoint(x: 0.5, y: 0.71))
        }
    }

    private func knowButton(_ card: WordDeck.Card) -> some View {
        Button(intent: KnowWordIntent(id: card.id)) {
            Label("I know this", systemImage: "checkmark")
                .labelStyle(KnowLabelStyle(showsTitle: family == .systemMedium))
                .font(.system(size: 13, weight: .bold, design: Theme.look.body))
                .foregroundStyle(Theme.onAction)
                .frame(minWidth: 30, minHeight: 30)
                .padding(.horizontal, family == .systemMedium ? 10 : 0)
                .background(Theme.action, in: Capsule())
                // Easier to hit than it looks.
                .padding(12)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("I know this")
    }

    private var isSmall: Bool { family == .accessoryRectangular }

    @ViewBuilder private func scene(_ card: WordDeck.Card) -> some View {
        switch family {
        case .accessoryRectangular:
            HStack(spacing: 2) {
                switch part {
                case .word: french(card, sizes: [25, 20]).frame(maxWidth: .infinity)
                case .meaning: english(card, sizes: [19, 16]).frame(maxWidth: .infinity)
                case .all: content(card).frame(maxWidth: .infinity, alignment: .leading)
                }
                // Very long words need the whole width.
                if part == .meaning || (part == .all && card.french.count <= 18) {
                    WidgetMascot(isAwake: entry.isAwake, isTinted: true).frame(width: part == .all ? 54 : 64)
                }
            }
        case .systemMedium:
            HStack(spacing: 8) {
                content(card).frame(maxWidth: .infinity)
                WidgetMascot(isAwake: entry.isAwake).frame(width: 128)
            }
        default:
            VStack(spacing: 0) {
                content(card)
                Spacer(minLength: 2)
                WidgetMascot(isAwake: entry.isAwake).frame(height: 74)
            }
        }
    }

    /// The Lock Screen applies its own single tint, so colours are only for the Home Screen.
    private func content(_ card: WordDeck.Card) -> some View {
        VStack(alignment: isSmall ? .leading : .center, spacing: family == .systemMedium ? 8 : 2) {
            french(card, sizes: frenchSizes)
            english(card, sizes: isSmall ? [14, 12] : [17, 15, 13])
        }
        .multilineTextAlignment(isSmall ? .leading : .center)
    }

    private func french(_ card: WordDeck.Card, sizes: [CGFloat]) -> some View {
        FittingText(card.french, sizes: sizes) {
            isSmall ? .system(size: $0, weight: .bold, design: Theme.look.body) : Theme.word($0)
        }
        .foregroundStyle(isSmall ? .white : Theme.text)
        .widgetAccentable()
    }

    private func english(_ card: WordDeck.Card, sizes: [CGFloat]) -> some View {
        FittingText(card.english, sizes: sizes) {
            .system(size: $0, weight: isSmall ? .semibold : .regular, design: Theme.look.body)
        }
        .foregroundStyle(isSmall ? .white : Theme.action)
    }

    /// Few sizes on the Lock Screen, so that words look alike from one to the next.
    private var frenchSizes: [CGFloat] {
        switch family {
        case .accessoryRectangular: [18, 15]
        case .systemMedium: [28, 24, 20, 17]
        default: [21, 18, 15, 13]
        }
    }
}

private struct KnowLabelStyle: LabelStyle {
    let showsTitle: Bool

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.icon
            if showsTitle { configuration.title }
        }
    }
}

/// Blurs the wallpaper behind the words. The Lock Screen allows no colour or solid background:
/// black is drawn as a blur, and a little see-through it brightens the picture less.
private struct Plate: View {
    var body: some View { RoundedRectangle(cornerRadius: 14).fill(.black.opacity(0.75)) }
}

/// One line at the largest size that fits, or else two lines at the smallest, so a word never loses its end.
private struct FittingText: View {
    let text: String, sizes: [CGFloat], font: (CGFloat) -> Font

    init(_ text: String, sizes: [CGFloat], font: @escaping (CGFloat) -> Font) {
        (self.text, self.sizes, self.font) = (text, sizes, font)
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            ForEach(sizes, id: \.self) { Text(text).font(font($0)).lineLimit(1).fixedSize() }
            Text(text).font(font(sizes.last!)).lineLimit(2).minimumScaleFactor(0.7)
        }
    }
}

private struct WidgetMascot: View {
    let isAwake: Bool
    var isTinted = false

    var body: some View {
        let mascot = isTinted ? Theme.look.mascot.tinted : Theme.look.mascot
        Canvas { context, size in
            let side = min(size.width, size.height)
            context.translateBy(x: (size.width - side) / 2, y: size.height - side)
            context.scaleBy(x: side / 100, y: side / 100)
            if !isAwake {
                for (x, y, size) in mascot.snores {
                    context.draw(Text("z").font(.system(size: size, weight: .bold, design: .serif)).italic()
                        .foregroundStyle(isTinted ? .white.opacity(0.8) : Theme.look.isDark ? Theme.backgroundEnd : Theme.ink), at: CGPoint(x: x, y: y))
                }
            }
            mascot.drawSitting(context, wake: isAwake ? 1 : 0, show: isAwake ? 0.9 : 0)
        }
        // A new drawing fades in over the old one after a tap.
        .id(isAwake)
        .transition(.opacity)
        .accessibilityHidden(true)
    }
}

private struct NightSky: View {
    let moon: UnitPoint

    var body: some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(
                Gradient(colors: [Theme.background, Theme.backgroundEnd]), startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
            let r = size.height * (moon.y > 0.6 ? 0.29 : 0.36), middle = CGPoint(x: size.width * moon.x, y: size.height * moon.y)
            let disc = Path(ellipseIn: CGRect(x: middle.x - r, y: middle.y - r, width: 2 * r, height: 2 * r))
            // Ink on paper doesn't glow.
            if Theme.look.corners != .brushed {
                var halo = context
                halo.addFilter(.blur(radius: 12))
                halo.fill(disc, with: .color(Theme.action.opacity(0.35)))
            }
            context.fill(disc, with: .linearGradient(
                Gradient(colors: Theme.look.disc),
                startPoint: CGPoint(x: 0, y: middle.y - r), endPoint: CGPoint(x: 0, y: middle.y + r)))
            guard Theme.look.isDark else { return }
            for (x, y, s) in [(0.06, 0.12, 1.2), (0.20, 0.80, 0.9), (0.93, 0.10, 1.3), (0.36, 0.06, 0.8), (0.07, 0.55, 0.9), (0.94, 0.62, 0.9), (0.5, 0.92, 0.8)] {
                context.fill(Path(ellipseIn: CGRect(x: x * size.width, y: y * size.height, width: 2 * s, height: 2 * s)),
                             with: .color(Theme.text.opacity(0.75)))
            }
        }
    }
}
