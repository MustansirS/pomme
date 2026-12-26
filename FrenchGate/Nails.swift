import SwiftUI

/// A gate nailed shut, under an amber moon. At `openness` 1 the nails are out and its doors stand open.
struct NailedGateView: View, Animatable {
    var openness: Double

    nonisolated var animatableData: Double {
        get { openness }
        set { openness = newValue }
    }

    init(openness: Double) { self.openness = openness }

    nonisolated static func hex(_ value: Int) -> Color {
        Color(red: Double(value >> 16) / 255, green: Double(value >> 8 & 255) / 255, blue: Double(value & 255) / 255)
    }

    private static let gold = hex(0xFFD23F), amber = hex(0xF59A23), blue = hex(0x0A5E9A), navy = hex(0x063B66), deep = hex(0x042B4C), pale = hex(0x5CD6EE)
    /// A tower's lit side and its shaded one.
    private static let outer = (hex(0x7A2140), hex(0x4F142F)), inner = (hex(0xA02C48), hex(0x6B1C3A))

    // The scene is 234 units tall, centred on x = 180, with the ground at y = 206.
    var body: some View {
        let _ = Theme.look
        Canvas { context, size in
            let scale = size.height / 234
            context.translateBy(x: size.width / 2, y: 0)
            context.scaleBy(x: scale, y: scale)
            context.translateBy(x: -180, y: 0)
            drawSky(context, halfWidth: size.width / scale / 2)
            for x in [66.0, 256] { drawTower(context, CGRect(x: x, y: 104, width: 38, height: 102), Self.outer) }
            for x in [100.0, 242] { context.fill(Path(CGRect(x: x, y: 132, width: 18, height: 10)), with: .color(Self.outer.0)) }
            context.fill(Path(CGRect(x: 100, y: 140, width: 160, height: 66)), with: .color(Self.inner.1))
            context.fill(Self.shape([(180, 140), (260, 140), (260, 206), (190, 206)]), with: .color(Self.outer.1))
            for x in [112.0, 222] { drawTower(context, CGRect(x: x, y: 74, width: 26, height: 132), Self.inner) }
            drawGate(context)
        }
        .accessibilityHidden(true)
    }

    private static func shape(_ spots: [(Double, Double)]) -> Path {
        Path { p in
            p.addLines(spots.map { CGPoint(x: $0.0, y: $0.1) })
            p.closeSubpath()
        }
    }

    private func drawSky(_ context: GraphicsContext, halfWidth: Double) {
        let left = 180 - halfWidth, right = 180 + halfWidth
        context.fill(Path(CGRect(x: left, y: 0, width: 2 * halfWidth, height: 234)), with: .color(Self.hex(0x1E0A19)))
        for i in 0..<16 {
            let angle = Double(i) * .pi / 8, far = 2 * halfWidth + 100
            context.fill(Self.shape([(180, 96), (180 + far * cos(angle - 0.09), 96 + far * sin(angle - 0.09)), (180 + far * cos(angle + 0.09), 96 + far * sin(angle + 0.09))]),
                         with: .color(Self.hex(0x2B0E22)))
        }
        for i in 0..<34 {
            let r = 0.7 + Double(i % 3) * 0.4, x = left + Double((i * 97 + 31) % 360) / 360 * 2 * halfWidth
            context.fill(Path(ellipseIn: CGRect(x: x - r, y: Double((i * 41 + 13) % 96) - r, width: 2 * r, height: 2 * r)), with: .color(.white.opacity(0.6)))
        }
        context.fill(Path(ellipseIn: CGRect(x: 100, y: 18, width: 160, height: 160)), with: .color(Self.hex(0xFFB52E)))
        context.fill(Path { p in
            p.move(to: CGPoint(x: 180, y: 18))
            p.addArc(center: CGPoint(x: 180, y: 98), radius: 80, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: false)
            p.addQuadCurve(to: CGPoint(x: 180, y: 18), control: CGPoint(x: 222, y: 98))
        }, with: .color(Self.hex(0xFF7A2B)))
        for (color, side, middle) in [(0x3A1228, 190.0, 180.0), (0x260B1B, 206, 197)] {
            context.fill(Path { p in
                p.move(to: CGPoint(x: left, y: side))
                p.addQuadCurve(to: CGPoint(x: right, y: side), control: CGPoint(x: 180, y: middle))
                p.addLine(to: CGPoint(x: right, y: 234))
                p.addLine(to: CGPoint(x: left, y: 234))
            }, with: .color(Self.hex(color)))
        }
    }

