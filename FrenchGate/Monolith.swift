import SwiftUI

/// The black sun over a black gate. Like the castle, it is closed at `openness` 0 and open at 1.
struct MonolithView: View, Animatable {
    var openness: Double

    nonisolated var animatableData: Double {
        get { openness }
        set { openness = newValue }
    }

    init(openness: Double) { self.openness = openness }

    private static let cold = Color(red: 0.87, green: 0.92, blue: 0.97), haze = Color(red: 0.56, green: 0.66, blue: 0.77)
    private static let beam = Color(red: 0.78, green: 1.0, blue: 0.30)
    private static let sun = CGPoint(x: 0, y: 57), radius = 45.0

    // Drawn like the castle: 150 units tall, centred on x = 0, with the ground at y = 132.
    var body: some View {
        let _ = Theme.look
        Canvas { context, size in
            let scale = size.height / 150
            context.translateBy(x: size.width / 2, y: 0)
            context.scaleBy(x: scale, y: scale)
            let halfWidth = size.width / scale / 2
            drawSky(context, halfWidth: halfWidth)
            drawGround(context, halfWidth: halfWidth)
            drawGate(context)
        }
        .accessibilityHidden(true)
    }

    private static func circle(_ x: Double, _ y: Double, _ r: Double) -> Path { Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)) }

    private func drawSky(_ context: GraphicsContext, halfWidth: Double) {
        var random = Seeded(state: 17)
        for _ in 0..<60 {
            let x = random.next(-halfWidth, halfWidth), y = random.next(3, 122), r = random.next(0.2, 0.6), glow = random.next(0.25, 0.85)
            guard hypot(x - Self.sun.x, y - Self.sun.y) > Self.radius + 4 else { continue }
            context.fill(Self.circle(x, y, r), with: .color(Theme.text.opacity(glow)))
        }
        // The light around the black sun, fading outwards.
        let far = Self.radius * 1.95
        context.fill(Self.circle(Self.sun.x, Self.sun.y, far), with: .radialGradient(
            Gradient(stops: [.init(color: Self.cold.opacity(0.55), location: 0.50), .init(color: Self.haze.opacity(0.22), location: 0.68), .init(color: Self.haze.opacity(0), location: 1)]),
            center: Self.sun, startRadius: 0, endRadius: far))
        let disc = Self.circle(Self.sun.x, Self.sun.y, Self.radius)
        context.fill(disc, with: .color(Color(red: 0.008, green: 0.012, blue: 0.016)))
        context.stroke(disc, with: .color(.white), lineWidth: 0.7)
        // The last bead of sunlight.
        let bead = Path { $0.addArc(center: Self.sun, radius: Self.radius, startAngle: .degrees(-150), endAngle: .degrees(-95), clockwise: false) }
        var flare = context
        flare.addFilter(.blur(radius: 2.4))
        flare.stroke(bead, with: .color(.white), lineWidth: 3.4)
        context.stroke(bead, with: .color(.white), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
        // Some of the worlds the hosts come from.
        for (x, y, r, world) in [(-0.80, 30.0, 8.0, AlienArt.sea), (0.76, 22, 4.6, AlienArt.gold), (0.82, 74, 10.5, AlienArt.ember), (-0.90, 88, 3.4, AlienArt.sound)] {
            world.lit(context, unit: 0.42).shape(Self.circle(x * halfWidth, y, r))
        }
    }

    private func drawGround(_ context: GraphicsContext, halfWidth: Double) {
        func ridge(_ p: inout Path) {
            p.move(to: CGPoint(x: -halfWidth, y: 136))
            p.addCurve(to: CGPoint(x: halfWidth, y: 136), control1: CGPoint(x: -halfWidth * 0.45, y: 127), control2: CGPoint(x: halfWidth * 0.45, y: 127))
        }
        context.fill(Path { p in
            ridge(&p)
            p.addLine(to: CGPoint(x: halfWidth, y: 150))
            p.addLine(to: CGPoint(x: -halfWidth, y: 150))
            p.closeSubpath()
        }, with: .linearGradient(Gradient(colors: [Color(red: 0.055, green: 0.068, blue: 0.088), Color(red: 0.012, green: 0.015, blue: 0.020)]),
                                 startPoint: CGPoint(x: 0, y: 129), endPoint: CGPoint(x: 0, y: 150)))
        context.stroke(Path { ridge(&$0) }, with: .color(Self.haze.opacity(0.6)), lineWidth: 0.5)
        // The light from the gate falls on the ground.
        let wide = 3 + 13 * openness
        context.fill(Path { $0.addLines([CGPoint(x: -wide * 0.7, y: 131), CGPoint(x: wide * 0.7, y: 131), CGPoint(x: 10 + wide * 1.3, y: 150), CGPoint(x: -10 - wide * 1.3, y: 150)]) },
                     with: .linearGradient(Gradient(colors: [Self.beam.opacity(0.22 + 0.45 * openness), Self.beam.opacity(0)]), startPoint: CGPoint(x: 0, y: 131), endPoint: CGPoint(x: 0, y: 150)))
    }

    /// Two slabs with light between them, which slide apart.
    private func drawGate(_ context: GraphicsContext) {
        let gap = 0.35 + 11 * openness
        let light = Path(CGRect(x: -gap, y: 45, width: 2 * gap, height: 87))
        var haze = context
        haze.addFilter(.blur(radius: 3 + 4 * openness))
        haze.fill(light, with: .color(Self.beam.opacity(0.85)))
        // White hot in the middle and at the ground, and deep green towards the top.
        let edge = Color(red: 0.60, green: 0.80, blue: 0.22)
        context.fill(light, with: .linearGradient(Gradient(stops: [
            .init(color: edge, location: 0), .init(color: Color(red: 0.95, green: 1, blue: 0.82), location: 0.36), .init(color: .white, location: 0.5),
            .init(color: Color(red: 0.95, green: 1, blue: 0.82), location: 0.64), .init(color: edge, location: 1)]),
            startPoint: CGPoint(x: -gap, y: 0), endPoint: CGPoint(x: gap, y: 0)))
        var shade = context
        shade.blendMode = .multiply
        shade.fill(light, with: .linearGradient(Gradient(colors: [Color(red: 1 - 0.72 * openness, green: 1 - 0.52 * openness, blue: 1 - 0.90 * openness), .white]),
                                                startPoint: CGPoint(x: 0, y: 45), endPoint: CGPoint(x: 0, y: 122)))
        for side in [-1.0, 1] {
            let slab = Path { p in
                p.addLines([CGPoint(x: side * gap, y: 43), CGPoint(x: side * (gap + 23), y: 45.5), CGPoint(x: side * (gap + 26), y: 132), CGPoint(x: side * gap, y: 132)])
                p.closeSubpath()
            }
            Lit(c: context, light: Self.cold, back: Self.beam, body: Color(red: 0.12, green: 0.14, blue: 0.18), deep: Color(red: 0.03, green: 0.035, blue: 0.045), unit: 0.42).shape(slab)
        }
    }
}
