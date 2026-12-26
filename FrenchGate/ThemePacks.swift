import FrenchGateCore
import SwiftUI

/// The part of a theme that only the app needs: its home scene, its cast and what they say.
struct ThemePack {
    enum Scene {
        case castle(CastleColors), city, temple, monolith, passage, nailedGate
    }

    struct Host {
        let character: CastMember
        let french, english: String

        init(_ character: CastMember, _ french: String, _ english: String) {
            (self.character, self.french, self.english) = (character, french, english)
        }
    }

    let scene: Scene
    /// Stands at the gate while the apps are locked.
    let guardian: CastMember
    let castColors: CastColors
    /// In Assets.xcassets; `nil` is the main icon.
    var icon: String?
    /// Any section left out borrows its host from the storybook.
    var hosts: [FrenchGateCore.Section: Host] = [:]

    /// Who brings cognates, and who brings false friends.
    var goodAndEvil: (good: CastMember, evil: CastMember) = (.fairy, .vampire)

    func host(of kind: CognateKind) -> CastMember { kind == .cognate ? goodAndEvil.good : goodAndEvil.evil }

    /// The two share Cognates and faux amis, unless they are two sides of its one host.
    var cognateHosts: [CastMember] {
        let host = host(of: .cognates as FrenchGateCore.Section).character
        return host == goodAndEvil.evil ? [goodAndEvil.good, goodAndEvil.evil] : [host]
    }

    func host(of section: FrenchGateCore.Section) -> Host { hosts[section] ?? Self.storybookHost(of: section) }

    static var current: ThemePack { named(Theme.look.id) }

    static func named(_ id: ThemeID) -> ThemePack {
        switch id {
        case .medieval: medieval
        case .cyberpunk: cyberpunk
        case .olympus: olympus
        case .eclipse: eclipse
        case .transhumans: transhumans
        case .catKing: catKing
        }
    }

    private static func storybookHost(of section: FrenchGateCore.Section) -> Host {
        switch section {
        case .vocabulary: Host(.wizard, "Chaque mot est un sort.", "Every word is a spell.")
        case .verbs: Host(.knight, "En avant !", "Forward!")
        case .nouns: Host(.queen, "Le ou la ? Choisis bien.", "Le or la? Choose well.")
        case .prepositions: Host(.ghost, "Je passe à travers les murs.", "I pass through walls.")
        case .adverbs: Host(.werewolf, "Je cours vite, surtout la nuit.", "I run fast, especially at night.")
        case .cognates: Host(.vampire, "Ami ou faux ami ? Méfie-toi.", "Friend or false friend? Beware.")
        case .grammar: Host(.witch, "Une bonne phrase, c'est une recette.", "A good sentence is a recipe.")
        case .sentences: Host(.bard, "Écoute bien mon histoire.", "Listen well to my story.")
        case .mixed: Host(.mascot, "Un peu de tout, s'il te plaît !", "A bit of everything, please!")
        }
    }

    // MARK: The themes

    private static let medieval = ThemePack(scene: .castle(.moonlit), guardian: .knight, castColors: .storybook)

    private static let cyberpunk = ThemePack(scene: .city, guardian: .robot, castColors: .neon, icon: "AppIcon-Cyberpunk", hosts: [
        .vocabulary: Host(.hacker, "Un mot de passe de plus.", "One more password."),
        .verbs: Host(.robot, "Systèmes en marche !", "Systems running!"),
        .nouns: Host(.idol, "Le ou la ? Le public attend.", "Le or la? The audience is waiting."),
        .prepositions: Host(.drone, "Dessus, dessous, partout !", "Above, below, everywhere!"),
        .adverbs: Host(.biker, "Je roule vite, surtout la nuit.", "I ride fast, especially at night."),
        .cognates: Host(.android, "J'ai l'air humain. Méfie-toi.", "I look human. Beware."),
        .grammar: Host(.engineer, "Une phrase, c'est du code.", "A sentence is code."),
        .sentences: Host(.dj, "Monte le son !", "Turn up the volume!"),
        .mixed: Host(.mascot, "Je suis un chat-bot. Miaou !", "I'm a chatbot (\u{201C}chat\u{201D} means cat). Meow!"),
    ], goodAndEvil: (.androidHuman, .androidMachine))

