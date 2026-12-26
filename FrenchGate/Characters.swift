import SwiftUI

/// Everyone who can host a section, in any theme, each drawn in a 100 × 100 square. `Dragon.swift` and `ChatBot.swift` have the mascots.
enum CastMember: CaseIterable {
    case wizard, knight, queen, ghost, werewolf, vampire, fairy, witch, bard
    case hacker, robot, idol, drone, biker, android, engineer, dj
    /// The android with one side of its face lit up.
    case androidHuman, androidMachine
    case socrates, hercules, aphrodite, poseidon, hermes, perseus, medusa, hephaestus, apollo, ares
    case archivist, sentinel, sovereign, drifter, runner, mimic, architect, voice
    /// The mimic with one half of its mask lit up.
    case mimicTrue, mimicFalse
    case reader, courier, shopper, gardener, sprinter, masked, friend, tinkerers, caller, lookout
    case astronomer, rook, wanderer, devil, rocketeer, catKing, hare, shaman, dreamer, nailLord
    /// The theme's own creature.
    case mascot

    enum Mood { case calm, happy, sad }

    /// Aliens react with their light, and stay on the ground.
    var isAlien: Bool {
        switch self {
        case .archivist, .sentinel, .sovereign, .drifter, .runner, .mimic, .mimicTrue, .mimicFalse, .architect, .voice: true
        default: false
        }
    }

    /// Those with nothing to stand on.
    var floats: Bool { [.ghost, .drone, .hermes, .drifter, .architect, .rocketeer].contains(self) }

    /// Its name in Myths.xcassets, Ink.xcassets or Nails.xcassets, for those who are pictures rather than drawings.
    var picture: String? {
        switch self {
        case .socrates, .hercules, .aphrodite, .poseidon, .hermes, .perseus, .medusa, .hephaestus, .apollo, .ares,
             .reader, .courier, .shopper, .gardener, .sprinter, .masked, .friend, .tinkerers, .caller, .lookout,
             .astronomer, .rook, .wanderer, .devil, .rocketeer, .catKing, .hare, .shaman, .dreamer, .nailLord: "\(self)"
        default: nil
        }
    }
}

/// The colours the cast is painted with.
struct CastColors {
    var skin, blush, gold, steel, darkSteel, wood, plum, indigo, rose, wine, white, coal, sage, fur: Color
}

enum CharacterArt {
    private static var colors: CastColors { ThemePack.current.castColors }
    private static var skin: Color { colors.skin }
    private static var blush: Color { colors.blush }
    private static var gold: Color { colors.gold }
    private static var steel: Color { colors.steel }
    private static var darkSteel: Color { colors.darkSteel }
    private static var wood: Color { colors.wood }
    private static var plum: Color { colors.plum }
    private static var indigo: Color { colors.indigo }
    private static var rose: Color { colors.rose }
    private static var wine: Color { colors.wine }
    private static var white: Color { colors.white }
    private static var coal: Color { colors.coal }
    private static var sage: Color { colors.sage }
    private static var fur: Color { colors.fur }

    /// `lift` 0 to 1 raises the arms, `sway` -1 to 1 rocks whatever hangs or floats, and `blink` closes the eyes.
    static func draw(_ character: CastMember, _ context: GraphicsContext, mood: CastMember.Mood = .calm,
                     lift: Double = 0, sway: Double = 0, blink: Bool = false) {
        if case .nailedGate = ThemePack.current.scene { NailedGateView.drawGlow(context) }
        if let picture = character.picture { return drawPicture(picture, context, mood: mood, lift: lift, sway: sway) }
        if character.isAlien {
            let state = AlienArt.state(context, mood: mood, lift: lift, sway: sway, blink: blink)
            switch character {
            case .archivist: AlienArt.archivist(state)
            case .sentinel: AlienArt.sentinel(state)
            case .sovereign: AlienArt.sovereign(state)
            case .drifter: AlienArt.drifter(state)
            case .runner: AlienArt.runner(state)
            case .mimicTrue: AlienArt.mimic(state, shown: .ice)
            case .mimicFalse: AlienArt.mimic(state, shown: .blood)
            case .architect: AlienArt.architect(state)
            case .voice: AlienArt.voice(state)
            default: AlienArt.mimic(state)
            }
            return
        }
        let pen = Pen(c: context, mood: mood, lift: lift, sway: sway, blink: blink)
        switch character {
        case .wizard: wizard(pen)
        case .knight: knight(pen)
        case .queen: queen(pen)
        case .ghost: ghost(pen)
        case .werewolf: werewolf(pen)
        case .vampire: vampire(pen)
        case .fairy: fairy(pen)
        case .witch: witch(pen)
        case .bard: bard(pen)
        case .robot: robot(pen)
        case .hacker: hacker(pen)
        case .idol: idol(pen)
        case .drone: drone(pen)
        case .biker: biker(pen)
        case .android: android(pen)
        case .androidHuman: android(pen, lit: .left)
        case .androidMachine: android(pen, lit: .right)
        case .engineer: engineer(pen)
        case .dj: dj(pen)
        case .socrates, .hercules, .aphrodite, .poseidon, .hermes, .perseus, .medusa, .hephaestus, .apollo, .ares: break
        case .reader, .courier, .shopper, .gardener, .sprinter, .masked, .friend, .tinkerers, .caller, .lookout: break
        case .astronomer, .rook, .wanderer, .devil, .rocketeer, .catKing, .hare, .shaman, .dreamer, .nailLord: break
        case .archivist, .sentinel, .sovereign, .drifter, .runner, .mimic, .mimicTrue, .mimicFalse, .architect, .voice: break
        case .mascot:
            Theme.look.mascot.drawSitting(context, wake: mood == .sad ? 0 : 1, show: mood == .happy ? 0.6 + 0.4 * lift : 0, breath: sway)
        }
    }

