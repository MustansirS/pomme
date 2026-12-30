import SwiftUI

/// The dragon, drawn in a 100 × 100 square. Used by the app and the widget.
/// Bodies are ribbons: a curve from tail to neck with a thickness at each point.
enum DragonArt {
    struct Palette: Sendable {
        var body, belly, wing, bone, eye, flame, flameCore: Color
        var outline: Color?

        /// One colour at different strengths, for the Lock Screen's single tint.
        static let tint = Palette(
            body: Color(white: 0.68), belly: .white, wing: Color(white: 0.45), bone: .white, eye: .clear,
            flame: Color(white: 0.6), flameCore: .white, outline: nil)
    }

    /// `x`, `y` and half the thickness.
    typealias Joint = SIMD3<Double>

    // MARK: Sitting and sleeping

    private static let asleep: [Joint] = [
        [6, 82, 0.4], [16, 92, 1.8], [40, 95, 3], [68, 95, 4.5], [89, 88, 6.5], [88, 73, 9.5],
        [72, 71, 14], [55, 73, 13.5], [43, 75, 10], [36, 78, 7.5], [31, 80, 5.6], [27, 82, 4.8],
    ]
    private static let awake: [Joint] = [
        [12, 82, 0.4], [20, 92, 1.8], [42, 96, 3], [68, 96, 4.5], [87, 90, 6.5], [84, 77, 10],
        [71, 69, 12], [59, 58, 11], [52, 45, 8], [53, 33, 6], [52, 23, 5], [45, 17, 4.6],
    ]
    // Shoulder, wrist, four finger tips, and where the skin meets the back.
    private static let foldedWing: [SIMD2<Double>] = [[53, 66], [60, 49], [99, 62], [94, 72], [85, 78], [74, 80], [62, 76]]
    private static let raisedWing: [SIMD2<Double>] = [[61, 53], [70, 14], [98, 12], [99, 33], [95, 50], [86, 63], [73, 64]]

