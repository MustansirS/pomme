import SwiftUI

struct CastleColors {
    var backStone, frontStone, gateStone, disc, hill: [Color]
    var discMarks, light: Color
}

/// The castle. `openness` 0 is a lowered gate, 1 a raised one; it can be animated.
struct CastleView: View, Animatable {
    var openness: Double
    let colors: CastleColors

    nonisolated var animatableData: Double {
        get { openness }
        set { openness = newValue }
    }

    init(openness: Double, colors: CastleColors) { (self.openness, self.colors) = (openness, colors) }

    // The scene is drawn 150 units tall, centred on x = 0, with the ground at y = 132.
    private struct Tower { var x, width, top, roof: Double }
    private static let backTowers = [
        Tower(x: -40, width: 10, top: 66, roof: 28), Tower(x: 40, width: 10, top: 66, roof: 28),
        Tower(x: -22, width: 12, top: 50, roof: 32), Tower(x: 22, width: 12, top: 50, roof: 32),
        Tower(x: 0, width: 15, top: 38, roof: 36),
    ]
    private static let frontTowers = [
        Tower(x: -56, width: 15, top: 82, roof: 26), Tower(x: 56, width: 15, top: 82, roof: 26),
    ]

    var body: some View {
        let _ = Theme.look
        Canvas { context, size in
            let scale = size.height / 150
            context.translateBy(x: size.width / 2, y: 0)
            context.scaleBy(x: scale, y: scale)
            let halfWidth = size.width / scale / 2
            drawSky(context, halfWidth: halfWidth)
            drawStone(context, Self.backTowers.map(Self.outline), top: 0,
                      colors: self.colors.backStone, seed: 3)
            drawWindows(context, Self.backTowers)
            drawStone(context, Self.frontTowers.map(Self.outline) + [Self.wall(-52, 52, top: 98)], top: 56,
                      colors: self.colors.frontStone, seed: 7)
            drawWindows(context, Self.frontTowers)
            drawStone(context, [Self.wall(-22, 22, top: 82)], top: 78,
                      colors: self.colors.gateStone, seed: 11)
            drawHill(context, halfWidth: halfWidth)
            drawGate(context)
        }
        .accessibilityHidden(true)
    }

    private static func outline(_ t: Tower) -> Path {
        Path { p in
            let half = t.width / 2
            p.addRect(CGRect(x: t.x - half, y: t.top, width: t.width, height: 134 - t.top))
            // A flared, slightly curved roof.
            p.move(to: CGPoint(x: t.x - half - 2.5, y: t.top + 1))
            p.addQuadCurve(to: CGPoint(x: t.x, y: t.top - t.roof), control: CGPoint(x: t.x - half * 0.45, y: t.top - t.roof * 0.3))
            p.addQuadCurve(to: CGPoint(x: t.x + half + 2.5, y: t.top + 1), control: CGPoint(x: t.x + half * 0.45, y: t.top - t.roof * 0.3))
            p.closeSubpath()
        }
    }

    private static func wall(_ left: Double, _ right: Double, top: Double) -> Path {
        Path { p in
            p.addRect(CGRect(x: left, y: top, width: right - left, height: 134 - top))
            let count = Int((right - left) / 8), step = (right - left) / (Double(count) - 0.45)
            for i in 0..<count {
                p.addRect(CGRect(x: left + Double(i) * step, y: top - 4, width: step * 0.55, height: 5))
            }
        }
    }