    /// A picture has one face, so its mood shows in how it stands: it leans and grows, or droops and pales.
    private static func drawPicture(_ name: String, _ context: GraphicsContext, mood: CastMember.Mood, lift: Double, sway: Double) {
        var figure = context
        figure.translateBy(x: 50, y: 99)
        figure.rotate(by: .degrees(mood == .sad ? 7 : mood == .happy ? 5 * sway : 0.8 * sway))
        let tall = (mood == .sad ? 0.94 : 1) + 0.008 * sway
        figure.scaleBy(x: 1 + 0.03 * lift, y: tall + 0.03 * lift)
        if mood == .sad { figure.addFilter(.saturation(0.45)) }
        PictureArt.draw(name, figure, in: CGRect(x: -47, y: -93, width: 94, height: 93))
    }

    // MARK: The cast

    private static func wizard(_ p: Pen) {
        p.arm(.right, sleeve: indigo, hand: skin) { hand in
            // A staff with a glowing star.
            p.line([(hand.x, hand.y - 34), (hand.x, 97)], wood, 3)
            p.glow(hand.x, hand.y - 38, 9, gold)
            p.fill(star(hand.x, hand.y - 38, 8), gold)
        }
        p.robe(indigo, trim: gold)
        p.arm(.left, sleeve: indigo, hand: skin)
        p.head(skin)
        // The beard hides the mouth's lower edge.
        p.fill("M31 45 C28 66 40 84 50 88 C60 84 72 66 69 45 C64 52 58 53 50 50 C42 53 36 52 31 45 Z", white)
        p.face(y: 40, mouth: false)
        p.fill("M50 50 C44 46 37 49 35 55 C42 57 48 55 50 51 C52 55 58 57 65 55 C63 49 56 46 50 50 Z", white)
        // His beard hides his mouth, so his hat and brows do the sulking.
        let sad = p.mood == .sad
        p.hat(indigo, band: gold, tip: sad ? (84 + p.sway, 15) : (64 + 3 * p.sway, 0))
        if sad { p.line([(37, 34.5), (44, 32)], white, 2.2); p.line([(63, 34.5), (56, 32)], white, 2.2) }
        p.fill(star(46, 17, 3.4), gold)
        p.fill(star(56, sad ? 14 : 11, 2.2), gold)
    }

    private static func witch(_ p: Pen) {
        p.fill("M29 38 C22 56 24 72 28 78 L40 74 L40 40 Z M71 38 C78 56 76 72 72 78 L60 74 L60 40 Z", Color(red: 0.88, green: 0.46, blue: 0.38))
        p.arm(.right, sleeve: plum, hand: skin) { hand in
            // A bubbling potion.
            p.fill(circle(hand.x, hand.y - 9, 8), sage)
            p.fill("M\(hand.x - 3) \(hand.y - 23) h6 v8 h-6 Z", white)
            p.dot(hand.x - 2, hand.y - 10, 1.6, white)
            p.dot(hand.x + 3, hand.y - 7, 1.1, white)
            p.dot(hand.x + 2 * p.sway, hand.y - 28, 1.8, sage)
            p.dot(hand.x + 4 - 2 * p.sway, hand.y - 33, 1.2, sage)
        }
        p.robe(plum, trim: sage)
        p.arm(.left, sleeve: plum, hand: skin)
        p.head(skin)
        p.fill("M31 42 C32 28 44 26 50 28 C42 32 37 36 34 44 Z M69 42 C68 28 56 26 50 28 C58 32 63 36 66 44 Z", Color(red: 0.88, green: 0.46, blue: 0.38))
        p.face(y: 44)
        p.hat(plum, band: sage, tip: (34 - 3 * p.sway, 1))
    }

    private static func knight(_ p: Pen) {
        p.arm(.right, sleeve: steel, hand: darkSteel) { hand in
            p.fill("M\(hand.x - 2.6) \(hand.y - 6) V\(hand.y - 38) L\(hand.x) \(hand.y - 44) L\(hand.x + 2.6) \(hand.y - 38) V\(hand.y - 6) Z", white)
            p.line([(hand.x - 8, hand.y - 5), (hand.x + 8, hand.y - 5)], gold, 3.4)
            p.line([(hand.x, hand.y - 4), (hand.x, hand.y + 5)], wood, 3)
        }
        p.fill("M36 68 C30 78 30 92 31 97 L69 97 C70 92 70 78 64 68 Z", steel)
        p.fill("M41 70 L59 70 L61 97 L39 97 Z", rose)
        p.fill(star(50, 82, 6), gold, outlined: false)
        // The plume streams from the helmet.
        p.fill("M50 20 C46 4 66 \(2 + 2 * p.sway) \(80 + 2 * p.sway) \(12 + 2 * p.sway) C70 12 66 18 64 26 Z", rose)
        p.fill("M29 44 C28 24 38 17 50 17 C62 17 72 24 71 44 C71 58 64 66 50 67 C36 66 29 58 29 44 Z", steel)
        p.fill("M34 38 C40 34 60 34 66 38 L65 54 C58 59 42 59 35 54 Z", skin)
        p.face(y: 44, spread: 7.5, small: true)
        // The visor is pushed up.
        p.fill("M29 38 C32 26 68 26 71 38 C62 32 38 32 29 38 Z", darkSteel)
        p.line([(50, 18), (50, 28)], darkSteel, 2.4)
        p.arm(.left, sleeve: steel, hand: darkSteel)
        p.fill(shield(24, 82, 11), indigo)
        p.fill(star(24, 81, 5), gold, outlined: false)
    }

