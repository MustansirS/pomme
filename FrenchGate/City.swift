import SwiftUI

/// The neon city. Like the castle, its gate is lowered at `openness` 0 and open at 1.
struct CityView: View, Animatable {
    var openness: Double

    nonisolated var animatableData: Double {
        get { openness }
        set { openness = newValue }
    }

    init(openness: Double) { self.openness = openness }

    private static let pink = Color(red: 1.0, green: 0.24, blue: 0.66), cyan = Color(red: 0.15, green: 0.93, blue: 0.95)
    private static let yellow = Color(red: 1.0, green: 0.85, blue: 0.35), dark = Color(red: 0.06, green: 0.03, blue: 0.13)

    // Drawn like the castle: 150 units tall, centred on x = 0, with the ground at y = 132.
    var body: some View {
        let _ = Theme.look
        Canvas { context, size in
            let scale = size.height / 150
            context.translateBy(x: size.width / 2, y: 0)
            context.scaleBy(x: scale, y: scale)
            let halfWidth = size.width / scale / 2
            drawSun(context, halfWidth: halfWidth)
            drawSkyline(context, halfWidth: halfWidth)
            for side in [-1.0, 1] { drawTower(context, side: side) }
            drawGround(context, halfWidth: halfWidth)
            drawGate(context)
        }
        .accessibilityHidden(true)
    }