    private func drawSky(_ context: GraphicsContext, halfWidth: Double) {
        let moon = Path(ellipseIn: CGRect(x: -47, y: 7, width: 94, height: 94))
        var halo = context
        halo.addFilter(.blur(radius: 9))
        halo.fill(moon, with: .color(colors.light.opacity(0.45)))
        context.fill(moon, with: .linearGradient(
            Gradient(colors: colors.disc),
            startPoint: CGPoint(x: 0, y: 7), endPoint: CGPoint(x: 0, y: 101)))
        var strokes = context
        strokes.clip(to: moon)
        strokes.addFilter(.blur(radius: 1.6))
        for (x, y, w) in [(-30.0, 30.0, 20.0), (8, 20, 26), (18, 58, 24), (-38, 62, 18), (-12, 46, 14)] {
            strokes.fill(Path(ellipseIn: CGRect(x: x, y: y, width: w, height: w * 0.32)),
                         with: .color(colors.discMarks.opacity(0.28)))
        }
        // Streaks of cloud on either side.
        var clouds = context
        clouds.addFilter(.blur(radius: 2.5))
        for (x, y, w) in [(-0.95, 84.0, 0.62), (0.42, 74, 0.6), (-0.8, 104, 0.5), (0.5, 100, 0.55)] {
            clouds.fill(Path(ellipseIn: CGRect(x: x * halfWidth, y: y, width: w * halfWidth, height: 7)),
                        with: .color(Theme.look.isDark ? Theme.accent.opacity(0.32) : .white.opacity(0.85)))
        }
        // No stars by day.
        guard Theme.look.isDark else { return }
        var random = Seeded(state: 21)
        for _ in 0..<26 {
            let x = random.next(-halfWidth, halfWidth), y = random.next(4, 80), r = random.next(0.3, 0.8)
            guard hypot(x, y - 54) > 54 else { continue }
            context.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)),
                         with: .color(Theme.text.opacity(0.8)))
        }
    }

    /// Fills shapes with a gradient, then loose vertical brush strokes.
    private func drawStone(_ context: GraphicsContext, _ shapes: [Path], top: Double, colors: [Color], seed: UInt64) {
        for shape in shapes {
            context.fill(shape, with: .linearGradient(
                Gradient(colors: colors), startPoint: CGPoint(x: 0, y: top), endPoint: CGPoint(x: 0, y: 134)))
        }
        var all = Path()
        shapes.forEach { all.addPath($0) }
        var paint = context
        paint.clip(to: all)
        let hues = [Theme.accent, Theme.line, Theme.ink, Color(red: 0.62, green: 0.80, blue: 0.90)]
        var random = Seeded(state: seed)
        for _ in 0..<230 {
            let x = random.next(-66, 66), y = random.next(top, 126), length = random.next(5, 20)
            var stroke = Path()
            stroke.move(to: CGPoint(x: x, y: y))
            stroke.addLine(to: CGPoint(x: x + random.next(-0.8, 0.8), y: y + length))
            paint.stroke(stroke, with: .color(hues[Int(random.next(0, 3.99))].opacity(random.next(0.15, 0.42))),
                         style: StrokeStyle(lineWidth: random.next(0.7, 2), lineCap: .round))
        }
    }

    private func drawWindows(_ context: GraphicsContext, _ towers: [Tower]) {
        for t in towers {
            for y in [t.top + 6, t.top + 17] {
                context.fill(Self.arch(center: t.x, width: 2.8, top: y, bottom: y + 5.5), with: .color(colors.light))
            }
        }
    }

    private func drawHill(_ context: GraphicsContext, halfWidth: Double) {
        let hill = Path { p in
            p.move(to: CGPoint(x: -halfWidth, y: 150))
            p.addLine(to: CGPoint(x: -halfWidth, y: 143))
            p.addCurve(to: CGPoint(x: halfWidth, y: 143),
                       control1: CGPoint(x: -halfWidth * 0.45, y: 124), control2: CGPoint(x: halfWidth * 0.45, y: 124))
            p.addLine(to: CGPoint(x: halfWidth, y: 150))
            p.closeSubpath()
        }
        context.fill(hill, with: .linearGradient(
            Gradient(colors: colors.hill),
            startPoint: CGPoint(x: 0, y: 128), endPoint: CGPoint(x: 0, y: 150)))
        // Light spills down the path once the gate is up.
        let road = Path { p in
            p.move(to: CGPoint(x: -9, y: 129))
            p.addQuadCurve(to: CGPoint(x: -20, y: 150), control: CGPoint(x: -4, y: 141))
            p.addLine(to: CGPoint(x: 8, y: 150))
            p.addQuadCurve(to: CGPoint(x: 9, y: 129), control: CGPoint(x: 14, y: 140))
            p.closeSubpath()
        }
        context.fill(road, with: .color(Theme.accent.opacity(0.35)))
        context.fill(road, with: .color(colors.light.opacity(0.75 * openness)))
    }

    private func drawGate(_ context: GraphicsContext) {
        let doorway = Self.arch(center: 0, width: 22, top: 98, bottom: 131)
        context.fill(doorway, with: .color(Theme.ink))
        var light = context
        light.opacity = min(max(openness, 0), 1)
        light.fill(doorway, with: .linearGradient(
            Gradient(colors: [Color(red: 1.0, green: 0.78, blue: 0.55), Color(red: 1.0, green: 0.93, blue: 0.80)]),
            startPoint: CGPoint(x: 0, y: 98), endPoint: CGPoint(x: 0, y: 131)))
        var inside = context
        inside.clip(to: doorway)
        inside.translateBy(x: 0, y: -27 * openness)
        var bars = Path()
        for x in stride(from: -8.8, through: 8.8, by: 4.4) {
            bars.move(to: CGPoint(x: x, y: 96))
            bars.addLine(to: CGPoint(x: x, y: 130))
        }
        for y in stride(from: 103.0, through: 126, by: 5.6) {
            bars.move(to: CGPoint(x: -12, y: y))
            bars.addLine(to: CGPoint(x: 12, y: y))
        }
        inside.stroke(bars, with: .color(Theme.line), lineWidth: 1.3)
        context.stroke(doorway, with: .color(Theme.text.opacity(0.85)), lineWidth: 1.4)
    }

    private static func arch(center x: Double, width: Double, top: Double, bottom: Double) -> Path {
        Path { p in
            let half = width / 2, spring = top + width * 0.55
            p.move(to: CGPoint(x: x - half, y: bottom))
            p.addLine(to: CGPoint(x: x - half, y: spring))
            p.addQuadCurve(to: CGPoint(x: x, y: top), control: CGPoint(x: x - half, y: top + width * 0.15))
            p.addQuadCurve(to: CGPoint(x: x + half, y: spring), control: CGPoint(x: x + half, y: top + width * 0.15))
            p.addLine(to: CGPoint(x: x + half, y: bottom))
            p.closeSubpath()
        }
    }
}

