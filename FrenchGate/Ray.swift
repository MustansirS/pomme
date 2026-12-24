import SwiftUI

/// A dark body that shows only where light falls on it. All the shading in the Eclipse theme comes from here.
/// The app and the widget draw with it.
struct Lit {
    let c: GraphicsContext
    /// The main light, and a weaker one from the other side.
    let light, back: Color
    /// The body itself, from the lit end to the dark one.
    let body, deep: Color
    /// 0 is out, 1 is normal, and more is a flare.
    var power = 1.0
    /// 1 if the light comes from the upper left, -1 from the upper right.
    var from = 1.0
    /// How large one unit of the drawing is, in the units these sizes were chosen for.
    var unit = 1.0

    func shape(_ path: Path) {
        let r = path.boundingRect
        shape(path, with: .linearGradient(Gradient(stops: [.init(color: body, location: 0), .init(color: deep, location: 0.6), .init(color: Color(white: 0.012), location: 1)]),
                                          startPoint: CGPoint(x: from > 0 ? r.minX : r.maxX, y: r.minY), endPoint: CGPoint(x: from > 0 ? r.maxX : r.minX, y: r.maxY)))
    }

    /// Glows along the inside of the edge: wide and soft on the lit side, faint on the other, with a sharp line on top.
    func shape(_ path: Path, with fill: GraphicsContext.Shading) {
        c.fill(path, with: fill)
        var inside = c
        inside.clip(to: path)
        rim(inside, path, x: 12 * from, y: 9, blur: 8, light.opacity(min(0.6 * power, 1)))
        rim(inside, path, x: -5 * from, y: -2, blur: 3.5, back.opacity(min(0.45 * power, 1)))
        rim(inside, path, x: 1.8 * from, y: 1.7, blur: 0, light.opacity(min(0.95 * power, 1)))
        rim(inside, path, x: 0.9 * from, y: 0.9, blur: 0, .white.opacity(min(0.7 * power, 1)))
    }

    /// Everything outside a copy of the shape that has moved away from the light.
    private func rim(_ inside: GraphicsContext, _ path: Path, x: Double, y: Double, blur: Double, _ color: Color) {
        var outside = Path(path.boundingRect.insetBy(dx: -40 * unit, dy: -40 * unit))
        outside.addPath(path, transform: CGAffineTransform(translationX: x * unit, y: y * unit))
        var soft = inside
        if blur > 0 { soft.addFilter(.blur(radius: blur * unit)) }
        soft.fill(outside, with: .color(color), style: FillStyle(eoFill: true))
    }

    /// Something that gives light itself, such as an eye.
    func spark(_ path: Path, _ color: Color? = nil, _ strength: Double = 1) {
        let color = color ?? light, strength = min(max(strength, 0), 1)
        var haze = c
        haze.addFilter(.blur(radius: 5 * unit))
        haze.fill(path, with: .color(color.opacity(0.9 * strength)))
        c.fill(path, with: .color(color.opacity(strength)))
        c.fill(path, with: .color(.white.opacity(0.45 * strength)))
    }
}

/// The mascot of Eclipse: a silent creature that glides on light. Drawn in a 100 × 100 square.
enum RayArt {
    struct Palette: Sendable {
        var light, back, body, deep: Color

        static let tint = Palette(light: .white, back: .white, body: Color(white: 0.62), deep: Color(white: 0.45))
    }

    /// From above, nose up, about 100 wide and with its middle at 0, 0. `spread` folds the wings, `curl` swings the tail.
    private static func outline(spread: Double, curl: Double) -> Path {
        Path { p in
            func at(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x * spread, y: y) }
            let lift = (1 - spread) * 14
            p.move(to: at(-49, 6 + lift))
            p.addCurve(to: at(0, -22), control1: at(-26, -15 + lift), control2: at(-8, -6))
            p.addCurve(to: at(49, 6 + lift), control1: at(8, -6), control2: at(26, -15 + lift))
            p.addCurve(to: at(2.6, 22), control1: at(25, 2 + lift * 0.6), control2: at(11, 10))
            p.addCurve(to: CGPoint(x: 5 + curl * 7, y: 66), control1: CGPoint(x: 1, y: 38), control2: CGPoint(x: 1, y: 52))
            p.addCurve(to: at(-2.6, 22), control1: CGPoint(x: -3, y: 50), control2: CGPoint(x: -3, y: 36))
            p.addCurve(to: at(-49, 6 + lift), control1: at(-11, 10), control2: at(-25, 2 + lift * 0.6))
            p.closeSubpath()
        }
    }

    private static func draw(_ c: GraphicsContext, _ palette: Palette, spread: Double, curl: Double, power: Double) {
        let lit = Lit(c: c, light: palette.light, back: palette.back, body: palette.body, deep: palette.deep, power: power, unit: 0.5)
        lit.shape(outline(spread: spread, curl: curl))
        // Two narrow eyes and a line of light down the spine.
        for side in [-1.0, 1] {
            lit.spark(Path { p in
                p.move(to: CGPoint(x: side * 3 * spread, y: -7))
                p.addLine(to: CGPoint(x: side * 10 * spread, y: -4.5))
                p.addLine(to: CGPoint(x: side * 4 * spread, y: -4.6))
                p.closeSubpath()
            }, palette.back, power)
        }
        for i in 0..<5 {
            let y = 1 + Double(i) * 5.4, r = 1.25 - Double(i) * 0.16
            lit.spark(Path(ellipseIn: CGRect(x: -r, y: y - r, width: 2 * r, height: 2 * r)), palette.back, power * 0.9)
        }
    }

    /// `wake` 0 rests with folded wings and hardly any light. `pulse` 0 to 1 sends out rings of light.
    static func drawSitting(_ context: GraphicsContext, palette: Palette, wake: Double, pulse: Double = 0, breath: Double = 0) {
        var c = context
        c.translateBy(x: 50, y: 46 + 9 * (1 - wake) + 1.6 * breath)
        for i in 0..<3 where pulse > 0 {
            let r = 24 + Double(i) * 11 + 3 * breath
            c.stroke(Path(ellipseIn: CGRect(x: -r, y: -r * 0.9, width: 2 * r, height: 1.8 * r)),
                     with: .color(palette.back.opacity(pulse * (0.55 - 0.15 * Double(i)))), lineWidth: 1.1)
        }
        c.scaleBy(x: 0.96, y: 0.80)
        draw(c, palette, spread: 0.56 + 0.44 * wake + 0.02 * breath, curl: breath, power: 0.4 + 0.6 * wake + 0.3 * pulse)
    }

    /// Glides to the right, on a slow beat of its wings.
    static func drawFlying(_ context: GraphicsContext, palette: Palette, beat: Double) {
        var c = context
        c.translateBy(x: 58, y: 50 + 2 * beat)
        c.rotate(by: .degrees(64))
        c.scaleBy(x: 0.94, y: 0.94)
        draw(c, palette, spread: 0.84 + 0.14 * beat, curl: -beat, power: 1)
    }
}