    private func glow(_ context: GraphicsContext, _ path: Path, _ color: Color, _ width: Double = 1.1) {
        var haze = context
        haze.addFilter(.blur(radius: 2.4))
        haze.stroke(path, with: .color(color.opacity(0.8)), lineWidth: width * 2.2)
        context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    private func drawSun(_ context: GraphicsContext, halfWidth: Double) {
        var random = Seeded(state: 5)
        for _ in 0..<26 {
            let x = random.next(-halfWidth, halfWidth), y = random.next(4, 70), r = random.next(0.3, 0.8)
            guard hypot(x, y - 58) > 50 else { continue }
            context.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)), with: .color(Theme.text.opacity(0.7)))
        }
        let sun = Path(ellipseIn: CGRect(x: -46, y: 12, width: 92, height: 92))
        var halo = context
        halo.addFilter(.blur(radius: 10))
        halo.fill(sun, with: .color(Self.pink.opacity(0.5)))
        // Bands are cut out of the lower half, wider towards the bottom.
        var bands = Path()
        var y = 12.0
        for (light, gap) in [(40.0, 1.4), (8, 2), (7, 2.8), (6, 3.6), (5, 4.4), (4, 5)] {
            bands.addRect(CGRect(x: -50, y: y, width: 100, height: light))
            y += light + gap
        }
        var face = context
        face.clip(to: bands)
        face.fill(sun, with: .linearGradient(Gradient(colors: [Self.yellow, Self.pink, Color(red: 0.55, green: 0.10, blue: 0.70)]),
                                             startPoint: CGPoint(x: 0, y: 12), endPoint: CGPoint(x: 0, y: 104)))
    }

    private func drawSkyline(_ context: GraphicsContext, halfWidth: Double) {
        for (row, color) in [Color(red: 0.24, green: 0.12, blue: 0.42), Color(red: 0.13, green: 0.07, blue: 0.27)].enumerated() {
            var random = Seeded(state: UInt64(40 + row * 7)), x = -halfWidth - 4
            while x < halfWidth {
                let width = random.next(9, 17), edge = min(abs(x + width / 2) / halfWidth, 1)
                // Lower in the middle, so that the sun shows.
                let top = 96 - Double(1 - row) * 14 - edge * random.next(8, 40)
                context.fill(Path(CGRect(x: x, y: top, width: width + 0.5, height: 136 - top)), with: .color(color))
                for wx in stride(from: x + 2, to: x + width - 2, by: 3) {
                    for wy in stride(from: top + 4, to: 126, by: 4.5) where random.next(0, 1) < 0.34 {
                        let lamp = [Self.cyan, Self.pink, Self.yellow][Int(random.next(0, 2.99))]
                        context.fill(Path(CGRect(x: wx, y: wy, width: 1.4, height: 2)), with: .color(lamp.opacity(0.35 + 0.4 * Double(row))))
                    }
                }
                x += width
            }
        }
    }

    private func drawTower(_ context: GraphicsContext, side: Double) {
        var c = context
        c.scaleBy(x: side, y: 1)
        let tower = Path { $0.addLines([CGPoint(x: 27, y: 134), CGPoint(x: 27, y: 58), CGPoint(x: 34, y: 48), CGPoint(x: 47, y: 48), CGPoint(x: 47, y: 134)]) }
        c.fill(tower, with: .linearGradient(Gradient(colors: [Color(red: 0.22, green: 0.14, blue: 0.46), Self.dark]),
                                            startPoint: CGPoint(x: 0, y: 48), endPoint: CGPoint(x: 0, y: 134)))
        for y in stride(from: 64.0, to: 122, by: 7) {
            c.fill(Path(CGRect(x: 40, y: y, width: 4, height: 2.4)), with: .color((Int(y) % 3 == 0 ? Self.yellow : Self.cyan).opacity(0.75)))
        }
        glow(c, tower, side < 0 ? Self.cyan : Self.pink)
        // A sign up the side, and a mast with a warning light.
        let sign = Path(CGRect(x: 30.5, y: 66, width: 6, height: 34))
        glow(c, sign, side < 0 ? Self.pink : Self.cyan, 0.9)
        for y in stride(from: 70.0, to: 98, by: 6) {
            glow(c, Path { $0.addLines([CGPoint(x: 32, y: y), CGPoint(x: 35, y: y + (Int(y) % 4 == 0 ? 3 : 0))]) }, side < 0 ? Self.pink : Self.cyan, 0.8)
        }
        c.stroke(Path { $0.addLines([CGPoint(x: 40.5, y: 48), CGPoint(x: 40.5, y: 30)]) }, with: .color(Theme.muted), lineWidth: 0.9)
        c.fill(Path(ellipseIn: CGRect(x: 39, y: 27.5, width: 3, height: 3)), with: .color(Theme.bad))
    }

    private func drawGround(_ context: GraphicsContext, halfWidth: Double) {
        let ground = CGRect(x: -halfWidth, y: 131, width: 2 * halfWidth, height: 19)
        context.fill(Path(ground), with: .color(Self.dark))
        var grid = Path()
        for x in stride(from: -halfWidth * 3, through: halfWidth * 3, by: 16) {
            grid.move(to: CGPoint(x: x * 0.4, y: 131))
            grid.addLine(to: CGPoint(x: x, y: 150))
        }
        for y in [134.5, 139, 145] {
            grid.move(to: CGPoint(x: -halfWidth, y: y))
            grid.addLine(to: CGPoint(x: halfWidth, y: y))
        }
        var floor = context
        floor.clip(to: Path(ground))
        floor.stroke(grid, with: .color(Self.pink.opacity(0.55)), lineWidth: 0.6)
        glow(context, Path { $0.addLines([CGPoint(x: -halfWidth, y: 131), CGPoint(x: halfWidth, y: 131)]) }, Self.pink, 0.9)
        let road = Path { $0.addLines([CGPoint(x: -11, y: 131), CGPoint(x: 11, y: 131), CGPoint(x: 20, y: 150), CGPoint(x: -20, y: 150)]) }
        context.fill(road, with: .color(Self.cyan.opacity(0.10 + 0.55 * openness)))
    }

    private func drawGate(_ context: GraphicsContext) {
        let wall = Path { p in
            p.addLines([CGPoint(x: -27, y: 132), CGPoint(x: -27, y: 92), CGPoint(x: -19, y: 82), CGPoint(x: 19, y: 82), CGPoint(x: 27, y: 92), CGPoint(x: 27, y: 132)])
            p.closeSubpath()
        }
        context.fill(wall, with: .linearGradient(Gradient(colors: [Color(red: 0.30, green: 0.20, blue: 0.56), Color(red: 0.12, green: 0.07, blue: 0.26)]),
                                                 startPoint: CGPoint(x: 0, y: 82), endPoint: CGPoint(x: 0, y: 132)))
        glow(context, wall, Self.cyan)
        let doorway = CGRect(x: -12, y: 98, width: 24, height: 33.5)
        context.fill(Path(doorway), with: .color(Self.dark))
        var light = context
        light.opacity = min(max(openness, 0), 1)
        light.fill(Path(doorway), with: .linearGradient(Gradient(colors: [Self.cyan, .white]), startPoint: CGPoint(x: 0, y: 98), endPoint: CGPoint(x: 0, y: 132)))
        // Two doors slide apart.
        var inside = context
        inside.clip(to: Path(doorway))
        for side in [-1.0, 1] {
            var door = inside
            door.translateBy(x: side * 10.5 * openness, y: 0)
            door.scaleBy(x: side, y: 1)
            door.fill(Path(CGRect(x: 0, y: 98, width: 12, height: 34)), with: .color(Color(red: 0.22, green: 0.24, blue: 0.46)))
            for y in stride(from: 101.0, to: 132, by: 6) {
                door.stroke(Path { $0.addLines([CGPoint(x: 0, y: y + 5), CGPoint(x: 11, y: y)]) }, with: .color(Self.yellow.opacity(0.8)), lineWidth: 1.4)
            }
            door.stroke(Path { $0.addLines([CGPoint(x: 0.4, y: 98), CGPoint(x: 0.4, y: 132)]) }, with: .color(Self.dark), lineWidth: 0.9)
        }
        // The lamp over the gate says whether it is open.
        let lamp = Path(roundedRect: CGRect(x: -8, y: 88, width: 16, height: 4), cornerRadius: 1.5)
        glow(context, lamp, openness > 0.5 ? Theme.good : Theme.bad)
        context.fill(lamp, with: .color(openness > 0.5 ? Theme.good : Theme.bad))
        glow(context, Path(doorway), Self.pink, 1.2)
    }
}
