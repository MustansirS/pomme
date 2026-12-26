import SwiftUI

/// The creature that flies past, leads the progress bar and sits in the widget. Used by the app and the widget.
enum Mascot: Sendable {
    case dragon(DragonArt.Palette), chatBot(ChatBotArt.Palette), pegasus, ray(RayArt.Palette), robo, plainCat

    /// In one colour, for the Lock Screen's single tint.
    var tinted: Mascot {
        switch self {
        case .dragon: .dragon(.tint)
        case .chatBot: .chatBot(.tint)
        case .pegasus: .pegasus
        case .ray: .ray(.tint)
        case .robo: .robo
        case .plainCat: .plainCat
        }
    }

    /// `wake` 0 is asleep, 1 sits up. `show` 0 to 1 is its party trick: fire, a hologram or rings of light.
    func drawSitting(_ context: GraphicsContext, wake: Double, show: Double = 0, breath: Double = 0) {
        switch self {
        case let .dragon(palette): DragonArt.drawSitting(context, palette: palette, wake: wake, flame: show, breath: breath)
        case let .chatBot(palette): ChatBotArt.drawSitting(context, palette: palette, wake: wake, hologram: show, breath: breath)
        case .pegasus: PegasusArt.drawSitting(context, wake: wake, sparkle: show, breath: breath)
        case let .ray(palette): RayArt.drawSitting(context, palette: palette, wake: wake, pulse: show, breath: breath)
        case .robo: RoboArt.drawSitting(context, wake: wake, spark: show, breath: breath)
        case .plainCat: PlainCatArt.drawSitting(context, wake: wake, wisps: show, breath: breath)
        }
    }

    /// Facing right. `beat` runs from -1 to 1 and back as it moves.
    func drawFlying(_ context: GraphicsContext, beat: Double) {
        switch self {
        case let .dragon(palette): DragonArt.drawFlying(context, palette: palette, flap: beat)
        case let .chatBot(palette): ChatBotArt.drawFlying(context, palette: palette, beat: beat)
        case .pegasus: PegasusArt.drawFlying(context, beat: beat)
        case let .ray(palette): RayArt.drawFlying(context, palette: palette, beat: beat)
        case .robo: RoboArt.drawFlying(context, beat: beat)
        case .plainCat: PlainCatArt.drawFlying(context, beat: beat)
        }
    }

    /// Where each "z" goes while it sleeps, and how big.
    var snores: [(x: Double, y: Double, size: Double)] {
        switch self {
        case .dragon: [(24, 60, 17), (35, 45, 21), (49, 28, 26)]
        case .chatBot: [(64, 50, 17), (74, 35, 21), (87, 18, 26)]
        case .pegasus: [(80, 40, 15), (87, 25, 19), (92, 8, 23)]
        case .ray: [(57, 33, 13), (64, 24, 15), (71, 16, 17)]
        case .robo: [(50, 20, 15), (59, 11, 18), (71, 3, 21)]
        case .plainCat: [(24, 44, 13), (17, 31, 15), (13, 16, 18)]
        }
    }
}

/// A robot cat, because "chat" is French for cat. Drawn in a 100 × 100 square.
enum ChatBotArt {
    struct Palette: Sendable {
        var shell, shade, chest, screen, glow, plug: Color
        /// Without one, parts are separated by gaps instead.
        var outline: Color?

        static let tint = Palette(shell: Color(white: 0.72), shade: Color(white: 0.5), chest: .white, screen: .black,
                                  glow: .white, plug: .white, outline: nil)
    }

    static func drawSitting(_ context: GraphicsContext, palette: Palette, wake: Double, hologram: Double = 0, breath: Double = 0) {
        let c = Brush(c: context, palette: palette)
        func mix(_ asleep: Double, _ awake: Double) -> Double { asleep + (awake - asleep) * wake }
        // The tail lies round the body in its sleep, and curls up when awake.
        c.tail([CGPoint(x: mix(84, 74), y: mix(80, 90)), CGPoint(x: mix(97, 98), y: mix(90, 96)), CGPoint(x: mix(70, 97), y: mix(101, 66)),
                CGPoint(x: mix(56, 86 + 3 * breath), y: mix(94, 52))])
        let rx = mix(32, 21) + breath * 0.5, ry = mix(16, 24) + breath * 0.5
        let middle = CGPoint(x: mix(62, 60), y: mix(80, 73))
        c.fill(Path(ellipseIn: CGRect(x: middle.x - rx, y: middle.y - ry, width: 2 * rx, height: 2 * ry)), palette.shell)
        if wake > 0.5 {
            // Chest plate, with a light that beats.
            c.fill(Path(roundedRect: CGRect(x: 51, y: 64, width: 18, height: 19), cornerRadius: 6), palette.chest)
            c.spot(60, 72, 3.2 + 0.5 * breath, palette.plug)
        }
        for x in [mix(40, 50), mix(54, 70)] {
            c.fill(Path(roundedRect: CGRect(x: x - 7, y: 88, width: 14, height: 8.5), cornerRadius: 4.2), palette.shade)
        }
        c.head(at: CGPoint(x: mix(40, 58), y: mix(74, 37) + breath * 0.4), size: 1, isAwake: wake > 0.5, isHappy: hologram > 0.7)
        if hologram > 0 { c.fish(at: CGPoint(x: 17, y: 58 + 2 * breath), size: hologram) }
    }