    private static func queen(_ p: Pen) {
        let hair = Color(red: 0.45, green: 0.26, blue: 0.30)
        p.fill("M30 36 C20 50 22 74 30 82 L70 82 C78 74 80 50 70 36 Z", hair)
        p.arm(.right, sleeve: rose, hand: skin) { hand in
            p.line([(hand.x, hand.y - 20), (hand.x, hand.y + 14)], gold, 3)
            p.fill(circle(hand.x, hand.y - 23, 5), sage)
        }
        p.robe(rose, trim: white)
        p.arm(.left, sleeve: rose, hand: skin)
        p.head(skin)
        p.fill("M31 44 C30 26 42 24 50 26 C58 24 70 26 69 44 C66 36 58 33 50 31 C42 33 34 36 31 44 Z", hair)
        p.face(y: 44, lashes: true)
        p.fill("M34 26 L31 9 L41 17 L50 5 L59 17 L69 9 L66 26 C58 22 42 22 34 26 Z", gold)
        for (x, y, color) in [(50.0, 18.0, wine), (40, 20, sage), (60, 20, sage)] { p.dot(x, y, 2, color) }
        for (x, y) in [(31.0, 9.0), (50, 5), (69, 9)] { p.fill(circle(x, y, 2.3), white) }
        for x in [41.0, 47, 53, 59] { p.dot(x, 69.5 + (abs(x - 50) < 4 ? 1.5 : 0), 1.7, gold) }
    }

    private static func ghost(_ p: Pen) {
        let s = 2.5 * p.sway, sheet = Color(red: 0.88, green: 0.90, blue: 1.0)
        p.glow(50, 52, 34, Theme.accent)
        for (side, x) in [(-1.0, 27.0), (1, 73)] {
            let y = 62 - 26 * p.lift
            p.fill(limb(x - side * 6, 56, x + side * 8, y, 6), sheet)
        }
        p.fill("M24 48 C24 22 36 10 50 10 C64 10 76 22 76 48 L\(78 + s) 88 C\(74 + s) 95 \(70 + s) 95 \(66 + s) 88 C\(62 + s) 82 \(58 + s) 84 \(55 + s) 90 C\(52 + s) 96 \(47 + s) 95 \(44 + s) 89 C\(41 + s) 83 \(37 + s) 83 \(33 + s) 89 C\(30 + s) 95 \(25 + s) 94 \(22 + s) 87 Z", sheet)
        p.face(y: 40, spread: 9)
        // A little bow tie, for good manners.
        p.fill("M50 64 L40 59 V70 Z M50 64 L60 59 V70 Z", rose)
        p.fill(circle(50, 64.5, 2.6), rose)
    }

    private static func werewolf(_ p: Pen) {
        let light = Color(red: 0.78, green: 0.74, blue: 0.84)
        p.fill("M66 88 C84 92 92 \(78 + 4 * p.sway) 88 \(66 + 5 * p.sway) C82 74 76 76 66 78 Z", fur)
        p.arm(.right, sleeve: fur, hand: fur, claws: true)
        p.fill("M35 66 C28 78 29 92 31 97 L69 97 C71 92 72 78 65 66 Z", fur)
        // A torn waistcoat.
        p.fill("M37 68 C31 78 31 88 32 94 L37 90 L40 95 L44 90 L46 74 Z M63 68 C69 78 69 88 68 94 L63 90 L60 95 L56 90 L54 74 Z", sage)
        p.arm(.left, sleeve: fur, hand: fur, claws: true)
        p.fill("M31 34 L26 7 L45 22 Z M69 34 L74 7 L55 22 Z", fur)
        p.fill("M33 26 L30 14 L40 22 Z M67 26 L70 14 L60 22 Z", blush, outlined: false)
        p.fill("M50 19 C64 19 71 28 71 38 L78 46 L71 48 L75 57 L66 57 C61 66 56 69 50 69 C44 69 39 66 34 57 L25 57 L29 48 L22 46 L29 38 C29 28 36 19 50 19 Z", fur)
        p.fill("M50 43 C40 43 36 51 38 57 C41 65 46 67 50 67 C54 67 59 65 62 57 C64 51 60 43 50 43 Z", light, outlined: false)
        p.eyes(y: 38, spread: 9, color: gold)
        p.fill("M45 45 C47 43 53 43 55 45 C55 49 52 51 50 51 C48 51 45 49 45 45 Z", coal, outlined: false)
        p.mouth(y: 57, width: 7, fangs: true)
    }

    private static func vampire(_ p: Pen) {
        let pale = Color(red: 0.87, green: 0.87, blue: 0.97)
        // The cape spreads as the arms go up.
        let w = 14 * p.lift
        p.fill("M34 62 L\(16 - w) \(80 - 24 * p.lift) L\(20 - w * 0.6) 97 L\(80 + w * 0.6) 97 L\(84 + w) \(80 - 24 * p.lift) L66 62 Z", wine)
        p.arm(.right, sleeve: coal, hand: pale)
        p.fill("M36 66 C31 78 31 92 32 97 L68 97 C69 92 69 78 64 66 Z", coal)
        p.fill("M43 67 L57 67 L52 92 L48 92 Z", white)
        p.fill("M50 72 L42 68 V77 Z M50 72 L58 68 V77 Z", wine)
        p.arm(.left, sleeve: coal, hand: pale)
        // The high collar.
        p.fill("M50 72 L30 66 L21 40 L34 52 Z M50 72 L70 66 L79 40 L66 52 Z", wine)
        p.fill("M31 42 L23 34 L32 50 Z M69 42 L77 34 L68 50 Z", pale)
        p.head(pale)
        p.fill("M31 42 C28 20 42 16 50 16 C58 16 72 20 69 42 C66 36 63 32 59 30 L50 40 L41 30 C37 32 34 36 31 42 Z", coal)
        p.face(y: 45, iris: wine, fangs: true)
    }