    private static let olympus = ThemePack(scene: .temple, guardian: .ares, castColors: .storybook, icon: "AppIcon-Olympus", hosts: [
        .vocabulary: Host(.socrates, "Je sais que je ne sais rien.", "I know that I know nothing."),
        .verbs: Host(.hercules, "Encore un travail ? Facile !", "Another labour? Easy!"),
        .nouns: Host(.aphrodite, "Le ou la ? Écoute ton cœur.", "Le or la? Listen to your heart."),
        .prepositions: Host(.poseidon, "Sur la mer, sous la mer, partout !", "On the sea, under the sea, everywhere!"),
        .adverbs: Host(.hermes, "Je vole vite, très vite !", "I fly fast, very fast!"),
        .cognates: Host(.medusa, "Héros ou monstre ? Ouvre l'œil !", "Hero or monster? Keep your eyes open!"),
        .grammar: Host(.hephaestus, "Une bonne phrase, ça se forge.", "A good sentence has to be forged."),
        .sentences: Host(.apollo, "Chaque phrase est une chanson.", "Every sentence is a song."),
        .mixed: Host(.mascot, "Un peu de tout, au galop !", "A bit of everything, at a gallop!"),
    ], goodAndEvil: (.perseus, .medusa))

    private static let eclipse = ThemePack(scene: .monolith, guardian: .sentinel, castColors: .storybook, icon: "AppIcon-Eclipse", hosts: [
        .vocabulary: Host(.archivist, "Chaque mot devient une étoile.", "Every word becomes a star."),
        .verbs: Host(.sentinel, "Avance. La pierre se souvient.", "Move forward. Stone remembers."),
        .nouns: Host(.sovereign, "Le soleil, la lune. Choisis.", "The sun, the moon. Choose."),
        .prepositions: Host(.drifter, "Dans l'eau, sous l'eau, sans fin.", "In the water, under the water, without end."),
        .adverbs: Host(.runner, "Je ne m'arrête jamais.", "I never stop."),
        .cognates: Host(.mimic, "Un visage dit vrai. L'autre ment.", "One face tells the truth. The other lies."),
        .grammar: Host(.architect, "Tout a une structure.", "Everything has a structure."),
        .sentences: Host(.voice, "Écoute. Je ne suis que du son.", "Listen. I am nothing but sound."),
        .mixed: Host(.mascot, "De tous les mondes à la fois.", "From every world at once."),
    ], goodAndEvil: (.mimicTrue, .mimicFalse))

    private static let transhumans = ThemePack(scene: .passage, guardian: .lookout, castColors: .storybook, icon: "AppIcon-Transhumans", hosts: [
        .vocabulary: Host(.reader, "Un livre de plus, mille mots de plus.", "One more book, a thousand more words."),
        .verbs: Host(.courier, "Toujours en mouvement !", "Always on the move!"),
        .nouns: Host(.shopper, "Le pain, la pomme, les poireaux.", "The bread, the apple, the leeks."),
        .prepositions: Host(.gardener, "Derrière les feuilles, devant toi.", "Behind the leaves, in front of you."),
        .adverbs: Host(.sprinter, "Vite, encore plus vite !", "Fast, even faster!"),
        .cognates: Host(.masked, "Un ami ? Regarde sous le masque.", "A friend? Look under the mask."),
        .grammar: Host(.tinkerers, "On démonte la phrase, puis on la remonte.", "We take the sentence apart, then put it back together."),
        .sentences: Host(.caller, "Allô ? Raconte-moi tout.", "Hello? Tell me everything."),
        .mixed: Host(.mascot, "Un peu de tout, sans atterrir !", "A bit of everything, without landing!"),
    ], goodAndEvil: (.friend, .masked))