/// The same "random" brush strokes every time.
struct Seeded {
    var state: UInt64
    mutating func next(_ low: Double, _ high: Double) -> Double {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return low + (high - low) * Double(state >> 33) / Double(1 << 31)
    }
}

/// Curling vines for one corner, drawn for the top left. Flip it for the others.
struct VineCorner: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let s = min(rect.width, rect.height) / 100
        func point(_ x: Double, _ y: Double, _ swap: Bool) -> CGPoint {
            CGPoint(x: rect.minX + (swap ? y : x) * s, y: rect.minY + (swap ? x : y) * s)
        }
        // The two arms mirror each other across the diagonal.
        for swap in [false, true] {
            p.move(to: point(6, 6, swap))
            p.addCurve(to: point(98, 5, swap), control1: point(34, -4, swap), control2: point(66, 14, swap))
            Self.curl(into: &p, center: (36, 19), radius: 12, start: -.pi * 0.62, turns: 1.4) { point($0, $1, swap) }
            Self.curl(into: &p, center: (68, 17), radius: 7.5, start: -.pi * 0.55, turns: 1.25) { point($0, $1, swap) }
            // A leaf on the long arm.
            p.move(to: point(82, 8, swap))
            p.addQuadCurve(to: point(93, 17, swap), control: point(92, 8, swap))
            p.addQuadCurve(to: point(82, 8, swap), control: point(82, 16, swap))
        }
        for (x, y) in [(14.0, 9.5), (14, 18.5), (9.5, 14), (18.5, 14)] {
            p.addEllipse(in: CGRect(x: rect.minX + (x - 3.4) * s, y: rect.minY + (y - 3.4) * s, width: 6.8 * s, height: 6.8 * s))
        }
        return p
    }

    private static func curl(
        into p: inout Path, center: (Double, Double), radius: Double, start: Double, turns: Double,
        place: (Double, Double) -> CGPoint
    ) {
        for i in 0...48 {
            let t = Double(i) / 48, angle = start + t * turns * 2 * .pi, r = radius * (1 - 0.82 * t)
            let spot = place(center.0 + cos(angle) * r, center.1 + sin(angle) * r)
            if i == 0 { p.move(to: spot) } else { p.addLine(to: spot) }
        }
    }
}

