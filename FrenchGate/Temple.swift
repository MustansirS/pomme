import SwiftUI

/// The Parthenon below Mount Olympus. Its bronze doors are shut at `openness` 0 and slid aside at 1.
struct TempleView: View, Animatable {
    var openness: Double

    nonisolated var animatableData: Double {
        get { openness }
        set { openness = newValue }
    }

    init(openness: Double) { self.openness = openness }

    // Drawn like the castle: 150 units tall, centred on x = 0.
    var body: some View {
        let _ = Theme.look
        Canvas { context, size in
            let scale = size.height / 150
            context.translateBy(x: size.width / 2, y: 0)
            context.scaleBy(x: scale, y: scale)
            let halfWidth = size.width / scale / 2
            drawSun(context)
            drawSea(context, halfWidth: halfWidth)
            PictureArt.draw("olympus", context, in: CGRect(x: -100, y: 1, width: 200, height: 142))
            drawGround(context, halfWidth: halfWidth)
            drawDoors(context)
            PictureArt.draw("parthenon", context, in: CGRect(x: -62, y: 40, width: 124, height: 100))
            for side in [-1.0, 1] {
                var tree = context
                tree.scaleBy(x: side, y: 1)
                PictureArt.draw("olive-tree", tree, in: CGRect(x: 66, y: 84, width: 66, height: 62))
            }
        }
        .accessibilityHidden(true)
    }

    private func drawSun(_ context: GraphicsContext) {
        let sun = Path(ellipseIn: CGRect(x: 52, y: 8, width: 34, height: 34))
        var halo = context
        halo.addFilter(.blur(radius: 9))
        halo.fill(sun, with: .color(Theme.look.disc[1].opacity(0.7)))
        context.fill(sun, with: .linearGradient(Gradient(colors: Theme.look.disc), startPoint: CGPoint(x: 0, y: 8), endPoint: CGPoint(x: 0, y: 42)))
    }

    private func drawSea(_ context: GraphicsContext, halfWidth: Double) {
        context.fill(Path(CGRect(x: -halfWidth, y: 112, width: 2 * halfWidth, height: 30)), with: .linearGradient(
            Gradient(colors: [Color(red: 0.55, green: 0.78, blue: 0.86), Color(red: 0.24, green: 0.56, blue: 0.72)]),
            startPoint: CGPoint(x: 0, y: 112), endPoint: CGPoint(x: 0, y: 140)))
        var random = Seeded(state: 9)
        for _ in 0..<34 {
            let x = random.next(-halfWidth, halfWidth), y = random.next(114, 134), w = random.next(4, 12)
            var wave = Path()
            wave.move(to: CGPoint(x: x, y: y))
            wave.addQuadCurve(to: CGPoint(x: x + w, y: y), control: CGPoint(x: x + w / 2, y: y - 1.6))
            context.stroke(wave, with: .color(.white.opacity(0.55)), style: StrokeStyle(lineWidth: 0.8, lineCap: .round))
        }
    }

    private func drawGround(_ context: GraphicsContext, halfWidth: Double) {
        let ground = Path { p in
            p.move(to: CGPoint(x: -halfWidth, y: 150))
            p.addLine(to: CGPoint(x: -halfWidth, y: 141))
            p.addCurve(to: CGPoint(x: halfWidth, y: 141), control1: CGPoint(x: -halfWidth * 0.5, y: 123), control2: CGPoint(x: halfWidth * 0.5, y: 123))
            p.addLine(to: CGPoint(x: halfWidth, y: 150))
            p.closeSubpath()
        }
        context.fill(ground, with: .linearGradient(
            Gradient(colors: [Color(red: 0.76, green: 0.77, blue: 0.52), Color(red: 0.60, green: 0.64, blue: 0.40)]),
            startPoint: CGPoint(x: 0, y: 126), endPoint: CGPoint(x: 0, y: 150)))
    }

    /// Seen between the middle columns, so they are painted before the temple.
    private func drawDoors(_ context: GraphicsContext) {
        let hall = CGRect(x: -26, y: 72, width: 52, height: 58), open = min(max(openness, 0), 1)
        context.fill(Path(hall), with: .color(Theme.ink))
        var light = context
        light.opacity = open
        light.fill(Path(hall), with: .linearGradient(
            Gradient(colors: [Color(red: 1.0, green: 0.76, blue: 0.36), Color(red: 1.0, green: 0.94, blue: 0.74)]),
            startPoint: CGPoint(x: 0, y: hall.minY), endPoint: CGPoint(x: 0, y: hall.maxY)))
        var inside = context
        inside.clip(to: Path(hall))
        for side in [-1.0, 1] {
            var door = inside
            door.scaleBy(x: side, y: 1)
            door.translateBy(x: 26 * open, y: 0)
            door.fill(Path(CGRect(x: 0, y: hall.minY, width: 26, height: hall.height)), with: .linearGradient(
                Gradient(colors: [Color(red: 0.52, green: 0.33, blue: 0.16), Color(red: 0.36, green: 0.21, blue: 0.11)]),
                startPoint: CGPoint(x: 0, y: hall.minY), endPoint: CGPoint(x: 0, y: hall.maxY)))
            var studs = Path()
            for y in stride(from: hall.minY + 6, to: hall.maxY, by: 8) {
                for x in [3.0, 7, 15, 21] { studs.addEllipse(in: CGRect(x: x - 0.9, y: y - 0.9, width: 1.8, height: 1.8)) }
            }
            door.fill(studs, with: .color(Color(red: 0.92, green: 0.72, blue: 0.36)))
            door.stroke(Path { $0.move(to: CGPoint(x: 0, y: hall.minY)); $0.addLine(to: CGPoint(x: 0, y: hall.maxY)) }, with: .color(Theme.ink), lineWidth: 0.9)
        }
    }
}
