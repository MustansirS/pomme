import SwiftUI

/// The cast of Eclipse: eight species, each from a world with its own light. They don't smile or wave.
/// A right answer makes their light flare, and a wrong one drains it.
enum AlienArt {
    /// The light a species, or a planet, is seen by.
    struct World {
        let light, back, body, deep: Color
        var from = 1.0

        func lit(_ c: GraphicsContext, power: Double = 1, unit: Double = 1) -> Lit {
            Lit(c: c, light: light, back: back, body: body, deep: deep, power: power, from: from, unit: unit)
        }
    }

    static let mind = World(light: hex(0xB69CFF), back: hex(0x4FD8FF), body: hex(0x2A1F52), deep: hex(0x07060F))
    static let ember = World(light: hex(0xFF6A3D), back: hex(0xFFD0A0), body: hex(0x3A1710), deep: hex(0x0A0505))
    static let gold = World(light: hex(0xFFD27A), back: hex(0xFFF3D6), body: hex(0x3A2C12), deep: hex(0x090704))
    static let sea = World(light: hex(0x4FF0E0), back: hex(0x3D7BFF), body: hex(0x0F4A55), deep: hex(0x041016))
    static let plains = World(light: hex(0xB8FF4A), back: hex(0x3DFFB0), body: hex(0x22350F), deep: hex(0x060A04))
    static let ice = World(light: hex(0xDFF0FF), back: hex(0x7FB4FF), body: hex(0x33465C), deep: hex(0x0A0F16))
    static let blood = World(light: hex(0xFF3355), back: hex(0xFF9A5A), body: hex(0x470B1C), deep: hex(0x0E0306), from: -1)
    static let sound = World(light: hex(0xFF6FC4), back: hex(0xFFB3A0), body: hex(0x4A1240), deep: hex(0x0F0410))
    static let crystal = hex(0xC3D6FF)

    enum Half { case ice, blood }

    /// `lift` 0 to 1 is how far the light flares, and `sway` -1 to 1 moves whatever drifts.
    struct State {
        let c: GraphicsContext
        let isSad: Bool
        let lift, sway: Double
        let blink: Bool
        var power: Double { isSad ? 0.38 : 1 + 0.6 * lift }
        /// For what is lit even in the dark, such as eyes.
        var glow: Double { blink ? 0.12 : isSad ? 0.45 : 1 }
    }

    /// The figures are drawn 260 wide and 320 tall, and shown in the cast's 100 × 100 square.
    static func state(_ context: GraphicsContext, mood: CastMember.Mood, lift: Double, sway: Double, blink: Bool) -> State {
        var c = context
        c.translateBy(x: 9.4, y: 0)
        c.scaleBy(x: 0.3125, y: 0.3125)
        return State(c: c, isSad: mood == .sad, lift: mood == .happy ? lift : 0, sway: sway, blink: blink)
    }