    /// `wake` 0 is curled up asleep, 1 sits up. `flame` 0 to 1 is the length of its breath.
    static func drawSitting(_ context: GraphicsContext, palette: Palette, wake: Double, flame: Double = 0, breath: Double = 0) {
        var joints = zip(asleep, awake).map { $0 + ($1 - $0) * wake }
        for i in 5...8 { joints[i].z += breath * 0.7 }
        let wing = zip(foldedWing, raisedWing).map { $0 + ($1 - $0) * wake }
        let spine = Ribbon(joints)

        if wake >= 0.5 { drawWing(context, wing, palette) }
        for path in spine.spikes(from: 0.47, to: 0.97, count: 12, side: 1) { fill(context, path, palette.bone, palette) }
        fill(context, tailTip(spine), palette.bone, palette)
        fill(context, spine.path, palette.body, palette)

        // The front leg reaches down as the dragon sits up.
        let shoulder = joints[7], foot = SIMD2(44 + 1 * wake, 90.0)
        let leg = Ribbon([[shoulder.x - 2, shoulder.y + 4, 6], [shoulder.x - 9 * wake - 3, (shoulder.y + foot.y) / 2, 3.6],
                          [foot.x, foot.y - 3, 2.8], [foot.x - 7, foot.y + 0.5, 2]])
        if wake > 0.3 { fill(context, leg.path, palette.body, palette) }
        // Haunch and hind foot.
        fill(context, Ribbon([[76, 74, 9], [70, 82, 7.5], [66, 89, 3.6], [57, 90.5, 2.2]]).path, palette.body, palette)
        do {
            var chest = context
            chest.clip(to: spine.path)
            for t in stride(from: 0.60, through: 0.95, by: 0.035) {
                let (p, n, w) = spine.at(t)
                chest.stroke(Path { $0.move(to: point(p - n * w)); $0.addLine(to: point(p - n * w * 0.35)) },
                             with: .color(palette.belly), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
            }
        }
        // Folded over its back while it sleeps.
        if wake < 0.5 { drawWing(context, wing, palette) }
        let neck = joints[11]
        drawHead(context, at: SIMD2(neck.x, neck.y), angle: 4 - 8 * wake, isAwake: wake > 0.5, flame: flame, palette)
    }

    // MARK: Flying, facing right

    /// `flap` runs from -1, wings down, to 1, wings up.
    static func drawFlying(_ context: GraphicsContext, palette: Palette, flap: Double, flame: Double = 0) {
        let bob = -flap * 2
        let joints: [Joint] = [
            [2, 62, 0.4], [12, 66 - bob, 1.4], [25, 62, 2.4], [38, 56 + bob, 4.4], [51, 53 + bob, 6.2],
            [62, 50 + bob, 5.4], [70, 43 + bob, 3.6], [75, 36 + bob, 3], [81, 32 + bob, 3],
        ]
        let spine = Ribbon(joints), lift = flap * 0.8 + 0.2
        func wing(_ x: Double, _ size: Double) -> [SIMD2<Double>] {
            let shape: [SIMD2<Double>] = [[5, 0], [4, -27], [-24, -44], [-35, -27], [-34, -11], [-23, -1], [-9, 2]]
            return shape.map { [x + $0.x * size, 48 + bob + $0.y * size * lift + ($0.x < 0 ? -abs($0.x) * 0.12 : 0)] }
        }
        var far = context
        far.opacity = 0.65
        drawWing(far, wing(61, 0.85), palette)
        for path in spine.spikes(from: 0.12, to: 0.95, count: 12, side: -1) { fill(context, path, palette.bone, palette) }
        fill(context, tailTip(spine), palette.bone, palette)
        fill(context, Ribbon([[46, 57 + bob, 4], [38, 64 + bob, 2.4], [31, 66 + bob, 1]]).path, palette.body, palette)
        fill(context, spine.path, palette.body, palette)
        drawWing(context, wing(55, 1), palette)
        var head = context
        head.translateBy(x: 81, y: 32 + bob)
        head.scaleBy(x: -0.78, y: 0.78)
        drawHead(head, at: .zero, angle: -4, isAwake: true, flame: flame, palette)
    }

    // MARK: Parts

    private static func drawWing(_ context: GraphicsContext, _ w: [SIMD2<Double>], _ palette: Palette) {
        let skin = Path { p in
            p.move(to: point(w[0]))
            p.addQuadCurve(to: point(w[1]), control: point((w[0] + w[1]) / 2 + SIMD2(-4, 0)))
            p.addQuadCurve(to: point(w[2]), control: point((w[1] + w[2]) / 2 + (w[1] - w[0]) * 0.12))
            // The edge between two fingers is pulled in towards the wrist.
            for i in 3..<w.count { p.addQuadCurve(to: point(w[i]), control: point((w[i - 1] + w[i]) / 2 * 0.72 + w[1] * 0.28)) }
            p.closeSubpath()
        }
        fill(context, skin, palette.wing, palette)
        var bones = Path()
        bones.move(to: point(w[0]))
        bones.addQuadCurve(to: point(w[1]), control: point((w[0] + w[1]) / 2 + SIMD2(-4, 0)))
        for i in 2..<(w.count - 1) {
            bones.move(to: point(w[1]))
            bones.addQuadCurve(to: point(w[i]), control: point((w[1] + w[i]) / 2 + (w[1] - w[0]) * 0.12))
        }
        context.stroke(bones, with: .color(palette.bone), style: StrokeStyle(lineWidth: 1.7, lineCap: .round, lineJoin: .round))
    }

    /// Drawn facing left with the neck at the origin.
    private static func drawHead(
        _ context: GraphicsContext, at neck: SIMD2<Double>, angle: Double, isAwake: Bool, flame: Double, _ palette: Palette
    ) {
        var c = context
        c.translateBy(x: neck.x, y: neck.y)
        c.rotate(by: .degrees(angle))
        for horn in [Ribbon([[-3, -4, 2], [5, -9, 1.5], [15, -10, 0.2]]), Ribbon([[1, -1, 1.8], [8, -3, 1.2], [15, -1, 0.2]])] {
            fill(c, horn.path, palette.bone, palette)
        }
        let open = flame > 0 ? 1.0 : 0
        if flame > 0 {
            for (size, color) in [(1.0, palette.flame), (0.58, palette.flameCore)] {
                let l = 27 * flame * size, h = 7.5 * flame * size
                c.fill(Path { p in
                    p.move(to: CGPoint(x: -17, y: 3))
                    p.addCurve(to: CGPoint(x: -18 - l, y: 1), control1: CGPoint(x: -20 - l * 0.3, y: 3 - h), control2: CGPoint(x: -18 - l * 0.7, y: 4 - h * 0.6))
                    p.addQuadCurve(to: CGPoint(x: -18 - l * 0.62, y: 5), control: CGPoint(x: -18 - l * 0.75, y: 2.5))
                    p.addQuadCurve(to: CGPoint(x: -18 - l * 0.72, y: 4 + h), control: CGPoint(x: -18 - l * 0.55, y: 6 + h * 0.4))
                    p.addCurve(to: CGPoint(x: -17, y: 3), control1: CGPoint(x: -18 - l * 0.4, y: 4 + h * 1.1), control2: CGPoint(x: -19, y: 7))
                }, with: .color(color))
            }
        }
        let jaw = Path { p in
            p.move(to: CGPoint(x: 1, y: 1))
            p.addLine(to: CGPoint(x: -14, y: 2.5 + 3.5 * open))
            p.addQuadCurve(to: CGPoint(x: -12, y: 5 + 3 * open), control: CGPoint(x: -15.5, y: 4.5 + 3.5 * open))
            p.addQuadCurve(to: CGPoint(x: 2, y: 5), control: CGPoint(x: -4, y: 7 + open))
            p.closeSubpath()
        }
        fill(c, jaw, palette.body, palette)
        let skull = Path { p in
            p.move(to: CGPoint(x: 3, y: 3))
            p.addQuadCurve(to: CGPoint(x: -4, y: -6.5), control: CGPoint(x: 4, y: -5))
            p.addQuadCurve(to: CGPoint(x: -10, y: -3), control: CGPoint(x: -8, y: -6.5))
            p.addQuadCurve(to: CGPoint(x: -16, y: -3), control: CGPoint(x: -13, y: -1.5))
            p.addQuadCurve(to: CGPoint(x: -18.5, y: 1.5), control: CGPoint(x: -19.5, y: -3))
            p.addQuadCurve(to: CGPoint(x: -6, y: 2.5), control: CGPoint(x: -12, y: 3.5))
            p.closeSubpath()
        }
        fill(c, skull, palette.body, palette)
        let eye = isAwake
            ? Path { p in
                p.move(to: CGPoint(x: -8.6, y: -1.2))
                p.addQuadCurve(to: CGPoint(x: -3.6, y: -3.2), control: CGPoint(x: -6.4, y: -4))
                p.addQuadCurve(to: CGPoint(x: -8.6, y: -1.2), control: CGPoint(x: -4.8, y: -0.4))
            }
            : Path { p in
                p.move(to: CGPoint(x: -8.4, y: -1.8))
                p.addQuadCurve(to: CGPoint(x: -3.4, y: -1.8), control: CGPoint(x: -6, y: 0.6))
            }.strokedPath(StrokeStyle(lineWidth: 1.1, lineCap: .round))
        if palette.outline == nil {
            c.blendMode = .destinationOut
            c.fill(eye, with: .color(.white))
        } else {
            c.fill(eye, with: .color(isAwake ? palette.eye : Theme.ink))
        }
    }

    private static func tailTip(_ spine: Ribbon) -> Path {
        let (p, _, _) = spine.at(0), d = spine.direction(0), n = SIMD2(-d.y, d.x), corner: SIMD2<Double> = p - d * 0.5
        return Path { path in
            path.move(to: point(p - d * 6))
            path.addQuadCurve(to: point(p + d * 2 + n * 4), control: point(corner + n * 1.5))
            path.addLine(to: point(p + d * 1.2))
            path.addLine(to: point(p + d * 2 - n * 4))
            path.addQuadCurve(to: point(p - d * 6), control: point(corner - n * 1.5))
        }
    }

    private static func fill(_ context: GraphicsContext, _ path: Path, _ color: Color, _ palette: Palette) {
        if let outline = palette.outline {
            context.stroke(path, with: .color(outline), style: StrokeStyle(lineWidth: 1.6, lineJoin: .round))
        } else {
            // With one colour, a gap has to do the outline's work.
            var gap = context
            gap.blendMode = .destinationOut
            gap.stroke(path, with: .color(.white), style: StrokeStyle(lineWidth: 3.4, lineJoin: .round))
        }
        context.fill(path, with: .color(color))
    }

    fileprivate static func point(_ p: SIMD2<Double>) -> CGPoint { CGPoint(x: p.x, y: p.y) }
}

/// A smooth band through the given joints.
private struct Ribbon {
    private let samples: [SIMD3<Double>]