/// An ornament in all four corners, in the theme's style.
struct CornerFrame: View {
    var corner: CGFloat = 84
    var color = Theme.line
    var style = Theme.look.frame

    var body: some View {
        VStack {
            HStack { vine(1, 1); Spacer(); vine(-1, 1) }
            Spacer()
            HStack { vine(1, -1); Spacer(); vine(-1, -1) }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private var ornament: AnyShape {
        switch style {
        case .vines: AnyShape(VineCorner())
        case .circuits: AnyShape(CircuitCorner())
        case .meander: AnyShape(MeanderCorner())
        case .orbits: AnyShape(OrbitCorner())
        case .strokes: AnyShape(StrokeCorner())
        case .nails: AnyShape(NailCorner())
        }
    }

    private func vine(_ x: CGFloat, _ y: CGFloat) -> some View {
        ornament
            .stroke(color, style: StrokeStyle(lineWidth: corner / (style == .strokes ? 26 : style == .nails ? 34 : 48), lineCap: .round, lineJoin: .round))
            .frame(width: corner, height: corner)
            .scaleEffect(x: x, y: y)
    }
}

/// Printed circuit tracks for one corner, drawn for the top left.
struct CircuitCorner: Shape {
    func path(in rect: CGRect) -> Path {
        let s = min(rect.width, rect.height) / 100
        return Path { p in
            for swap in [false, true] {
                func point(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: rect.minX + (swap ? y : x) * s, y: rect.minY + (swap ? x : y) * s) }
                for track in [[(16.0, 4.0), (98, 4)], [(20, 20), (32, 13), (70, 13), (78, 21)], [(30, 30), (48, 24), (56, 24)]] {
                    p.move(to: point(track[0].0, track[0].1))
                    for spot in track.dropFirst() { p.addLine(to: point(spot.0, spot.1)) }
                    // Every track but the edge ends in a solder point.
                    guard let end = track.last, end.0 < 90 else { continue }
                    p.addEllipse(in: CGRect(x: point(end.0, end.1).x - 3.4 * s, y: point(end.0, end.1).y - 3.4 * s, width: 6.8 * s, height: 6.8 * s))
                }
            }
            p.move(to: CGPoint(x: rect.minX + 4 * s, y: rect.minY + 16 * s))
            p.addLine(to: CGPoint(x: rect.minX + 16 * s, y: rect.minY + 4 * s))
        }
    }
}

/// A Greek key for one corner, drawn for the top left.
struct MeanderCorner: Shape {
    func path(in rect: CGRect) -> Path {
        let s = min(rect.width, rect.height) / 100
        return Path { p in
            for swap in [false, true] {
                func line(_ spots: [(Double, Double)]) {
                    p.addLines(spots.map { x, y in CGPoint(x: rect.minX + (swap ? y : x) * s, y: rect.minY + (swap ? x : y) * s) })
                }
                line([(4, 4), (98, 4)])
                // Two turns of the key along each arm, starting from a square in the corner.
                for x in [36.0, 64] { line([(x, 13), (x + 20, 13), (x + 20, 31), (x + 7, 31), (x + 7, 22), (x + 13, 22)]) }
                line([(36, 13), (36, 31)])
                line([(64, 13), (64, 31), (56, 31)])
                line([(84, 13), (98, 13)])
            }
            p.addRect(CGRect(x: rect.minX + 13 * s, y: rect.minY + 13 * s, width: 15 * s, height: 15 * s))
        }
    }
}

/// The orbits of three planets round one corner, drawn for the top left.
struct OrbitCorner: Shape {
    func path(in rect: CGRect) -> Path {
        let s = min(rect.width, rect.height) / 100
        return Path { p in
            func at(_ r: Double, _ degrees: Double) -> CGPoint {
                CGPoint(x: rect.minX + (4 + r * cos(degrees * .pi / 180)) * s, y: rect.minY + (4 + r * sin(degrees * .pi / 180)) * s)
            }
            for (r, planet, size) in [(30.0, 62.0, 2.6), (52, 24, 4), (80, 48, 3)] {
                // Each orbit is open where its planet is.
                let gap = (size + 3) / r * 180 / .pi
                for (from, to) in [(4.0, planet - gap), (planet + gap, 86.0)] {
                    p.move(to: at(r, from))
                    p.addArc(center: at(0, 0), radius: r * s, startAngle: .degrees(from), endAngle: .degrees(to), clockwise: false)
                }
                let spot = at(r, planet)
                p.addEllipse(in: CGRect(x: spot.x - size * s, y: spot.y - size * s, width: 2 * size * s, height: 2 * size * s))
            }
        }
    }
}

/// Quick strokes of a brush that cross in one corner, drawn for the top left.
struct StrokeCorner: Shape {
    func path(in rect: CGRect) -> Path {
        let s = min(rect.width, rect.height) / 100
        return Path { p in
            for swap in [false, true] {
                for stroke in [[(0.0, 8.0), (46, 6), (94, 9)], [(18, 19), (38, 17.5), (58, 19)]] {
                    let spots = stroke.map { x, y in CGPoint(x: rect.minX + (swap ? y : x) * s, y: rect.minY + (swap ? x : y) * s) }
                    p.move(to: spots[0])
                    p.addQuadCurve(to: spots[2], control: spots[1])
                }
            }
        }
    }
}

/// A plate whose corners follow the theme: scooped like an old map, cut, round, notched like a stone tablet, or drawn with a brush.
struct PlateCorners: InsettableShape {
    var size: CGFloat = 10
    var inset: CGFloat = 0
    var style = Theme.look.corners

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: inset, dy: inset), c = min(size, r.width / 2, r.height / 2)
        switch style {
        case .round: return Path(roundedRect: r, cornerRadius: c * 1.2, style: .continuous)
        case .cut: return Path { p in
            p.addLines([CGPoint(x: r.minX + c, y: r.minY), CGPoint(x: r.maxX, y: r.minY), CGPoint(x: r.maxX, y: r.maxY - c),
                        CGPoint(x: r.maxX - c, y: r.maxY), CGPoint(x: r.minX, y: r.maxY), CGPoint(x: r.minX, y: r.minY + c)])
            p.closeSubpath()
        }
        case .notched: return Path { p in
            let n = c * 0.7
            p.addLines([CGPoint(x: r.minX + n, y: r.minY), CGPoint(x: r.maxX - n, y: r.minY), CGPoint(x: r.maxX - n, y: r.minY + n), CGPoint(x: r.maxX, y: r.minY + n),
                        CGPoint(x: r.maxX, y: r.maxY - n), CGPoint(x: r.maxX - n, y: r.maxY - n), CGPoint(x: r.maxX - n, y: r.maxY), CGPoint(x: r.minX + n, y: r.maxY),
                        CGPoint(x: r.minX + n, y: r.maxY - n), CGPoint(x: r.minX, y: r.maxY - n), CGPoint(x: r.minX, y: r.minY + n), CGPoint(x: r.minX + n, y: r.minY + n)])
            p.closeSubpath()
        }
        case .brushed: return InkBrush.plate(r, seed: Int(rect.width))
        case .scooped: break
        }
        return Path { p in
            p.move(to: CGPoint(x: r.minX + c, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX - c, y: r.minY))
            p.addArc(center: CGPoint(x: r.maxX, y: r.minY), radius: c, startAngle: .degrees(180), endAngle: .degrees(90), clockwise: true)
            p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - c))
            p.addArc(center: CGPoint(x: r.maxX, y: r.maxY), radius: c, startAngle: .degrees(270), endAngle: .degrees(180), clockwise: true)
            p.addLine(to: CGPoint(x: r.minX + c, y: r.maxY))
            p.addArc(center: CGPoint(x: r.minX, y: r.maxY), radius: c, startAngle: .degrees(0), endAngle: .degrees(270), clockwise: true)
            p.addLine(to: CGPoint(x: r.minX, y: r.minY + c))
            p.addArc(center: CGPoint(x: r.minX, y: r.minY), radius: c, startAngle: .degrees(90), endAngle: .degrees(0), clockwise: true)
            p.closeSubpath()
        }
    }

    func inset(by amount: CGFloat) -> PlateCorners { PlateCorners(size: size, inset: inset + amount, style: style) }
}