    private static func hex(_ value: Int) -> Color {
        Color(red: Double(value >> 16) / 255, green: Double(value >> 8 & 255) / 255, blue: Double(value & 255) / 255)
    }
    private static func path(_ text: String) -> Path { CharacterArt.path(text) }
    private static func mirrored(_ path: Path) -> Path { path.applying(CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: 260, ty: 0)) }
    private static func joined(_ paths: [Path]) -> Path { Path { p in paths.forEach { p.addPath($0) } } }
    private static func circle(_ x: Double, _ y: Double, _ r: Double) -> Path { Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)) }
    private static func polygon(_ spots: [(Double, Double)]) -> Path {
        Path { p in p.addLines(spots.map { CGPoint(x: $0.0, y: $0.1) }); p.closeSubpath() }
    }

    // MARK: The Archivist. Every word it hears becomes a star inside its skull.

    private static let shoulders = path("M130 238 C162 240 192 262 202 312 L58 312 C68 262 98 240 130 238 Z")
    private static let neck = path("M117 196 C120 222 116 240 106 252 L154 252 C144 240 140 222 143 196 Z")
    private static let skull = path("M130 6 C216 6 240 72 216 122 C202 152 180 168 164 194 C154 212 142 222 130 224 C118 222 106 212 96 194 C80 168 58 152 44 122 C20 72 44 6 130 6 Z")
    private static let leftEye = path("M68 138 C88 130 114 150 119 178 C98 182 74 166 68 138 Z")
    private static let stars: [(x: Double, y: Double, r: Double)] = [
        (96, 101, 1.3), (135, 87, 1.3), (111, 33, 1.8), (167, 77, 1.8), (194, 74, 1.8), (180, 93, 1.8), (90, 65, 2.6), (187, 63, 1.8), (123, 45, 1.8), (130, 105, 1.3),
        (107, 57, 2.6), (71, 56, 1.8), (60, 74, 1.3), (190, 47, 2.6), (157, 114, 2.6), (126, 122, 1.3), (156, 68, 1.3), (157, 99, 1.3), (121, 80, 1.8), (82, 75, 1.8),
        (136, 52, 1.8), (130, 65, 2.6), (173, 65, 1.8), (107, 112, 1.8), (134, 36, 1.3), (89, 47, 2.6), (170, 45, 1.3), (110, 94, 1.3), (75, 43, 2.6), (77, 91, 1.3)]
    private static let sky = joined(stars.map { circle($0.x, $0.y, $0.r) })
    private static let haloes = joined(stars.map { circle($0.x, $0.y, $0.r * 2.4) })
    /// Each star is linked to the two nearest.
    private static let links = Path { p in
        for (i, a) in stars.enumerated() {
            let near = stars.enumerated().filter { $0.offset != i }.map(\.element).sorted { hypot($0.x - a.x, $0.y - a.y) < hypot($1.x - a.x, $1.y - a.y) }
            for b in near.prefix(2) { p.move(to: CGPoint(x: a.x, y: a.y)); p.addLine(to: CGPoint(x: b.x, y: b.y)) }
        }
    }

    static func archivist(_ s: State) {
        let lit = mind.lit(s.c, power: s.power)
        lit.shape(shoulders)
        lit.shape(neck)
        lit.shape(skull, with: .radialGradient(Gradient(stops: [
            .init(color: hex(0x3A2B8C), location: 0), .init(color: hex(0x1A1444), location: 0.5), .init(color: hex(0x0A0818), location: 1)]),
            center: CGPoint(x: 130, y: 85), startRadius: 0, endRadius: 124))
        let seen = s.isSad ? 0.25 : 1.0
        s.c.stroke(links, with: .color(mind.back.opacity((0.45 + 0.4 * s.lift) * seen)), lineWidth: 0.9 + 0.7 * s.lift)
        var haze = s.c
        haze.addFilter(.blur(radius: 5))
        haze.fill(haloes, with: .color(mind.back.opacity((0.6 + 0.12 * s.sway) * seen)))
        s.c.fill(sky, with: .color(hex(0xEAFCFF).opacity(s.isSad ? 0.4 : 1)))
        // What you just learned: new, brighter stars.
        if s.lift > 0 {
            for (x, y, r) in [(148.0, 26.0, 5.0), (98, 80, 4), (176, 106, 4.4), (64, 64, 3.6), (143, 74, 4)] {
                mind.lit(s.c).spark(Star().path(in: CGRect(x: x, y: y, width: 0, height: 0).insetBy(dx: -r * 2.6 * s.lift, dy: -r * 2.6 * s.lift)), .white, s.lift)
            }
        }
        for (eye, x) in [(leftEye, 86.0), (mirrored(leftEye), 148)] {
            s.c.fill(eye, with: .color(hex(0x020106)))
            s.c.stroke(eye, with: .color(mind.light.opacity(0.55)), lineWidth: 1)
            if s.blink { s.c.fill(eye, with: .color(mind.body.opacity(0.9))); continue }
            var shine = s.c
            shine.translateBy(x: x, y: 148)
            shine.rotate(by: .degrees(32))
            shine.fill(Path(ellipseIn: CGRect(x: -7, y: -2.4, width: 14, height: 4.8)), with: .color(.white.opacity(s.isSad ? 0.3 : 0.8)))
        }
    }

    // MARK: The Sentinel. A walking slab of cracked rock, with lava showing through.

    private static let lava = joined([polygon([(82, 40), (122, 16), (172, 32), (190, 72), (212, 110), (218, 192), (190, 236), (108, 240), (72, 240), (38, 204), (34, 118), (62, 84)]),
                                      polygon([(68, 230), (106, 230), (100, 262), (72, 262)]), polygon([(142, 230), (188, 230), (186, 262), (146, 262)])])
    private static let rock = joined([
        // The brow, with the eyes in the crack below it.
        polygon([(80, 38), (122, 12), (174, 30), (194, 68), (160, 82), (141, 79), (127, 87), (98, 78), (60, 84)]),
        // The chest in uneven plates.
        polygon([(57, 92), (97, 91), (126, 100), (131, 131), (109, 175), (40, 163), (31, 118)]),
        polygon([(132, 99), (161, 95), (197, 78), (216, 110), (219, 149), (161, 139), (138, 127)]),
        polygon([(138, 137), (158, 147), (220, 157), (222, 194), (177, 205), (122, 195), (117, 178)]),
        polygon([(39, 171), (109, 183), (114, 200), (104, 242), (68, 243), (34, 205)]),
        polygon([(121, 203), (176, 213), (219, 202), (192, 239), (111, 242)]),
        // Legs like stumps.
        polygon([(64, 252), (84, 249), (107, 253), (113, 284), (108, 312), (52, 312), (56, 276)]),
        polygon([(141, 251), (166, 254), (190, 248), (201, 280), (206, 312), (135, 312), (136, 280)])])
    /// An arm is two boulders that hang beside the body.
    private static let leftArm = joined([polygon([(6, 96), (24, 84), (27, 126), (29, 172), (12, 180), (-6, 134)]),
                                         polygon([(2, 190), (31, 181), (38, 220), (23, 252), (-5, 240), (-8, 212)])])
    private static let rightArm = joined([polygon([(224, 92), (244, 98), (262, 142), (252, 184), (229, 176), (226, 134)]),
                                          polygon([(230, 186), (256, 194), (267, 234), (244, 258), (224, 234)])])
    private static let sentinelEyes = joined([polygon([(74, 86.5), (98, 80), (122, 89), (121, 95), (98, 88.5)]), polygon([(136, 88), (144, 81), (160, 84), (186, 74), (184, 80), (161, 92), (138, 95)])])
    private static let sparks = joined([circle(84, 26, 2.4), circle(150, 8, 1.8), circle(203, 44, 2.6), circle(46, 62, 1.8), circle(222, 70, 1.6), circle(20, 66, 2.2)])

    static func sentinel(_ s: State) {
        let heat = s.isSad ? 0.25 : 0.86 + 0.08 * s.sway + 0.14 * s.lift
        var haze = s.c
        haze.addFilter(.blur(radius: 6 + 5 * s.lift))
        haze.fill(lava, with: .color(ember.light.opacity(heat * (0.45 + 0.5 * s.lift))))
        s.c.fill(lava, with: .color(hex(0x260806)))
        s.c.fill(lava, with: .radialGradient(Gradient(colors: [hex(0xFFE2A0).opacity(heat), hex(0xFF7A35).opacity(heat), hex(0xC42A12).opacity(heat)]),
                                             center: CGPoint(x: 130, y: 140), startRadius: 6, endRadius: 130))
        let lit = ember.lit(s.c, power: s.power)
        lit.shape(rock)
        for (arm, side) in [(leftArm, -1.0), (rightArm, 1)] {
            // Heavy arms: they rise a little, and sag when the fire goes out.
            let up = s.isSad ? 10 : -26 * s.lift + 1.5 * side * s.sway
            lit.shape(arm.applying(CGAffineTransform(translationX: side * 3 * s.lift, y: up)))
        }
        lit.spark(sentinelEyes, hex(0xFFC46A), s.glow)
        if s.lift > 0 { lit.spark(sparks.applying(CGAffineTransform(translationX: 0, y: 30 - 40 * s.lift)), hex(0xFFA04A), s.lift) }
    }

    // MARK: The Sovereign. From a planet that orbits too close to its sun.

    private static let gown = path("M130 190 C137 226 150 250 206 312 L54 312 C110 250 123 226 130 190 Z")
    private static let longNeck = path("M124 126 C125 160 124 190 116 214 L144 214 C136 190 135 160 136 126 Z")
    private static let collars = joined([(168.0, 17.0), (180, 23), (193, 31)].map { y, w in
        path("M\(130 - w) \(y) C\(130 - w / 2) \(y + 9) \(130 + w / 2) \(y + 9) \(130 + w) \(y) C\(130 + w / 2) \(y + 17) \(130 - w / 2) \(y + 17) \(130 - w) \(y) Z")
    })
    private static let mask = path("M130 22 C150 22 157 52 151 84 C146 112 138 134 130 142 C122 134 114 112 109 84 C103 52 110 22 130 22 Z")
    private static let closedEyes = joined([path("M114 92 C119 97 124 98 128 97"), mirrored(path("M114 92 C119 97 124 98 128 97"))])

    static func sovereign(_ s: State) {
        let strength = s.isSad ? 0.28 : 1.0, middle = CGPoint(x: 130, y: 82)
        func ring(_ r: Double, _ width: Double, _ opacity: Double) {
            s.c.stroke(circle(130, 82, r), with: .color(gold.light.opacity(opacity * strength)), lineWidth: width)
        }
        if s.lift > 0 {
            s.c.fill(circle(130, 82, 82), with: .radialGradient(Gradient(colors: [gold.light.opacity(0.65 * s.lift), gold.light.opacity(0)]), center: middle, startRadius: 20, endRadius: 82))
        }
        ring(74, 1.2, 0.9)
        ring(66, 5 + 2 * s.lift, 1)
        ring(54, 0.7, 0.5)
        // The rays turn slowly, and shoot out for a right answer.
        s.c.stroke(Path { p in
            for i in 0..<36 {
                let angle = (Double(i) * 10 + 3 * s.sway) * .pi / 180
                let far = s.isSad ? 80.0 : (i % 3 == 0 ? 94 : 84) + s.lift * (i % 3 == 0 ? 20 : 12)
                p.move(to: CGPoint(x: 130 + 78 * cos(angle), y: 82 + 78 * sin(angle)))
                p.addLine(to: CGPoint(x: 130 + far * cos(angle), y: 82 + far * sin(angle)))
            }
        }, with: .color(gold.light.opacity(0.75 * strength)), lineWidth: 1.1 + 0.8 * s.lift)
        let lit = gold.lit(s.c, power: s.power)
        lit.shape(gown)
        lit.shape(longNeck)
        lit.shape(collars)
        lit.shape(mask)
        s.c.stroke(closedEyes, with: .color(gold.back.opacity(s.isSad ? 0.5 : 1)), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
        let r = 1 + 0.5 * s.lift
        lit.spark(polygon([(130, 60 - 12 * r), (130 + 4 * r, 60), (130, 60 + 12 * r), (130 - 4 * r, 60)]), gold.light, s.glow)
    }

    // MARK: The Drifter. Grew up in an ocean with no surface.

    private static let bell = path("M130 20 C206 20 238 84 230 134 C206 116 192 142 172 130 C160 146 142 146 130 132 C118 146 100 146 88 130 C68 142 54 116 30 134 C22 84 54 20 130 20 Z")
    private static let bellRings = joined([26.0, 46, 66].map { r in path("M\(130 - r) 118 C\(130 - r) \(112 - r * 1.1) \(130 + r) \(112 - r * 1.1) \(130 + r) 118") })
    /// Where each hangs, how far it curls, how thick it is and where it ends.
    private static let tentacles: [(x: Double, curl: Double, width: Double, end: Double)] = [
        (62, 12, 1.2, 303), (76, -17, 5, 288), (89, 10, 2.2, 303), (103, -11, 1.2, 299), (116, 18, 5, 259), (130, -12, 2.2, 301),
        (144, 17, 5, 264), (157, -10, 2.2, 270), (171, 9, 2.2, 315), (184, -18, 1.2, 265), (198, 19, 2.2, 272)]

    static func drifter(_ s: State) {
        let strength = s.isSad ? 0.4 : 1.0
        let shade = GraphicsContext.Shading.linearGradient(Gradient(stops: [
            .init(color: sea.light.opacity(0.85 * strength), location: 0), .init(color: (s.lift > 0.3 ? sea.light : sea.back).opacity(0.45 * strength), location: 0.6), .init(color: sea.back.opacity(0), location: 1)]),
            startPoint: CGPoint(x: 0, y: 130), endPoint: CGPoint(x: 0, y: 318))
        for t in tentacles {
            // They wave when happy and hang straight down when sad.
            let a = t.curl * (s.isSad ? 0.25 : 1 + 0.5 * s.lift) * (0.75 + 0.25 * s.sway), swing = 5 * s.sway
            s.c.stroke(Path { p in
                p.move(to: CGPoint(x: t.x, y: 124))
                let knee = CGPoint(x: t.x + a * 0.6 + swing, y: 240 - 8 * s.lift), bend = CGPoint(x: t.x - a * 1.4, y: 205)
                p.addCurve(to: knee, control1: CGPoint(x: t.x + a, y: 170), control2: bend)
                p.addCurve(to: CGPoint(x: t.x + a * 0.8 + (t.x - 130) * 0.12 - swing, y: max(t.end, 262)), control1: CGPoint(x: 2 * knee.x - bend.x, y: 2 * knee.y - bend.y - 12),
                           control2: CGPoint(x: t.x - a, y: max(t.end, 262) - 14))
            }, with: shade, style: StrokeStyle(lineWidth: t.width, lineCap: .round))
        }
        sea.lit(s.c, power: s.power).shape(bell, with: .radialGradient(Gradient(stops: [
            .init(color: hex(0x38ABA4).opacity(0.75 * strength), location: 0), .init(color: hex(0x14606E).opacity(0.65), location: 0.45), .init(color: hex(0x062028).opacity(0.9), location: 1)]),
            center: CGPoint(x: 130, y: 108), startRadius: 0, endRadius: 130))
        s.c.stroke(bellRings, with: .color(hex(0xB9FFF6).opacity(0.22 + 0.5 * s.lift)), lineWidth: 1.2 + s.lift)
        let r = 14 + 1.2 * s.sway + 7 * s.lift
        var haze = s.c
        haze.addFilter(.blur(radius: 14))
        haze.fill(circle(130, 96, 26 + 22 * s.lift), with: .color(sea.light.opacity(0.55 * strength)))
        sea.lit(s.c).spark(circle(130, 96, s.isSad ? 8 : r), sea.light, s.isSad ? 0.45 : 1)
    }

    // MARK: The Runner. Bred on endless plains, and never seen standing still.

    private static let blades = [
        path("M78 118 C118 118 176 132 252 116 C196 150 140 160 98 146 C86 140 80 130 78 118 Z"), path("M92 150 C134 170 186 176 256 160 C204 196 150 204 114 188 C102 178 94 164 92 150 Z"),
        path("M108 192 C146 208 188 212 246 202 C202 230 156 234 126 222 C116 214 110 204 108 192 Z")]
    private static let legs = [path("M114 226 C100 250 80 272 40 306 C84 294 122 268 144 234 Z"), path("M140 232 C158 254 196 276 250 288 C200 294 148 276 122 240 Z")]
    private static let runnerHead = path("M14 96 C20 60 92 26 250 34 C184 48 134 72 112 104 C96 128 54 130 32 118 C20 110 12 106 14 96 Z")
    private static let runnerEye = path("M28 92 C48 78 74 76 96 80 C78 91 52 98 30 97 Z")

    static func runner(_ s: State) {
        // Its own wind: longer when it races, gone when it stops.
        if !s.isSad {
            for (i, (x, y, length)) in [(150.0, 62.0, 100.0), (170, 88, 88), (186, 124, 80), (160, 178, 100), (190, 216, 76), (130, 262, 110)].enumerated() {
                let long = length * (1 + 0.12 * s.sway * (i.isMultiple(of: 2) ? 1 : -1)), thick = 1.6 + 1.6 * s.lift, from = x - 24 * s.lift
                s.c.fill(Path(CGRect(x: from, y: y, width: long + 24 * s.lift, height: thick)), with: .linearGradient(
                    Gradient(colors: [plains.light.opacity(0.8), plains.light.opacity(0)]), startPoint: CGPoint(x: from, y: 0), endPoint: CGPoint(x: from + long + 24 * s.lift, y: 0)))
            }
        }
        let lit = plains.lit(s.c, power: s.power)
        for (i, blade) in blades.enumerated() {
            // The blades ripple, spread when it races and hang when it stops.
            let turn = s.isSad ? 9.0 : (1.6 * s.sway - 3 * s.lift) * Double(i + 1) * 0.6
            let place = CGAffineTransform(translationX: 100, y: 130 + Double(i) * 35).rotated(by: turn * .pi / 180).translatedBy(x: -100, y: -130 - Double(i) * 35)
            lit.shape(blade.applying(place))
        }
        legs.forEach(lit.shape)
        lit.shape(runnerHead.applying(CGAffineTransform(translationX: -5 * s.lift, y: s.isSad ? 5 : 0)))
        lit.spark(runnerEye.applying(CGAffineTransform(translationX: -5 * s.lift, y: s.isSad ? 5 : 0)), plains.light, s.glow)
    }

    // MARK: The Mimic. Half ice moon, half impostor.

    private static let iceHalf = joined([path("M124 206 C92 212 50 230 40 312 L124 312 Z"), path("M124 18 C60 22 48 80 62 126 C74 164 102 190 124 200 Z")])
    private static let redHalf = joined([path("M137 218 L190 228 L222 268 L230 312 L137 312 Z"), path("M137 34 L176 46 L200 92 L190 128 L200 142 L164 190 L137 210 Z")])
    private static let shards = [polygon([(208, 58), (234, 70), (216, 92)]), polygon([(212, 112), (246, 122), (222, 140)]), polygon([(204, 160), (228, 176), (200, 190)]), polygon([(226, 30), (238, 34), (230, 46)])]
    private static let iceEye = path("M76 118 C88 108 104 112 114 122 C100 130 86 128 76 118 Z")
    private static let redEye = path("M146 128 L160 116 L164 124 L182 108 L170 134 L164 128 L152 138 Z")

    /// `shown` lights one half and leaves the other in the dark.
    static func mimic(_ s: State, shown: Half? = nil) {
        func power(_ half: Half) -> Double { shown == nil ? s.power : shown == half ? 1.35 + 0.5 * s.lift : 0.16 }
        func glow(_ half: Half) -> Double { shown == nil ? s.glow : shown == half ? (s.blink ? 0.12 : 1) : 0 }
        for (half, eye, world) in [(iceHalf, iceEye, ice), (redHalf, redEye, blood)] {
            let isIce = world.from > 0
            // The mask closes for a right answer, and comes apart for a wrong one.
            let apart = isIce ? 0 : s.isSad ? 9.0 : -4 * s.lift
            let place = CGAffineTransform(translationX: apart, y: isIce ? 0 : apart * 0.5)
            let lit = world.lit(s.c, power: power(isIce ? .ice : .blood))
            if shown == (isIce ? .ice : .blood) {
                var haze = s.c
                haze.addFilter(.blur(radius: 12))
                haze.fill(half.applying(place), with: .color(world.light.opacity(0.4)))
            }
            lit.shape(half.applying(place))
            if glow(isIce ? .ice : .blood) > 0 { lit.spark(eye.applying(place), nil, glow(isIce ? .ice : .blood)) }
        }
        let far = s.isSad ? 1.0 : shown == .blood ? 0.4 : -0.5 * s.lift
        let drift = joined(shards.enumerated().map { i, shard in
            shard.applying(CGAffineTransform(translationX: 14 * far + 1.5 * s.sway * (i.isMultiple(of: 2) ? 1 : -1), y: (Double(i % 3) - 0.6) * 16 * far + 2 * s.sway))
        })
        blood.lit(s.c, power: power(.blood)).shape(drift)
    }

    // MARK: The Architect. A mineral that learned to think.

    private static let faces = [0x86A9FF, 0x1F3D94, 0x2F55C4, 0x0A1433].map(hex), dullFaces = [0x3A4A72, 0x18244A, 0x22325E, 0x0A1024].map(hex)
    private static let flareFaces = [0xD6E4FF, 0x3A66E0, 0x5C8DFF, 0x16296A].map(hex)

    static func architect(_ s: State) {
        let colors = s.isSad ? dullFaces : s.lift > 0.5 ? flareFaces : faces
        func face(_ spots: [(Double, Double)], _ color: Color) {
            let shape = polygon(spots)
            s.c.fill(shape, with: .color(color))
            s.c.stroke(shape, with: .color(crystal.opacity(s.isSad ? 0.25 : 0.5 + 0.5 * s.lift)), style: StrokeStyle(lineWidth: 0.8 + 0.8 * s.lift, lineJoin: .round))
        }
        /// Four faces round one ridge.
        func gem(_ top: (Double, Double), _ left: (Double, Double), _ right: (Double, Double), _ middle: (Double, Double), _ bottom: (Double, Double), _ colors: [Color]) {
            face([top, left, middle], colors[0]); face([top, middle, right], colors[1]); face([left, middle, bottom], colors[2]); face([middle, right, bottom], colors[3])
        }
        face([(130, 300), (96, 308), (130, 316), (164, 308)], hex(0x0D1838).opacity(0.8))
        // The parts snap together for a right answer, and drift apart for a wrong one.
        let y = s.isSad ? 7.0 : -5 * s.lift + 2 * s.sway, h = s.isSad ? -2.0 : 4 * s.lift - 2 * s.sway
        gem((130, 176 + y), (54, 222 + y), (210, 216 + y), (150, 236 + y), (126, 298 + y), [colors[2], colors[1], colors[2].opacity(0.75), colors[3]])
        gem((130, 8 + h), (78, 88 + h), (182, 84 + h), (144, 100 + h), (130, 164 + h), colors)
        for (i, (x, y, size)) in [(24.0, 170.0, 13.0), (238, 160, 15), (34, 262, 7), (226, 268, 9), (206, 34, 6), (48, 48, 8)].enumerated() {
            let pull = s.isSad ? -0.10 : 0.26 * s.lift, drift = 4 * s.sway * (i.isMultiple(of: 2) ? 1 : -1)
            let x = x + (130 - x) * pull, y = y + (150 - y) * pull + drift
            gem((x, y - size * 1.5), (x - size, y), (x + size, y), (x + size * 0.25, y + size * 0.2), (x, y + size * 1.5), colors)
        }
        sea.lit(s.c).spark(polygon([(92, 92 + h), (138, 103 + h), (138, 107 + h), (93, 96 + h)]), crystal, s.glow)
    }

    // MARK: The Voice. No body at all, only sound you can see.

    /// Half the width of each line, from the top of its head down.
    private static let profile: [Double] = [18, 36, 47, 53, 56, 56, 54, 50, 44, 35, 24, 15, 12, 13, 26, 54, 72, 82, 88, 92, 94, 95, 96, 97, 97]

    static func voice(_ s: State) {
        let colors = [hex(0xFFE3F3), sound.light, hex(0x5A1650), hex(0x14051A)].map { $0.opacity(s.isSad ? 0.45 : 1) }
        for (i, half) in profile.enumerated() {
            let y = 12 + Double(i) * 12, wave = sin(Double(i) * 2.3 + 3 * s.sway)
            // Loud for a right answer; nearly silent for a wrong one.
            let w = half * (s.isSad ? 0.62 : 1 + 0.05 * wave) + 16 * s.lift * abs(wave)
            let x = 130 - w + (s.isSad ? 0 : 9 * sin(y / 19 + 0.5 * s.sway) + 4 * sin(y / 7))
            if i == 6 {
                // The bright line is where it speaks and sees.
                let line = Path(roundedRect: CGRect(x: x - 22, y: y, width: 2 * w + 44, height: 6), cornerRadius: 3)
                sound.lit(s.c).spark(line, hex(0xFF9AD6), s.glow)
                continue
            }
            s.c.fill(Path(roundedRect: CGRect(x: x, y: y, width: 2 * w, height: 6.5), cornerRadius: 3.2), with: .linearGradient(
                Gradient(stops: [.init(color: colors[0], location: 0), .init(color: colors[1], location: 0.12 + 0.25 * s.lift), .init(color: colors[2], location: 0.5 + 0.3 * s.lift), .init(color: colors[3], location: 1)]),
                startPoint: CGPoint(x: x, y: 0), endPoint: CGPoint(x: x + 2 * w, y: 0)))
        }
    }
}