    private static func fairy(_ p: Pen) {
        // Wings that flutter a little.
        for s in [-1.0, 1] {
            var wing = p.c
            wing.translateBy(x: 50 + s * 8, y: 70)
            wing.rotate(by: .degrees(s * (4 * p.sway + 8 * p.lift)))
            for (box, tilt) in [(CGRect(x: -9, y: -42, width: 18, height: 42), 52.0), (CGRect(x: -7, y: -28, width: 14, height: 28), 100)] {
                var part = wing
                part.rotate(by: .degrees(s * tilt))
                part.stroke(Path(ellipseIn: box), with: .color(Theme.ink), lineWidth: 2.6)
                part.fill(Path(ellipseIn: box), with: .color(Color(red: 0.74, green: 0.90, blue: 0.96)))
                part.fill(Path(ellipseIn: box.insetBy(dx: 4, dy: 8)), with: .color(white.opacity(0.7)))
            }
        }
        // Long hair behind the shoulders.
        p.fill("M31 36 C25 50 27 64 33 69 L67 69 C73 64 75 50 69 36 Z", gold)
        p.arm(.right, sleeve: sage, hand: skin) { hand in
            p.line([(hand.x, hand.y + 3), (hand.x + 3, hand.y - 19)], wood, 2)
            p.glow(hand.x + 3, hand.y - 23, 8, gold)
            p.fill(star(hand.x + 3, hand.y - 23, 7), gold)
        }
        p.robe(sage, trim: white)
        p.arm(.left, sleeve: sage, hand: skin)
        p.head(skin)
        p.fill("M31 44 C28 24 42 19 50 19 C58 19 72 24 69 44 C66 36 60 32 54 30 C48 35 38 36 31 44 Z", gold)
        p.face(y: 45, lashes: true)
        // A wreath of flowers.
        for (x, y) in [(35.0, 28.0), (42, 23.5), (50, 22), (58, 23.5), (65, 28)] {
            p.fill(circle(x, y, 3), x == 42 || x == 58 ? rose : white)
            p.dot(x, y, 1.1, gold)
        }
    }

    private static func bard(_ p: Pen) {
        let hair = Color(red: 0.90, green: 0.66, blue: 0.40), leaf = Color(red: 0.36, green: 0.58, blue: 0.54)
        p.fill("M31 36 C26 48 27 58 32 62 L68 62 C73 58 74 48 69 36 Z", hair)
        p.robe(leaf, trim: gold)
        p.head(skin)
        p.fill("M31 44 C31 30 40 26 50 27 C62 26 69 32 69 44 C64 38 58 35 46 35 C39 35 34 38 31 44 Z", hair)
        p.face(y: 45)
        // A feathered cap.
        p.fill("M66 22 C72 6 84 \(4 + 2 * p.sway) 90 \(3 + 3 * p.sway) C88 14 80 22 68 26 Z", rose)
        p.fill("M28 31 C28 14 46 8 58 12 C70 15 74 22 73 29 C60 24 42 25 28 31 Z", leaf)
        p.fill("M27 32 C40 24 62 23 74 29 C73 33 72 34 71 34 C60 29 42 30 29 36 Z", gold)
        // The lute, strummed by the right hand.
        p.line([(59, 80), (86, 62)], wood, 5)
        p.line([(84, 59), (90, 65)], wood, 4)
        p.fill("M62 78 C64 90 50 99 38 95 C28 91 28 80 38 76 C48 73 54 70 62 78 Z", Color(red: 0.80, green: 0.56, blue: 0.38))
        p.dot(46, 85, 4, coal)
        p.line([(38, 87), (86, 62)], white, 0.9, outlined: false)
        p.fill(limb(66, 70, 78, 69, 4), leaf)
        p.fill(circle(79, 68, 3.8), skin)
        p.fill(limb(35, 71, 42 + 2 * p.sway, 84 - 6 * p.lift, 4), leaf)
        p.fill(circle(43 + 2 * p.sway, 85 - 6 * p.lift, 3.8), skin)
    }

    private static func robot(_ p: Pen) {
        // An antenna whose light swings.
        p.line([(50, 24), (50 + 3 * p.sway, 10)], darkSteel, 2.6)
        p.glow(50 + 3 * p.sway, 9, 7, gold)
        p.fill(circle(50 + 3 * p.sway, 9, 3.6), gold)
        p.arm(.right, sleeve: darkSteel, hand: steel)
        p.fill("M34 68 L66 68 L70 97 L30 97 Z", steel)
        p.fill("M41 74 L59 74 L59 88 L41 88 Z", indigo)
        p.line([(44, 81), (47.5, 81), (49.5, 77), (52, 85), (54, 81), (56.5, 81)], sage, 1.6, outlined: false)
        p.arm(.left, sleeve: darkSteel, hand: steel)
        for x in [27.0, 73] { p.fill(circle(x, 44, 5), darkSteel) }
        p.fill("M36 22 L64 22 L71 29 L71 60 L64 67 L36 67 L29 60 L29 29 Z", steel)
        // The face is a screen.
        p.fill("M37 31 L63 31 L66 34 L66 56 L63 59 L37 59 L34 56 L34 34 Z", coal)
        p.led(y: 41.5, spread: 8)
    }

