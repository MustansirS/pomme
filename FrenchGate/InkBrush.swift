import SwiftUI

/// Lines pulled with a brush, for the Transhumans theme: they swell, thin and waver, the same way every time.
enum InkBrush {
    static let ink = Color(red: 0.078, green: 0.071, blue: 0.063), paper = Color(red: 0.965, green: 0.949, blue: 0.914)
    static let hot = Color(red: 0.957, green: 0.349, blue: 0.227), sunny = Color(red: 1, green: 0.788, blue: 0.157)

    /// "Random" numbers that depend only on the seed.
    private struct Wobble {
        var state: UInt64
        init(seed: Int) {
            state = UInt64(truncatingIfNeeded: seed &* 7919 &+ 13)
            _ = next(0, 1)
        }
        mutating func next(_ low: Double, _ high: Double) -> Double {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return low + (high - low) * Double(state >> 33) / Double(1 << 31)
        }
    }

    static func line(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double, width: Double, seed: Int) -> Path {
        var wobble = Wobble(seed: seed)
        let dx = x2 - x1, dy = y2 - y1, length = max(hypot(dx, dy), 0.01), count = max(3, Int(length / 7))
        var up: [CGPoint] = [], down: [CGPoint] = []
        for i in 0...count {
            let along = Double(i) / Double(count), end = i == 0 || i == count ? 0.55 : 1
            let drift = wobble.next(-0.22, 0.22) * min(width, 1.6), half = width / 2 * end * wobble.next(0.75, 1.2)
            let x = x1 + dx * along - dy / length * drift, y = y1 + dy * along + dx / length * drift
            up.append(CGPoint(x: x - dy / length * half, y: y + dx / length * half))
            down.append(CGPoint(x: x + dy / length * half, y: y - dx / length * half))
        }
        return Path { p in
            p.addLines(up + down.reversed())
            p.closeSubpath()
        }
    }

    /// The four edges of a box, each a stroke that runs a little past the corners.
    static func box(_ box: CGRect, width: Double, seed: Int) -> Path {
        let corners = [(box.minX, box.minY), (box.maxX, box.minY), (box.maxX, box.maxY), (box.minX, box.maxY)], past = width * 0.35
        return Path { p in
            for i in 0..<4 {
                let (a, b) = (corners[i], corners[(i + 1) % 4]), length = max(hypot(b.0 - a.0, b.1 - a.1), 0.01)
                let (x, y) = ((b.0 - a.0) / length * past, (b.1 - a.1) / length * past)
                p.addPath(line(a.0 - x, a.1 - y, b.0 + x, b.1 + y, width: width, seed: seed + i))
            }
        }
    }

    /// A box with edges that waver, as if drawn freehand. `seed` keeps its fill and its border alike.
    static func plate(_ box: CGRect, seed: Int) -> Path {
        var wobble = Wobble(seed: seed)
        let corners = [(box.minX, box.minY), (box.maxX, box.minY), (box.maxX, box.maxY), (box.minX, box.maxY)]
        var spots: [CGPoint] = []
        for i in 0..<4 {
            let (a, b) = (corners[i], corners[(i + 1) % 4]), count = max(2, Int(max(abs(b.0 - a.0), abs(b.1 - a.1)) / 24))
            for step in 0..<count {
                let along = Double(step) / Double(count), drift = wobble.next(0, 1.8)
                // Always inwards, so that nothing is cut off.
                let (x, y) = (a.0 + (b.0 - a.0) * along, a.1 + (b.1 - a.1) * along)
                spots.append(CGPoint(x: x + (i == 3 ? drift : i == 1 ? -drift : 0), y: y + (i == 0 ? drift : i == 2 ? -drift : 0)))
            }
        }
        return Path { p in
            p.addLines(spots)
            p.closeSubpath()
        }
    }
}

/// The mascot of Transhumans: a robot that never stops leaping. While it is away, someone reads in an armchair.
enum RoboArt {
    static func drawSitting(_ context: GraphicsContext, wake: Double, spark: Double = 0, breath: Double = 0) {
        if wake < 1 {
            var reader = context
            reader.opacity = 1 - max(wake, 0)
            reader.translateBy(x: 48, y: 99)
            reader.scaleBy(x: 1 - 0.006 * breath, y: 1 + 0.010 * breath)
            PictureArt.draw("armchair", reader, in: CGRect(x: -44, y: -78, width: 88, height: 78))
        }
        guard wake > 0 else { return }
        var robot = context
        robot.opacity = min(wake, 1)
        if spark > 0 {
            for i in 0..<9 {
                let angle = Double(i) / 9 * 2 * .pi + 0.35, near = 42.0, far = near + 9 * spark * (0.85 + 0.15 * breath * (i.isMultiple(of: 2) ? 1 : -1))
                robot.fill(InkBrush.line(50 + cos(angle) * near, 50 + sin(angle) * near, 50 + cos(angle) * far, 50 + sin(angle) * far, width: 2.2, seed: 40 + i),
                           with: .color(InkBrush.ink))
            }
        }
        // It drops in from above as it wakes.
        robot.translateBy(x: 50, y: 50 - 18 * (1 - wake) + 1.6 * breath)
        robot.rotate(by: .degrees(1.5 * breath - 4 * spark))
        PictureArt.draw("robo", robot, in: CGRect(x: -45, y: -46, width: 90, height: 92))
    }

    static func drawFlying(_ context: GraphicsContext, beat: Double) {
        var robot = context
        robot.translateBy(x: 50, y: 48 - 4 * beat)
        robot.rotate(by: .degrees(-6 * beat))
        PictureArt.draw("robo", robot, in: CGRect(x: -50, y: -50, width: 100, height: 100))
    }
}