    static func drawFlying(_ context: GraphicsContext, palette: Palette, beat: Double) {
        let c = Brush(c: context, palette: palette), bob = beat * 1.6
        // Light trails, then the board and its glow.
        for (y, length) in [(76.0, 24.0), (82, 34), (88, 18)] {
            c.c.stroke(Path { $0.move(to: CGPoint(x: 16, y: y)); $0.addLine(to: CGPoint(x: 16 - length * (0.8 + 0.2 * beat), y: y)) },
                       with: .linearGradient(Gradient(colors: [palette.plug, palette.plug.opacity(0)]), startPoint: CGPoint(x: 16, y: y), endPoint: CGPoint(x: 16 - length, y: y)),
                       style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
        }
        c.c.fill(Path(ellipseIn: CGRect(x: 20, y: 85, width: 62, height: 10 + beat)), with: .color(palette.glow.opacity(0.4)))
        c.tail([CGPoint(x: 34, y: 66 + bob), CGPoint(x: 16, y: 72 + bob), CGPoint(x: 20, y: 44), CGPoint(x: 6, y: 42 + 5 * beat)])
        c.fill(Path(ellipseIn: CGRect(x: 28, y: 48 + bob, width: 42, height: 26)), palette.shell)
        for x in [38.0, 62] { c.fill(Path(roundedRect: CGRect(x: x - 6, y: 66 + bob, width: 12, height: 13 - bob), cornerRadius: 4), palette.shade) }
        let board = Path { p in
            p.move(to: CGPoint(x: 10, y: 74))
            p.addQuadCurve(to: CGPoint(x: 20, y: 85), control: CGPoint(x: 11, y: 85))
            p.addLine(to: CGPoint(x: 82, y: 85))
            p.addQuadCurve(to: CGPoint(x: 96, y: 71), control: CGPoint(x: 94, y: 84))
            p.addQuadCurve(to: CGPoint(x: 80, y: 78), control: CGPoint(x: 89, y: 78))
            p.addLine(to: CGPoint(x: 22, y: 78))
            p.addQuadCurve(to: CGPoint(x: 10, y: 74), control: CGPoint(x: 14, y: 78))
        }
        c.fill(board, palette.plug)
        c.head(at: CGPoint(x: 66, y: 38 + bob), size: 0.9, isAwake: true, isHappy: true)
    }

    private struct Brush {
        let c: GraphicsContext, palette: Palette

        func fill(_ path: Path, _ color: Color) {
            if let outline = palette.outline {
                c.stroke(path, with: .color(outline), style: StrokeStyle(lineWidth: 2.4, lineJoin: .round))
            } else {
                cut(path.strokedPath(StrokeStyle(lineWidth: 3.4, lineJoin: .round)))
            }
            c.fill(path, with: .color(color))
        }

        private func cut(_ path: Path) {
            var hole = c
            hole.blendMode = .destinationOut
            hole.fill(path, with: .color(.white))
        }

        func spot(_ x: Double, _ y: Double, _ r: Double, _ color: Color) {
            let circle = Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
            if palette.outline == nil { cut(circle) } else { c.fill(circle, with: .color(color)) }
        }

        /// A cable that ends in a plug.
        func tail(_ p: [CGPoint]) {
            let cable = Path { $0.move(to: p[0]); $0.addCurve(to: p[3], control1: p[1], control2: p[2]) }
            fill(cable.strokedPath(StrokeStyle(lineWidth: 4.4, lineCap: .round)), palette.shade)
            var end = c
            end.translateBy(x: p[3].x, y: p[3].y)
            end.rotate(by: .radians(atan2(p[3].y - p[2].y, p[3].x - p[2].x)))
            let tip = Brush(c: end, palette: palette)
            for y in [-2.4, 2.4] { tip.fill(Path(CGRect(x: 5, y: y - 0.8, width: 5, height: 1.6)), palette.chest) }
            tip.fill(Path(roundedRect: CGRect(x: -2, y: -4.6, width: 8, height: 9.2), cornerRadius: 2.4), palette.plug)
        }

        func head(at spot: CGPoint, size: Double, isAwake: Bool, isHappy: Bool) {
            var place = c
            place.translateBy(x: spot.x, y: spot.y)
            place.scaleBy(x: size, y: size)
            let b = Brush(c: place, palette: palette)
            for s in [-1.0, 1] {
                b.fill(Path { p in
                    p.move(to: CGPoint(x: s * 23, y: -6)); p.addLine(to: CGPoint(x: s * 21, y: -31)); p.addLine(to: CGPoint(x: s * 4, y: -16)); p.closeSubpath()
                }, palette.shell)
                place.fill(Path { p in
                    p.move(to: CGPoint(x: s * 19.5, y: -12)); p.addLine(to: CGPoint(x: s * 18.4, y: -24)); p.addLine(to: CGPoint(x: s * 10, y: -16)); p.closeSubpath()
                }, with: .color(palette.plug))
            }
            b.fill(Path(roundedRect: CGRect(x: -26, y: -18, width: 52, height: 37), cornerRadius: 14), palette.shell)
            let screen = Path(roundedRect: CGRect(x: -20.5, y: -12, width: 41, height: 25.5), cornerRadius: 9)
            if palette.outline == nil { b.cut(screen) } else { place.fill(screen, with: .color(palette.screen)) }
            func line(_ points: [(Double, Double)], _ width: Double) {
                place.stroke(Path { $0.addLines(points.map { CGPoint(x: $0.0, y: $0.1) }) }, with: .color(palette.glow),
                             style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
            }
            for x in [-10.0, 10] {
                if !isAwake { line([(x - 4, -0.5), (x, 1.6), (x + 4, -0.5)], 2.2) }
                else if isHappy { line([(x - 4, 0), (x, -4.4), (x + 4, 0)], 2.6) }
                else { line([(x, -4), (x, 1)], 5) }
            }
            // A cat's mouth, like a small w.
            line([(-4.6, 5.4), (-2.3, 7.8), (0, 5.4), (2.3, 7.8), (4.6, 5.4)], 1.8)
            for s in [-1.0, 1] {
                for y in [0.0, 5] {
                    place.stroke(Path { $0.move(to: CGPoint(x: s * 24, y: 4 + y)); $0.addLine(to: CGPoint(x: s * 32, y: 2.5 + y * 1.5)) },
                                 with: .color(palette.outline == nil ? palette.chest : palette.glow), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
                }
            }
        }

        /// The hologram: a fish in a cone of light.
        func fish(at spot: CGPoint, size: Double) {
            let beam = Path { p in
                p.addLines([CGPoint(x: 53, y: 72), CGPoint(x: spot.x - 11 * size, y: spot.y - 8 * size), CGPoint(x: spot.x + 6, y: spot.y + 11 * size)])
                p.closeSubpath()
            }
            c.fill(beam, with: .linearGradient(Gradient(colors: [palette.glow.opacity(0.45), palette.glow.opacity(0.06)]),
                                               startPoint: CGPoint(x: 53, y: 72), endPoint: spot))
            var place = c
            place.translateBy(x: spot.x, y: spot.y)
            place.scaleBy(x: size, y: size)
            let shape = Path { p in
                p.move(to: CGPoint(x: -13, y: 0))
                p.addQuadCurve(to: CGPoint(x: 6, y: 0), control: CGPoint(x: -4, y: -11))
                p.addLine(to: CGPoint(x: 13, y: -6))
                p.addLine(to: CGPoint(x: 13, y: 6))
                p.addLine(to: CGPoint(x: 6, y: 0))
                p.addQuadCurve(to: CGPoint(x: -13, y: 0), control: CGPoint(x: -4, y: 11))
            }
            place.fill(shape, with: .color(palette.glow.opacity(0.3)))
            place.stroke(shape, with: .color(palette.glow), style: StrokeStyle(lineWidth: 1.7, lineJoin: .round))
            place.fill(Path(ellipseIn: CGRect(x: -8.4, y: -2.6, width: 2.8, height: 2.8)), with: .color(palette.glow))
        }
    }
}
