import SwiftUI

/// Movement in the drawings. Everything here holds still under Reduce Motion.
enum Motion {
    /// The app tests ask for still pictures, so they don't wait for animations.
    static let isStill = UserDefaults.standard.bool(forKey: "stillPictures")
}

/// Redraws its drawing with the time in seconds, or once if nothing should move.
struct Moving: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The moment shown when nothing moves.
    var still: Double
    let draw: (GraphicsContext, CGSize, Double) -> Void

    var body: some View {
        // Read here so that a new theme redraws the picture.
        let _ = Theme.look
        let holds = reduceMotion || Motion.isStill
        TimelineView(.animation(minimumInterval: 1 / 30, paused: holds)) { timeline in
            Canvas { context, size in
                draw(context, size, holds ? still : timeline.date.timeIntervalSinceReferenceDate)
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

/// The theme's home scene with twinkling stars, its mascot, or some bats, drones, gulls or small rays, passing now and then, and a guard while the gate is down.
struct LivingScene: View {
    var openness: Double

    var body: some View {
        SceneView(openness: openness).overlay {
            Moving(still: 3.6) { context, size, time in
                if Theme.look.isDark { Self.twinkle(context, size, time) }
                Self.fly(context, size, time)
                if case .nailedGate = ThemePack.current.scene { Self.standByGate(context, size, time) }
                if openness < 0.5 { Self.guardGate(context, size, time) }
            }
        }
        .clipped()
    }

    private static func guardGate(_ context: GraphicsContext, _ size: CGSize, _ time: Double) {
        // The temple's guard stands right before the dark doors, where he shows best.
        var (side, left) = (size.height * 0.27, size.height * 0.10)
        if case .temple = ThemePack.current.scene { (side, left) = (size.height * 0.38, size.height * -0.19) }
        // The Lord of Nails is as big as his gate, and sits beside it.
        if case .nailedGate = ThemePack.current.scene { (side, left) = (size.height * 0.556, size.height * 0.214) }
        var knight = context
        knight.translateBy(x: size.width / 2 + left, y: size.height * 0.955 - side)
        knight.scaleBy(x: side / 100, y: side / 100)
        CharacterArt.draw(ThemePack.current.guardian, knight, sway: sin(time * 1.6), blink: time.truncatingRemainder(dividingBy: 3.7) > 3.55)
    }

    /// The mascot of Cat King doesn't fly. It has always just been standing there.
    private static func standByGate(_ context: GraphicsContext, _ size: CGSize, _ time: Double) {
        let side = size.height * 0.40
        var cat = context
        cat.translateBy(x: size.width / 2 - size.height * 0.78, y: size.height * 0.955 - side)
        cat.scaleBy(x: side / 100, y: side / 100)
        CharacterArt.draw(.mascot, cat, sway: sin(time * 1.6))
    }

    private static func twinkle(_ context: GraphicsContext, _ size: CGSize, _ time: Double) {
        for (i, spot) in [(0.07, 0.16), (0.16, 0.38), (0.90, 0.12), (0.82, 0.33), (0.95, 0.46), (0.23, 0.07)].enumerated() {
            let glow = pow(max(0, sin(time * 0.9 + Double(i) * 1.9)), 3)
            context.fill(Star().path(in: CGRect(x: spot.0 * size.width, y: spot.1 * size.height, width: 0, height: 0)
                .insetBy(dx: -4 * glow, dy: -4 * glow)), with: .color(Theme.text.opacity(glow)))
        }
    }

    /// Crosses the sky in nine seconds, rests for nine, then comes back the other way.
    private static func fly(_ context: GraphicsContext, _ size: CGSize, _ time: Double) {
        let lap = time / 18, part = (lap - lap.rounded(.down)) * 2
        guard part < 1 else { return }
        let returning = Int(lap.rounded(.down)) % 2 != 0
        let onlyBats = if case .nailedGate = ThemePack.current.scene { true } else { false }
        if onlyBats || Int(lap.rounded(.down)) % 3 == 2 {
            for (i, spot) in [(0.0, 0.20), (0.09, 0.32), (-0.08, 0.36), (0.17, 0.16)].enumerated() {
                let r = 6.0 + Double(i % 2) * 2, x = (part * 1.4 - 0.2 + spot.0) * size.width
                let y = (spot.1 + 0.05 * sin(time * 2 + Double(i))) * size.height
                let hasGulls = switch ThemePack.current.scene { case .temple, .passage: true; default: false }
                if hasGulls {
                    // Gulls, gliding more than they flap.
                    let dip = 0.35 + 0.35 * sin(time * 5 + Double(i))
                    let gull = Path { p in
                        p.move(to: CGPoint(x: x - r, y: y - r * dip))
                        p.addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: x - r * 0.45, y: y - r * (0.3 + dip)))
                        p.addQuadCurve(to: CGPoint(x: x + r, y: y - r * dip), control: CGPoint(x: x + r * 0.45, y: y - r * (0.3 + dip)))
                    }
                    context.stroke(gull, with: .color(Theme.ink.opacity(0.75)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                    continue
                }
                if case .city = ThemePack.current.scene {
                    var drone = context
                    drone.translateBy(x: x - 1.6 * r, y: y - 1.6 * r)
                    drone.scaleBy(x: 0.032 * r, y: 0.032 * r)
                    CharacterArt.draw(.drone, drone, sway: sin(time * 9 + Double(i)))
                    continue
                }
                if case .monolith = ThemePack.current.scene {
                    var ray = context
                    ray.translateBy(x: x - 1.8 * r, y: y - 1.8 * r)
                    ray.scaleBy(x: 0.036 * r, y: 0.036 * r)
                    Theme.look.mascot.drawFlying(ray, beat: sin(time * 3 + Double(i)))
                    continue
                }
                context.fill(Bat(flap: sin(time * 13 + Double(i))).path(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)),
                             with: .color(onlyBats ? Theme.line : Theme.ink))
            }
            return
        }
        let span = size.width + 90, x = -45 + span * (returning ? 1 - part : part)
        var flyer = context
        flyer.translateBy(x: x, y: size.height * (0.30 - 0.10 * sin(part * .pi)) + 5 * sin(time * 1.7))
        flyer.scaleBy(x: returning ? -0.62 : 0.62, y: 0.62)
        flyer.translateBy(x: -50, y: -50)
        Theme.look.mascot.drawFlying(flyer, beat: sin(time * 6))
    }
}

/// The theme's mascot on the ground. Changes of `wake` and `flame` can be animated.
struct SittingMascot: View, Animatable {
    var wake: Double
    var flame: Double = 0

    nonisolated var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(wake, flame) }
        set { (wake, flame) = (newValue.first, newValue.second) }
    }

    init(wake: Double, flame: Double = 0) { (self.wake, self.flame) = (wake, flame) }

    var body: some View {
        let (wake, flame) = (wake, flame)
        Moving(still: 0) { context, size, time in
            var mascot = context
            let side = min(size.width, size.height)
            mascot.translateBy(x: (size.width - side) / 2, y: size.height - side)
            mascot.scaleBy(x: side / 100, y: side / 100)
            let flicker = flame > 0 ? flame * (0.92 + 0.08 * sin(time * 17)) : 0
            Theme.look.mascot.drawSitting(mascot, wake: wake, show: flicker, breath: sin(time * 1.6))
        }
    }
}