    private static func hacker(_ p: Pen) {
        p.arm(.right, sleeve: plum, hand: skin) { hand in
            // A small screen floats above one hand.
            p.glow(hand.x, hand.y - 18, 12, sage)
            p.fill("M\(hand.x - 10) \(hand.y - 26) h20 v14 h-20 Z", coal)
            for (row, width) in [(0.0, 11.0), (1, 7), (2, 13)] {
                p.line([(hand.x - 7, hand.y - 22.5 + 3.4 * row), (hand.x - 7 + width, hand.y - 22.5 + 3.4 * row)], sage, 1.3, outlined: false)
            }
        }
        p.fill("M36 66 C29 78 28 90 28 97 L72 97 C72 90 71 78 64 66 Z", plum)
        p.line([(50, 72), (50, 97)], rose, 1.8, outlined: false)
        p.arm(.left, sleeve: plum, hand: skin)
        // The hood goes round the head, with a bright lining.
        p.fill("M50 12 C28 12 22 32 24 50 C25 62 34 70 50 72 C66 70 75 62 76 50 C78 32 72 12 50 12 Z", plum)
        p.fill("M50 20 C35 20 30 32 31 46 C32 58 40 66 50 66 C60 66 68 58 69 46 C70 32 65 20 50 20 Z", rose, outlined: false)
        p.fill("M50 23 C38 23 33 33 34 46 C35 57 42 64 50 64 C58 64 65 57 66 46 C67 33 62 23 50 23 Z", skin, outlined: false)
        p.fill("M34 38 C36 26 44 23 50 23 C58 23 64 27 66 38 C60 32 54 34 48 30 C46 35 40 36 34 38 Z", coal, outlined: false)
        p.face(y: 45, spread: 7.5)
        // Glasses pushed up a little, tinted by the screen.
        for x in [42.5, 57.5] { p.c.stroke(circle(x, 45, 6), with: .color(sage), lineWidth: 1.6) }
        p.line([(48.5, 45), (51.5, 45)], sage, 1.6, outlined: false)
        // Drawstrings.
        for side in [-1.0, 1] { p.line([(50 + side * 7, 70), (50 + side * (8 + p.sway * side), 82)], white, 1.6, outlined: false) }
    }

    private static func idol(_ p: Pen) {
        // Twin tails of bright hair, tied with lights.
        for s in [-1.0, 1] {
            let end = 50 + s * (39 + 2 * p.sway * s)
            p.fill("M\(50 + s * 16) 28 C\(50 + s * 44) 26 \(50 + s * 46) 62 \(end) 88 C\(50 + s * 30) 80 \(50 + s * 26) 54 \(50 + s * 14) 42 Z", rose)
        }
        p.arm(.right, sleeve: white, hand: skin) { hand in
            p.line([(hand.x, hand.y + 4), (hand.x, hand.y - 11)], coal, 3.6)
            p.fill(circle(hand.x, hand.y - 14, 4.4), steel)
        }
        p.robe(indigo, trim: sage)
        p.arm(.left, sleeve: white, hand: skin)
        p.head(skin)
        p.fill("M30 46 C27 24 40 18 50 18 C60 18 73 24 70 46 C68 37 65 33 61 31 C57 34 53 33 50 29 C47 33 43 34 39 31 C35 33 32 37 30 46 Z", rose)
        for x in [31.0, 69] { p.fill(circle(x, 28, 4), sage) }
        p.face(y: 45)
        p.fill(star(61, 25, 4.4), gold)
    }

    private static func drone(_ p: Pen) {
        // Two rotors, blurred as they spin.
        for s in [-1.0, 1] {
            let x = 50 + s * 34, tilt = 3 * p.lift
            p.line([(50 + s * 20, 46), (x, 34 - tilt)], darkSteel, 4)
            p.c.fill(Path(ellipseIn: CGRect(x: x - 17, y: 24.5 - tilt, width: 34, height: 6)), with: .color(sage.opacity(0.35)))
            p.line([(x - 13 * p.sway, 27.5 - tilt), (x + 13 * p.sway, 27.5 - tilt)], white, 1.8, outlined: false)
            p.fill("M\(x - 4) \(29 - tilt) h8 v7 h-8 Z", steel)
        }
        // It carries a map pin in its claws.
        for s in [-1.0, 1] { p.line([(50 + s * 10, 66), (50 + s * 13, 76), (50 + s * 6, 81)], darkSteel, 2.6) }
        p.fill("M50 97 C44 90 42 87 42 83 C42 78 46 75 50 75 C54 75 58 78 58 83 C58 87 56 90 50 97 Z", rose)
        p.dot(50, 83, 2.8, white)
        p.fill("M24 48 C24 32 36 26 50 26 C64 26 76 32 76 48 C76 62 64 69 50 69 C36 69 24 62 24 48 Z", steel)
        p.fill("M31 47 C31 37 40 34 50 34 C60 34 69 37 69 47 C69 57 60 61 50 61 C40 61 31 57 31 47 Z", coal)
        p.led(y: 45, spread: 9)
        p.dot(50, 30, 1.8, p.mood == .sad ? rose : gold)
    }

    private static func biker(_ p: Pen) {
        // A scarf streams behind.
        p.fill("M40 66 C28 60 20 \(70 + 4 * p.sway) 6 \(62 + 5 * p.sway) C10 72 8 74 4 \(78 + 4 * p.sway) C20 80 30 78 42 74 Z", gold)
        p.arm(.right, sleeve: coal, hand: rose)
        p.fill("M36 66 C29 78 29 90 30 97 L70 97 C71 90 71 78 64 66 Z", coal)
        p.line([(50, 70), (50, 97)], steel, 1.6, outlined: false)
        p.line([(35, 82), (43, 79)], rose, 2.2, outlined: false)
        p.line([(65, 82), (57, 79)], rose, 2.2, outlined: false)
        p.arm(.left, sleeve: coal, hand: rose)
        p.fill("M38 64 C44 70 56 70 62 64 L63 70 C56 76 44 76 37 70 Z", gold)
        p.fill("M27 43 C26 22 38 13 50 13 C62 13 74 22 73 43 C73 58 65 67 50 67 C35 67 27 58 27 43 Z", indigo)
        // A lightning stripe over the top.
        p.fill("M46 13 L54 13 L52 20 L56 20 L48 31 L50 23 L45 23 Z", gold, outlined: false)
        p.fill("M32 37 C40 32 60 32 68 37 L67 54 C60 60 40 60 33 54 Z", skin)
        p.face(y: 44, spread: 8, small: true)
        // The visor, pushed up and shining.
        p.fill("M29 36 C33 25 67 25 71 36 C62 30 38 30 29 36 Z", sage)
    }