struct Shield: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.minX, y: r.minY))
            p.addQuadCurve(to: CGPoint(x: r.midX, y: r.minY), control: CGPoint(x: r.minX + r.width * 0.25, y: r.minY + r.height * 0.09))
            p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY), control: CGPoint(x: r.maxX - r.width * 0.25, y: r.minY + r.height * 0.09))
            p.addCurve(to: CGPoint(x: r.midX, y: r.maxY),
                       control1: CGPoint(x: r.maxX, y: r.minY + r.height * 0.62), control2: CGPoint(x: r.maxX - r.width * 0.12, y: r.maxY - r.height * 0.14))
            p.addCurve(to: CGPoint(x: r.minX, y: r.minY),
                       control1: CGPoint(x: r.minX + r.width * 0.12, y: r.maxY - r.height * 0.14), control2: CGPoint(x: r.minX, y: r.minY + r.height * 0.62))
            p.closeSubpath()
        }
    }
}

/// The current theme's home scene, standing still.
struct SceneView: View {
    var openness: Double

    var body: some View {
        switch ThemePack.current.scene {
        case let .castle(colors): CastleView(openness: openness, colors: colors)
        case .city: CityView(openness: openness)
        case .temple: TempleView(openness: openness)
        case .monolith: MonolithView(openness: openness)
        case .passage: PassageView(openness: openness)
        case .nailedGate: NailedGateView(openness: openness)
        }
    }
}

/// The current theme's app icon. Exported to Assets.xcassets as a picture, except for Greek Myths and Transhumans, whose icons are made from their pictures, and Cat King, which has a drawing of its own.
struct AppIconArt: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.background, Theme.backgroundEnd], startPoint: .top, endPoint: .bottom)
            if case .monolith = ThemePack.current.scene {
                // The gate is about to open.
                SceneView(openness: 0.22)
            } else {
                SceneView(openness: 1).padding(.top, 70)
            }
            if case .city = ThemePack.current.scene {
                Canvas { context, size in
                    context.scaleBy(x: size.width / 100, y: size.height / 100)
                    Theme.look.mascot.drawSitting(context, wake: 1)
                }
                .frame(width: 560, height: 560)
                .offset(x: -40, y: 215)
            }
        }
        .frame(width: 1024, height: 1024)
    }
}
