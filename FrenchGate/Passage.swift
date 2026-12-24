import SwiftUI

/// A passage with a roller shutter, under a red sun. The shutter is down at `openness` 0 and rolled up at 1.
struct PassageView: View, Animatable {
    var openness: Double

    nonisolated var animatableData: Double {
        get { openness }
        set { openness = newValue }
    }

    init(openness: Double) { self.openness = openness }

    private static let ink = InkBrush.ink, paper = InkBrush.paper, hot = InkBrush.hot, sunny = InkBrush.sunny
    private static let door = CGRect(x: -20, y: 72, width: 40, height: 60)

    // Drawn like the castle: 150 units tall, centred on x = 0, with the ground at y = 132.
    var body: some View {
        let _ = Theme.look
        Canvas { context, size in
            let scale = size.height / 150
            context.translateBy(x: size.width / 2, y: 0)
            context.scaleBy(x: scale, y: scale)
            let halfWidth = size.width / scale / 2
            drawSky(context, halfWidth: halfWidth)
            drawBuilding(context)
            drawDoor(context)
            drawStreet(context, halfWidth: halfWidth)
        }
        .accessibilityHidden(true)
    }

    private func drawSky(_ context: GraphicsContext, halfWidth: Double) {
        context.fill(Path(ellipseIn: CGRect(x: -52, y: 6, width: 104, height: 104)), with: .color(Self.hot))
        for (y, from, to, width) in [(74.0, -52.0, -18.0, 1.6), (81, 8, 47, 2.2), (88, -43, -4, 2.6), (66, 30, 52, 1.2)] {
            context.fill(InkBrush.line(from, y, to, y, width: width, seed: Int(y)), with: .color(Self.paper))
        }
        var random = Seeded(state: 9)
        let blocks: [(x: Double, width: Double, top: Double)] = [
            (-halfWidth - 2, 20, 78), (-halfWidth + 17, 13, 58), (-halfWidth + 29, 17, 88), (-52, 11, 70), (41, 13, 64), (53, 18, 86), (halfWidth - 31, 14, 52), (halfWidth - 18, 24, 76)]
        for (i, block) in blocks.enumerated() {
            context.fill(Path(CGRect(x: block.x, y: block.top, width: block.width, height: 134 - block.top)), with: .color(Self.ink))
            for y in stride(from: block.top + 5, to: 120, by: 6) {
                for x in stride(from: block.x + 3, to: block.x + block.width - 3, by: 4) where random.next(0, 1) > 0.55 {
                    context.fill(Path(CGRect(x: x, y: y, width: 1.7, height: 2.4)), with: .color(Self.paper))
                }
            }
            guard i % 3 != 0 else { continue }
            // An aerial on the roof.
            let mast = block.x + block.width * 0.3
            for (x1, y1, x2, y2, width) in [(0.0, 0.0, 0.0, -12.0, 0.9), (-3, -8, 3, -8, 0.7), (-2, -10.5, 2, -10.5, 0.6)] {
                context.fill(InkBrush.line(mast + x1, block.top + y1, mast + x2, block.top + y2, width: width, seed: 60 + i), with: .color(Self.ink))
            }
        }
        for (from, to, low) in [(CGPoint(x: -halfWidth, y: 44), CGPoint(x: -27, y: 58), 66.0), (CGPoint(x: 27, y: 58), CGPoint(x: halfWidth, y: 38), 68), (CGPoint(x: -halfWidth, y: 50), CGPoint(x: -27, y: 60), 74)] {
            context.stroke(Path { p in
                p.move(to: from)
                p.addQuadCurve(to: to, control: CGPoint(x: (from.x + to.x) / 2, y: low))
            }, with: .color(Self.ink), lineWidth: 0.7)
        }
    }

    private func drawBuilding(_ context: GraphicsContext) {
        func box(_ box: CGRect, _ fill: Color, width: Double, seed: Int) {
            context.fill(Path(box), with: .color(fill))
            context.fill(InkBrush.box(box, width: width, seed: seed), with: .color(Self.ink))
        }
        box(CGRect(x: -31, y: 62, width: 62, height: 72), Self.paper, width: 2, seed: 21)
        context.fill(Path(CGRect(x: -31, y: 62, width: 5, height: 72)), with: .color(Self.ink))
        for i in 0..<9 {
            let y = 72 + Double(i) * 7
            context.fill(InkBrush.line(26, y, 30, y - 3, width: 0.6, seed: 300 + i), with: .color(Self.ink))
        }
        box(CGRect(x: -35, y: 57, width: 70, height: 7), Self.ink, width: 1.4, seed: 31)
        box(CGRect(x: -20, y: 44, width: 40, height: 13), Self.ink, width: 1.4, seed: 41)
        context.fill(Path(ellipseIn: CGRect(x: -17, y: 47.3, width: 6.4, height: 6.4)), with: .color(Self.hot))
        context.stroke(Self.sign, with: .color(Self.paper), style: StrokeStyle(lineWidth: 1, lineCap: .round, lineJoin: .round))
    }