    /// Its left half, as you look at it, seems human. The right half is the machine. `lit` picks one out and dims the other.
    private static func android(_ p: Pen, lit: Side? = nil) {
        let light = lit == .left ? sage : rose
        if let lit { p.glow(50 + lit.rawValue * 17, 44, 21, light) }
        p.arm(.right, sleeve: coal, hand: steel)
        p.fill("M36 66 C31 78 31 92 32 97 L68 97 C69 92 69 78 64 66 Z", coal)
        p.fill("M43 67 L57 67 L52 90 L48 90 Z", white)
        p.fill("M48.4 70 L51.6 70 L53 86 L50 90 L47 86 Z", rose)
        p.arm(.left, sleeve: coal, hand: skin)
        p.head(skin)
        // Half of the face is only a mask, and it is off.
        p.fill("M50 24 C61 24 69 28 69 42 C69 56 61 65 50 65 L53 58 L49 51 L53 44 L49 36 Z", darkSteel)
        p.fill("M31 42 C28 22 40 16 50 16 L51 30 C42 30 36 34 31 42 Z", plum)
        p.line([(56, 30), (63, 34)], steel, 1.4, outlined: false)
        p.line([(58, 57), (64, 53)], steel, 1.4, outlined: false)
        for (x, y) in [(56.0, 30.0), (64, 53)] { p.dot(x, y, 1.5, steel) }
        p.face(y: 44, mouth: false)
        p.fill(circle(58, 44, 5), coal, outlined: false)
        if p.mood == .happy || p.blink { p.line([(55, 45), (58, p.mood == .happy ? 42 : 45), (61, 45)], rose, 1.8, outlined: false) }
        else { p.glow(58, 44, 4.5, rose); p.dot(58, 44, 2.7, rose) }
        p.mouth(y: 55, width: 5)
        guard let lit else { return }
        let human = "M50 16 C40 16 28 22 31 42 C31 56 39 65 50 65 L53 58 L49 51 L53 44 L49 36 Z"
        let machine = "M50 24 C61 24 69 28 69 42 C69 56 61 65 50 65 L53 58 L49 51 L53 44 L49 36 Z"
        p.fill(lit == .left ? machine : human, coal.opacity(0.62), outlined: false)
        let edge = lit == .left ? "M50 16 C40 16 28 22 31 42 C31 56 39 65 50 65" : "M50 24 C61 24 69 28 69 42 C69 56 61 65 50 65"
        p.c.stroke(path(edge), with: .color(light), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
    }

    private static func engineer(_ p: Pen) {
        p.fill(circle(50, 15, 9), sage)
        p.arm(.right, sleeve: white, hand: skin) { hand in
            // Code that hangs in the air.
            p.glow(hand.x, hand.y - 18, 11, sage)
            for s in [-1.0, 1] {
                p.line([(hand.x + s * 4, hand.y - 25), (hand.x + s * 9, hand.y - 18), (hand.x + s * 4, hand.y - 11)], sage, 2.4, outlined: false)
            }
            p.dot(hand.x, hand.y - 18 + p.sway, 1.7, gold)
        }
        p.robe(white, trim: steel)
        p.fill("M43 65 L57 65 L50 78 Z", indigo)
        p.arm(.left, sleeve: white, hand: skin)
        p.head(skin)
        p.fill("M31 45 C28 24 42 19 50 19 C58 19 72 24 69 45 C66 37 62 34 50 34 C38 34 34 37 31 45 Z", sage)
        // Goggles, pushed up.
        p.line([(31, 29), (69, 29)], coal, 3)
        for x in [42.0, 58] { p.fill(circle(x, 28, 6.4), steel); p.dot(x, 28, 4, gold); p.dot(x + 1.4, 26.6, 1.1, white) }
        p.face(y: 46)
    }

    private static func dj(_ p: Pen) {
        p.arm(.right, sleeve: rose, hand: skin)
        p.fill("M36 66 C29 78 29 90 30 97 L70 97 C71 90 71 78 64 66 Z", rose)
        p.head(skin)
        // Spiked hair, and headphones that glow.
        p.fill("M32 40 L28 24 L37 27 L38 13 L47 21 L53 8 L58 20 L68 13 L66 26 L74 25 L68 40 C64 33 58 31 50 31 C42 31 36 33 32 40 Z", gold)
        p.c.stroke(path("M28 44 C26 14 74 14 72 44"), with: .color(Theme.ink), style: StrokeStyle(lineWidth: 6.4, lineCap: .round))
        p.c.stroke(path("M28 44 C26 14 74 14 72 44"), with: .color(indigo), style: StrokeStyle(lineWidth: 3.8, lineCap: .round))
        for x in [27.0, 73] { p.fill("M\(x - 5) 39 h10 v15 h-10 Z", indigo); p.dot(x, 46.5, 2.8, sage) }
        p.face(y: 45)
        // The decks, with one hand on a record.
        p.fill("M16 80 L84 80 L88 97 L12 97 Z", coal)
        for (x, turn) in [(31.0, 1.0), (69, -1)] {
            p.fill(Path(ellipseIn: CGRect(x: x - 12, y: 80, width: 24, height: 13)), darkSteel)
            p.dot(x, 86.5, 2.4, turn > 0 ? sage : gold)
            p.line([(x + 4 * turn * p.sway, 84.5), (x + 9 * turn * p.sway, 83)], white, 1, outlined: false)
        }
        for (i, x) in [44.0, 48, 52, 56].enumerated() {
            p.line([(x, 93), (x, 90 - 4 * abs(p.sway + Double(i % 2) * 0.6 - 0.3))], sage, 2, outlined: false)
        }
        p.fill(limb(37, 71, 27 + 2 * p.sway, 82 - 14 * p.lift, 4.6), rose)
        p.fill(circle(26 + 2 * p.sway, 83 - 15 * p.lift, 4.2), skin)
    }

    // MARK: Shared parts

    fileprivate enum Side: Double { case left = -1, right = 1 }

    fileprivate struct Pen {
        let c: GraphicsContext, mood: CastMember.Mood, lift: Double, sway: Double, blink: Bool

        func fill(_ path: Path, _ color: Color, outlined: Bool = true) {
            if outlined { c.stroke(path, with: .color(Theme.ink), style: StrokeStyle(lineWidth: 2.6, lineJoin: .round)) }
            c.fill(path, with: .color(color))
        }

        func fill(_ drawing: String, _ color: Color, outlined: Bool = true) { fill(CharacterArt.path(drawing), color, outlined: outlined) }

        func dot(_ x: Double, _ y: Double, _ r: Double, _ color: Color) { fill(circle(x, y, r), color, outlined: false) }

        func line(_ points: [(Double, Double)], _ color: Color, _ width: Double, outlined: Bool = true) {
            let path = Path { $0.addLines(points.map { CGPoint(x: $0.0, y: $0.1) }) }
            let style = { StrokeStyle(lineWidth: $0, lineCap: .round, lineJoin: .round) }
            if outlined { c.stroke(path, with: .color(Theme.ink), style: style(width + 2.6)) }
            c.stroke(path, with: .color(color), style: style(width))
        }

        func glow(_ x: Double, _ y: Double, _ r: Double, _ color: Color) {
            c.fill(circle(x, y, r * 1.6), with: .radialGradient(
                Gradient(colors: [color.opacity(0.55), color.opacity(0)]), center: CGPoint(x: x, y: y), startRadius: 0, endRadius: r * 1.6))
        }

        func head(_ color: Color) {
            fill(circle(30.5, 47, 3.4), color)
            fill(circle(69.5, 47, 3.4), color)
            fill("M31 42 C31 28 39 24 50 24 C61 24 69 28 69 42 C69 56 61 65 50 65 C39 65 31 56 31 42 Z", color)
        }

        func robe(_ color: Color, trim: Color) {
            fill("M38 64 C30 74 26 88 25 97 L75 97 C74 88 70 74 62 64 Z", color)
            fill("M25.4 93 L25 97 L75 97 L74.6 93 Z", trim, outlined: false)
            line([(50, 68), (50, 92)], trim, 1.8, outlined: false)
        }

        func arm(_ side: Side, sleeve: Color, hand: Color, claws: Bool = false, holding: ((x: Double, y: Double)) -> Void = { _ in }) {
            let s = side.rawValue, x = 50 + s * (30 + 2 * lift), y = 82 - 24 * lift
            holding((x, y))
            fill(limb(50 + s * 14, 71, x - s * 2, y - 1, 5), sleeve)
            fill(circle(x, y, 4.6), hand)
            if claws { for d in [-2.6, 0, 2.6] { line([(x + d, y - 3), (x + d * 1.3, y - 7)], white, 1.2, outlined: false) } }
        }

        func hat(_ color: Color, band: Color, tip: (Double, Double)) {
            fill("M34 27 C40 18 \(tip.0 - 14) 6 \(tip.0) \(tip.1) C\(tip.0 - 2) 10 62 16 66 27 Z", color)
            fill("M33.6 28 C36 22 38 21 39 20 C46 23 56 23 63 20 C64 21 65 23 66.4 28 Z", band)
            fill("M18 30 C28 21 72 21 82 30 C76 36 64 33 50 33 C36 33 24 36 18 30 Z", color)
        }

        func face(y: Double, spread: Double = 8, small: Bool = false, mouth shown: Bool = true, lashes: Bool = false,
                  iris: Color? = nil, fangs: Bool = false) {
            for s in [-1.0, 1] {
                c.fill(circle(50 + s * (spread + 5), y + 6.5, small ? 2.2 : 3), with: .color(blush.opacity(0.45)))
                if lashes, !closed { line([(50 + s * (spread + 2), y - 3), (50 + s * (spread + 5), y - 5)], coal, 1.3, outlined: false) }
            }
            eyes(y: y, spread: spread, color: iris ?? coal)
            if shown { mouth(y: y + (small ? 8 : 10), width: small ? 4.5 : 6, fangs: fangs) }
        }

        /// A face made of lights, on a screen.
        func led(y: Double, spread: Double) {
            let glow = mood == .sad ? rose : sage
            for x in [50 - spread, 50 + spread] {
                switch mood {
                case .happy: line([(x - 4, y + 2.5), (x, y - 1.5), (x + 4, y + 2.5)], glow, 2.6, outlined: false)
                default: line(blink ? [(x - 3, y + 0.5), (x + 3, y + 0.5)] : [(x, y - 2.5), (x, y + 2.5)], glow, blink ? 2 : 4.6, outlined: false)
                }
            }
            let bend = mood == .sad ? -3.0 : mood == .happy ? 4 : 1.5
            line([(44, y + 10), (47, y + 10 + bend), (53, y + 10 + bend), (56, y + 10)], glow, 1.8, outlined: false)
        }

        private var closed: Bool { blink || mood == .happy }

        func eyes(y: Double, spread: Double, color: Color) {
            for s in [-1.0, 1] {
                let x = 50 + s * spread
                if closed {
                    // Happy eyes curve up, a blink curves down.
                    let bend = mood == .happy ? -4.0 : 2
                    stroke("M\(x - 3.4) \(y + 1) Q\(x) \(y + 1 + bend * 1.4) \(x + 3.4) \(y + 1)", 1.9)
                } else {
                    let ink = color == coal ? coal : color
                    c.fill(Path(ellipseIn: CGRect(x: x - 2.9, y: y - 3.8, width: 5.8, height: 7.6)), with: .color(ink))
                    if color != coal { c.fill(Path(ellipseIn: CGRect(x: x - 1.4, y: y - 2.2, width: 2.8, height: 4.8)), with: .color(coal)) }
                    c.fill(circle(x + 1, y - 1.7, 1.1), with: .color(.white))
                }
                if mood == .sad { stroke("M\(x - s * 3.6) \(y - 8.4) L\(x + s * 3.4) \(y - 6)", 1.6) }
            }
        }

        func mouth(y: Double, width w: Double, fangs: Bool = false) {
            switch mood {
            case .calm: stroke("M\(50 - w * 0.7) \(y) Q50 \(y + 3.2) \(50 + w * 0.7) \(y)", 1.7)
            case .sad: stroke("M\(50 - w * 0.6) \(y + 2.4) Q50 \(y - 1.6) \(50 + w * 0.6) \(y + 2.4)", 1.7)
            case .happy: c.fill(path("M\(50 - w) \(y - 1) Q50 \(y + 1) \(50 + w) \(y - 1) Q\(50 + w * 0.7) \(y + 7) 50 \(y + 7) Q\(50 - w * 0.7) \(y + 7) \(50 - w) \(y - 1) Z"), with: .color(wine))
            }
            if fangs {
                for s in [-1.0, 1] {
                    let x = 50 + s * w * 0.5, top = mood == .sad ? y + 0.6 : y + (mood == .calm ? 1.6 : 0)
                    c.fill(path("M\(x - 1.4) \(top) L\(x + 1.4) \(top) L\(x) \(top + 3.6) Z"), with: .color(.white))
                }
            }
        }

        private func stroke(_ drawing: String, _ width: Double) {
            c.stroke(path(drawing), with: .color(coal), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }
    }

    fileprivate static func circle(_ x: Double, _ y: Double, _ r: Double) -> Path {
        Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
    }

    fileprivate static func limb(_ x0: Double, _ y0: Double, _ x1: Double, _ y1: Double, _ r: Double) -> Path {
        Path { $0.move(to: CGPoint(x: x0, y: y0)); $0.addLine(to: CGPoint(x: x1, y: y1)) }
            .strokedPath(StrokeStyle(lineWidth: 2 * r, lineCap: .round))
    }

    private static func shield(_ x: Double, _ y: Double, _ r: Double) -> Path {
        path("M\(x - r) \(y - r) Q\(x) \(y - r * 1.35) \(x + r) \(y - r) C\(x + r) \(y + r * 0.4) \(x + r * 0.6) \(y + r) \(x) \(y + r * 1.3) C\(x - r * 0.6) \(y + r) \(x - r) \(y + r * 0.4) \(x - r) \(y - r) Z")
    }

    private static func star(_ x: Double, _ y: Double, _ r: Double) -> Path {
        Path { p in
            for i in 0..<10 {
                let angle = Double(i) * .pi / 5 - .pi / 2, length = i.isMultiple(of: 2) ? r : r * 0.45
                let spot = CGPoint(x: x + cos(angle) * length, y: y + sin(angle) * length)
                if i == 0 { p.move(to: spot) } else { p.addLine(to: spot) }
            }
            p.closeSubpath()
        }
    }

    /// Reads the drawing commands M, L, H, V, C, Q and Z, plus lowercase h and v.
    static func path(_ text: String) -> Path {
        var tokens: [Substring] = []
        var rest = text[...]
        while let first = rest.first {
            if first == " " || first == "," { rest.removeFirst(); continue }
            if first.isLetter { tokens.append(rest.prefix(1)); rest.removeFirst(); continue }
            let number = rest.prefix { !$0.isWhitespace && $0 != "," && !($0.isLetter && $0 != "e") }
            tokens.append(number)
            rest = rest.dropFirst(number.count)
        }
        var i = 0
        func next() -> Double { defer { i += 1 }; return Double(tokens[i]) ?? 0 }
        func spot() -> CGPoint { let x = next(); return CGPoint(x: x, y: next()) }
        return Path { p in
            var command: Substring = "M", here = CGPoint.zero
            while i < tokens.count {
                if tokens[i].first!.isLetter { command = tokens[i]; i += 1 }
                switch command {
                case "M": here = spot(); p.move(to: here); command = "L"
                case "L": here = spot(); p.addLine(to: here)
                case "H": here.x = next(); p.addLine(to: here)
                case "V": here.y = next(); p.addLine(to: here)
                case "h": here.x += next(); p.addLine(to: here)
                case "v": here.y += next(); p.addLine(to: here)
                case "C": let a = spot(), b = spot(); here = spot(); p.addCurve(to: here, control1: a, control2: b)
                case "Q": let a = spot(); here = spot(); p.addQuadCurve(to: here, control: a)
                default: p.closeSubpath()
                }
            }
        }
    }
}