    private static let catKing = ThemePack(scene: .nailedGate, guardian: .nailLord, castColors: .storybook, icon: "AppIcon-CatKing", hosts: [
        .vocabulary: Host(.astronomer, "Chaque mot est une planète.", "Every word is a planet."),
        .verbs: Host(.rook, "Au travail ! Je creuse.", "To work! I'm digging."),
        .nouns: Host(.wanderer, "Le ou la ? Je reste de marbre.", "Le or la? I remain stony-faced."),
        .prepositions: Host(.devil, "Dedans, dehors, en morceaux.", "Inside, outside, in pieces."),
        .adverbs: Host(.rocketeer, "Vite ! Droit vers le ciel !", "Quick! Straight up to the sky!"),
        .cognates: Host(.hare, "Moi, un ami ? Bien sûr…", "Me, a friend? Of course…"),
        .grammar: Host(.shaman, "La grammaire, c'est de la magie.", "Grammar is magic."),
        .sentences: Host(.dreamer, "J'ai rêvé d'une longue phrase.", "I dreamt of a long sentence."),
        .mixed: Host(.mascot, "Un peu de tout. Je suis un chat.", "A bit of everything. I'm a cat."),
    ], goodAndEvil: (.catKing, .hare))
}

private func rgb(_ red: Double, _ green: Double, _ blue: Double) -> Color { Color(red: red, green: green, blue: blue) }

extension CastleColors {
    static let moonlit = CastleColors(
        backStone: [rgb(0.36, 0.36, 0.62), rgb(0.52, 0.58, 0.80)], frontStone: [rgb(0.27, 0.27, 0.52), rgb(0.42, 0.50, 0.70)],
        gateStone: [rgb(0.45, 0.43, 0.70), rgb(0.60, 0.68, 0.84)], disc: [rgb(1.0, 0.90, 0.86), rgb(0.93, 0.68, 0.70)],
        hill: [rgb(0.33, 0.44, 0.46), rgb(0.20, 0.22, 0.42)], discMarks: rgb(0.86, 0.55, 0.62), light: rgb(0.98, 0.82, 0.77))
}

extension CastColors {
    static let storybook = CastColors(
        skin: rgb(0.98, 0.82, 0.74), blush: rgb(0.95, 0.52, 0.56), gold: rgb(0.97, 0.80, 0.48), steel: rgb(0.70, 0.76, 0.88),
        darkSteel: rgb(0.48, 0.54, 0.70), wood: rgb(0.58, 0.40, 0.36), plum: rgb(0.42, 0.30, 0.62), indigo: rgb(0.33, 0.36, 0.72),
        rose: rgb(0.82, 0.38, 0.50), wine: rgb(0.62, 0.16, 0.30), white: rgb(0.96, 0.95, 0.98), coal: rgb(0.15, 0.14, 0.27),
        sage: rgb(0.56, 0.78, 0.62), fur: rgb(0.52, 0.48, 0.62))

    static let neon = CastColors(
        skin: rgb(0.95, 0.76, 0.76), blush: rgb(1.0, 0.36, 0.62), gold: rgb(1.0, 0.90, 0.25), steel: rgb(0.62, 0.74, 0.90),
        darkSteel: rgb(0.30, 0.42, 0.66), wood: rgb(0.36, 0.30, 0.56), plum: rgb(0.40, 0.16, 0.66), indigo: rgb(0.12, 0.30, 0.62),
        rose: rgb(1.0, 0.24, 0.64), wine: rgb(0.70, 0.06, 0.40), white: rgb(0.92, 0.98, 1.0), coal: rgb(0.09, 0.06, 0.18),
        sage: rgb(0.20, 0.96, 0.84), fur: rgb(0.34, 0.36, 0.66))
}