    /// The word PASSAGE, each letter in a box of 3 × 5.
    private static let sign: Path = {
        let letters: [Character: [[(Double, Double)]]] = [
            "P": [[(0, 5), (0, 0), (2.5, 0), (3, 0.6), (3, 2), (2.5, 2.6), (0, 2.6)]],
            "A": [[(0, 5), (1.5, 0), (3, 5)], [(0.7, 3.4), (2.3, 3.4)]],
            "S": [[(3, 0.5), (2.4, 0), (0.6, 0), (0, 0.6), (0, 1.8), (0.6, 2.4), (2.4, 2.6), (3, 3.2), (3, 4.4), (2.4, 5), (0.6, 5), (0, 4.5)]],
            "G": [[(3, 0.6), (2.4, 0), (0.6, 0), (0, 0.7), (0, 4.3), (0.6, 5), (2.4, 5), (3, 4.3), (3, 2.8), (1.8, 2.8)]],
            "E": [[(3, 0), (0, 0), (0, 5), (3, 5)], [(0, 2.5), (2.3, 2.5)]],
        ]
        return Path { p in
            for (i, letter) in "PASSAGE".enumerated() {
                for stroke in letters[letter]! { p.addLines(stroke.map { CGPoint(x: -8 + Double(i) * 3.75 + $0.0 * 0.86, y: 48.2 + $0.1 * 0.92) }) }
            }
        }
    }()

    private func drawDoor(_ context: GraphicsContext) {
        let door = Path(Self.door)
        context.fill(door, with: .color(Self.sunny))
        func line(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double, _ width: Double, _ seed: Int) {
            context.fill(InkBrush.line(x1, y1, x2, y2, width: width, seed: seed), with: .color(Self.ink))
        }
        // Steps down a lit corridor.
        for i in 0..<6 {
            let y = 131 - Double(i) * (4.6 - Double(i) * 0.35), x = 19 - Double(i) * 2.2
            line(-x, y, x, y, 1.5 - Double(i) * 0.15, 900 + i)
        }
        for side in [-1.0, 1] {
            line(side * 20, 131, side * 7.5, 112, 1.1, 950)
            line(side * 7.5, 112, side * 7.5, 92, 1.1, 960)
        }
        line(-7.5, 92, 7.5, 92, 1.1, 970)

        var shutter = context
        shutter.clip(to: door)
        let edge = 132 - 50 * openness
        shutter.fill(Path(CGRect(x: -20, y: 72, width: 40, height: edge - 72)), with: .color(.white))
        for (i, y) in stride(from: edge - 5, to: 72, by: -4.6).enumerated() {
            shutter.fill(InkBrush.line(-20, y, 20, y, width: 0.75, seed: 500 + i), with: .color(Self.ink))
        }
        shutter.fill(InkBrush.line(-20, edge - 1, 20, edge - 1, width: 2.4, seed: 77), with: .color(Self.ink))
        // A painted cross, which rolls up with the shutter.
        let up = 50 * openness
        for (y1, y2) in [(88.0, 101.0), (101, 88)] { shutter.fill(InkBrush.line(-6.5, y1 - up, 6.5, y2 - up, width: 2.6, seed: 88), with: .color(Self.hot)) }

        context.fill(InkBrush.box(Self.door, width: 1.8, seed: 61), with: .color(Self.ink))
        let roll = CGRect(x: -22, y: 69, width: 44, height: 5)
        context.fill(Path(roll), with: .color(Self.paper))
        context.fill(InkBrush.box(roll, width: 1.4, seed: 71), with: .color(Self.ink))
    }

    private func drawStreet(_ context: GraphicsContext, halfWidth: Double) {
        context.fill(InkBrush.line(-halfWidth - 2, 133, halfWidth + 2, 133, width: 2.2, seed: 91), with: .color(Self.ink))
        var random = Seeded(state: 23)
        for i in 0..<16 {
            let x = random.next(-halfWidth, halfWidth), y = random.next(137, 147), length = random.next(4, 16), width = random.next(0.4, 1)
            context.fill(InkBrush.line(x, y, x + length, y, width: width, seed: 700 + i), with: .color(Self.ink))
        }
    }
}