/// How far the session has come, with the mascot flying at the front. It beats only while it moves.
struct MascotProgress: View, Animatable {
    var done: Double
    let total: Double

    nonisolated var animatableData: Double {
        get { done }
        set { done = newValue }
    }

    init(done: Double, total: Double) { (self.done, self.total) = (done, total) }

    var body: some View {
        let _ = Theme.look
        let (done, total) = (done, total)
        Canvas { context, size in
            let track = CGRect(x: 14, y: size.height / 2 + 8, width: size.width - 28, height: 4)
            let reach = track.width * min(max(done / max(total, 1), 0), 1)
            context.fill(Path(roundedRect: track, cornerRadius: 2), with: .color(Theme.line.opacity(0.3)))
            context.fill(Path(roundedRect: CGRect(x: track.minX, y: track.minY, width: reach, height: 4), cornerRadius: 2),
                         with: .color(Theme.good))
            context.translateBy(x: track.minX + reach, y: track.midY - 13)
            context.scaleBy(x: 0.34, y: 0.34)
            context.translateBy(x: -52, y: -50)
            Theme.look.mascot.drawFlying(context, beat: cos(done * 4 * .pi))
        }
    }
}

/// A handful of stars, or something fitting the host, thrown outwards once for a right answer.
struct StarBurst: View {
    let host: CastMember
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress = 0.0