    init(_ joints: [DragonArt.Joint]) {
        samples = (0..<(joints.count - 1)).flatMap { i in
            let a = joints[max(i - 1, 0)], b = joints[i], c = joints[i + 1], d = joints[min(i + 2, joints.count - 1)]
            return (0..<12).map { step -> SIMD3<Double> in
                let t = Double(step) / 12, t2 = t * t, t3 = t2 * t
                // In small steps with their types: Xcode 26 gives up on longer sums of vectors.
                let a2: DragonArt.Joint = a * 2, b5: DragonArt.Joint = b * 5, c4: DragonArt.Joint = c * 4
                let b3: DragonArt.Joint = b * 3, c3: DragonArt.Joint = c * 3
                let square: DragonArt.Joint = a2 - b5 + c4 - d, cube: DragonArt.Joint = b3 - a - c3 + d
                var sum: DragonArt.Joint = b * 2
                sum += (c - a) * t
                sum += square * t2
                sum += cube * t3
                return sum * 0.5
            }
        } + [joints[joints.count - 1]]
    }

    func direction(_ i: Int) -> SIMD2<Double> {
        let a = samples[max(i - 1, 0)], b = samples[min(i + 1, samples.count - 1)]
        let d = SIMD2(b.x - a.x, b.y - a.y), length = (d * d).sum().squareRoot()
        return length > 0 ? d / length : [1, 0]
    }