    private func drawTower(_ context: GraphicsContext, _ r: CGRect, _ colors: (Color, Color)) {
        let tooth = r.width * 0.22
        for i in 0..<3 {
            context.fill(Path(CGRect(x: r.minX - 4 + Double(i) * (r.width + 8 - tooth) / 2, y: r.minY - 14, width: tooth, height: 16)), with: .color(i < 1 ? colors.0 : colors.1))
        }
        context.fill(Self.shape([(r.minX - 4, r.minY), (r.maxX + 4, r.minY), (r.maxX + 4, r.minY + 12), (r.maxX, r.minY + 20), (r.maxX, r.maxY), (r.minX, r.maxY), (r.minX, r.minY + 20), (r.minX - 4, r.minY + 12)]),
                     with: .color(colors.0))
        context.fill(Self.shape([(r.midX, r.minY), (r.maxX + 4, r.minY), (r.maxX + 4, r.minY + 12), (r.maxX, r.minY + 20), (r.maxX, r.maxY), (r.minX + r.width * 0.35, r.maxY)]), with: .color(colors.1))
        context.fill(Path { p in
            p.move(to: CGPoint(x: r.midX - 5, y: r.minY + 52))
            p.addLine(to: CGPoint(x: r.midX - 5, y: r.minY + 36))
            p.addQuadCurve(to: CGPoint(x: r.midX + 5, y: r.minY + 36), control: CGPoint(x: r.midX, y: r.minY + 28))
            p.addLine(to: CGPoint(x: r.midX + 5, y: r.minY + 52))
        }, with: .color(Self.gold))
    }

    /// Half of an arch around x = 180, on the left (-1) or the right (1).
    private static func halfArch(_ side: Double, width: Double, top: Double) -> Path {
        Path { p in
            p.move(to: CGPoint(x: 180, y: top))
            p.addQuadCurve(to: CGPoint(x: 180 + side * width, y: top + width), control: CGPoint(x: 180 + side * width, y: top))
            p.addLine(to: CGPoint(x: 180 + side * width, y: 206))
            p.addLine(to: CGPoint(x: 180, y: 206))
            p.closeSubpath()
        }
    }

    private func drawGate(_ context: GraphicsContext) {
        context.fill(Self.halfArch(-1, width: 44, top: 76), with: .color(Self.gold))
        context.fill(Self.halfArch(1, width: 44, top: 76), with: .color(Self.amber))
        for side in [-1.0, 1] {
            context.fill(Self.halfArch(side, width: 33, top: 88), with: .linearGradient(
                Gradient(colors: [Self.amber, Self.hex(0xFFEDB0)]), startPoint: CGPoint(x: 180, y: 88), endPoint: CGPoint(x: 180, y: 206)))
            // Each door turns on its outer edge.
            var door = context
            door.translateBy(x: 180 + side * 33, y: 0)
            door.scaleBy(x: 1 - 0.8 * openness, y: 1)
            door.translateBy(x: -180 - side * 33, y: 0)
            let leaf = Self.halfArch(side, width: 33, top: 88)
            door.fill(leaf, with: .color(side < 0 ? Self.blue : Self.navy))
            door.clip(to: leaf)
            for y in [130.0, 176] { door.fill(Path(CGRect(x: 147, y: y, width: 66, height: 4)), with: .color(Self.pale)) }
            door.fill(Path(CGRect(x: 179, y: 88, width: 2, height: 118)), with: .color(Self.deep))
            door.fill(Path(ellipseIn: CGRect(x: 176 + side * 8, y: 152, width: 8, height: 8)), with: .color(Self.gold))
        }
        for (x, angle) in [(140.0, -42.0), (220, 42)] where openness < 1 {
            var nail = context
            nail.opacity = 1 - openness
            nail.translateBy(x: x, y: 113)
            nail.rotate(by: .degrees(angle))
            nail.translateBy(x: 0, y: -70 * openness)
            nail.fill(Self.shape([(-3, 0), (3, 0), (1.6, 83), (0, 91), (-1.6, 83)]), with: .color(Self.hex(0x0B5C94)))
            nail.fill(Self.shape([(0, 0), (3, 0), (1.6, 83), (0, 91)]), with: .color(Self.deep))
            nail.fill(Path(roundedRect: CGRect(x: -9, y: -6, width: 18, height: 7), cornerRadius: 2), with: .color(Self.pale))
            nail.fill(Path(roundedRect: CGRect(x: 0, y: -6, width: 9, height: 7), cornerRadius: 2), with: .color(Self.hex(0x1F8FC4)))
        }
    }

    /// Light behind the characters, whose legs and outlines are nearly as dark as the night. Fills a 100 × 100 square.
    nonisolated static func drawGlow(_ context: GraphicsContext) {
        context.fill(Path(ellipseIn: CGRect(x: 0, y: 0, width: 100, height: 100)), with: .radialGradient(
            Gradient(stops: [.init(color: hex(0x7A2C4A), location: 0), .init(color: hex(0x7A2C4A).opacity(0.75), location: 0.5), .init(color: hex(0x7A2C4A).opacity(0), location: 1)]),
            center: CGPoint(x: 50, y: 50), startRadius: 0, endRadius: 50))
    }
}

/// Two nails that cross in one corner, drawn for the top left.
struct NailCorner: Shape {
    func path(in rect: CGRect) -> Path {
        let s = min(rect.width, rect.height) / 100
        return Path { p in
            for swap in [false, true] {
                for line in [[(8.0, 6.0), (96, 6)], [(8, 0), (8, 12)], [(24, 20), (62, 20)], [(24, 15), (24, 25)]] {
                    p.addLines(line.map { x, y in CGPoint(x: rect.minX + (swap ? y : x) * s, y: rect.minY + (swap ? x : y) * s) })
                }
            }
        }
    }
}