    var body: some View {
        Burst(progress: progress, host: host)
            .onAppear {
                guard !reduceMotion, !Motion.isStill else { return }
                withAnimation(.easeOut(duration: 0.9)) { progress = 1 }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private struct Burst: View, Animatable {
        var progress: Double
        let host: CastMember
        nonisolated var animatableData: Double {
            get { progress }
            set { progress = newValue }
        }
        init(progress: Double, host: CastMember) { (self.progress, self.host) = (progress, host) }

        var body: some View {
            let (progress, host) = (progress, host)
            Canvas { context, size in
                guard progress > 0, progress < 1 else { return }
                for i in 0..<11 {
                    let angle = Double(i) / 11 * 2 * .pi + 0.3, far = (i.isMultiple(of: 2) ? 1.0 : 0.65) * progress
                    let r = (i.isMultiple(of: 3) ? 8.0 : 5) * (1 - progress)
                    let spot = CGPoint(x: size.width / 2 + cos(angle) * far * size.width / 2,
                                       y: size.height / 2 + sin(angle) * far * size.height / 2)
                    let color = [Theme.good, Theme.action, Theme.accent][i % 3]
                    let box = CGRect(x: spot.x - r, y: spot.y - r, width: 2 * r, height: 2 * r)
                    // The variation selector keeps these signs from turning into emoji.
                    let sign: String? = switch host {
                    case .bard, .dj, .apollo: "\u{266A}"
                    case .queen, .idol, .aphrodite: "\u{2665}\u{FE0E}"
                    case .werewolf: "\u{263E}\u{FE0E}"
                    default: nil
                    }
                    if let sign {
                        context.draw(Text(sign).font(.system(size: 2.6 * r)).foregroundStyle(color), at: spot)
                    } else if host == .vampire {
                        context.fill(Bat(flap: cos(progress * 20)).path(in: box.insetBy(dx: -r * 0.6, dy: -r * 0.6)), with: .color(color))
                    } else {
                        context.fill(Star().path(in: box), with: .color(color))
                    }
                }
            }
        }
    }
}

/// Four points, like the stars in an old map's margin.
struct Star: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            let middle = CGPoint(x: r.midX, y: r.midY)
            p.move(to: CGPoint(x: r.midX, y: r.minY))
            for tip in [CGPoint(x: r.maxX, y: r.midY), CGPoint(x: r.midX, y: r.maxY), CGPoint(x: r.minX, y: r.midY), CGPoint(x: r.midX, y: r.minY)] {
                p.addQuadCurve(to: tip, control: middle)
            }
        }
    }
}

/// `flap` runs from -1, wings down, to 1, wings up.
struct Bat: Shape {
    var flap = 0.0

    func path(in r: CGRect) -> Path {
        func at(_ x: Double, _ y: Double) -> CGPoint {
            CGPoint(x: r.midX + x * r.width / 2, y: r.midY + (y - flap * abs(x) * 0.55) * r.height / 2)
        }
        return Path { p in
            p.move(to: at(0, -0.12))
            p.addLine(to: at(0.12, -0.38))
            p.addLine(to: at(0.18, -0.1))
            p.addQuadCurve(to: at(1, -0.3), control: at(0.55, -0.55))
            p.addQuadCurve(to: at(0.62, 0.2), control: at(0.78, -0.12))
            p.addQuadCurve(to: at(0.28, 0.22), control: at(0.45, 0))
            p.addLine(to: at(0, 0.5))
            p.addLine(to: at(-0.28, 0.22))
            p.addQuadCurve(to: at(-0.62, 0.2), control: at(-0.45, 0))
            p.addQuadCurve(to: at(-1, -0.3), control: at(-0.78, -0.12))
            p.addQuadCurve(to: at(-0.18, -0.1), control: at(-0.55, -0.55))
            p.addLine(to: at(-0.12, -0.38))
            p.closeSubpath()
        }
    }
}