    /// Centre, sideways direction and half thickness, `t` of the way along.
    func at(_ t: Double) -> (SIMD2<Double>, SIMD2<Double>, Double) {
        let i = Int(t * Double(samples.count - 1)), d = direction(i), s = samples[i]
        return ([s.x, s.y], [-d.y, d.x], max(s.z, 0))
    }

    var path: Path {
        let sides = samples.indices.map { i in at(min((Double(i) + 0.01) / Double(samples.count - 1), 1)) }
        let band = Path { p in
            p.addLines(sides.map { DragonArt.point($0.0 + $0.1 * $0.2) } + sides.reversed().map { DragonArt.point($0.0 - $0.1 * $0.2) })
            p.closeSubpath()
        }
        // Rounded at both ends.
        return [sides[0], sides[sides.count - 1]].reduce(band) { path, end in
            let (centre, _, radius) = end
            let box = CGRect(x: centre.x - radius, y: centre.y - radius, width: 2 * radius, height: 2 * radius)
            return path.union(Path(ellipseIn: box))
        }
    }

    func spikes(from: Double, to: Double, count: Int, side: Double) -> [Path] {
        (0..<count).map { i in
            let t = from + (to - from) * Double(i) / Double(count - 1)
            let (p, n, w) = at(t), size: Double = 1.6 + w * 0.32
            let along: SIMD2<Double> = SIMD2(n.y, -n.x) * size, out: SIMD2<Double> = n * side
            let base: SIMD2<Double> = p + out * (w - 0.8)
            let tip: SIMD2<Double> = base + out * (size * 1.25)
            return Path { path in
                path.move(to: DragonArt.point(base - along * 0.7))
                path.addLine(to: DragonArt.point(tip - along * 0.6))
                path.addLine(to: DragonArt.point(base + along * 0.7))
                path.closeSubpath()
            }
        }
    }
}
