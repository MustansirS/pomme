import Foundation

enum NounContent {
    static let genderTopic = "Gender", pluralTopic = "Plurals", meaningTopic = "Meanings"

    /// level | noun | gender | English | plural, if it breaks the usual rules
    private static let list = """
        A1 | maison | f | house / home
        A1 | livre | m | book
        A1 | voiture | f | car / automobile
        A1 | ami | m | friend (male)
        A1 | école | f | school
        A1 | stylo | m | pen
        A1 | sac | m | bag
        A1 | téléphone | m | phone / telephone
        A1 | ville | f | city / town
        A1 | pays | m | country (nation)
        A1 | chien | m | dog
        A1 | chat | m | cat
        A1 | fille | f | girl / daughter
        A1 | fils | m | son
        A1 | eau | f | water
        A1 | bureau | m | office / desk
        A1 | gâteau | m | cake
        A1 | cadeau | m | gift / present
        A1 | cheval | m | horse
        A1 | animal | m | animal
        A1 | nez | m | nose
        A1 | bras | m | arm
        A1 | main | f | hand
        A1 | nuit | f | night
        A1 | problème | m | problem
        A1 | musée | m | museum
        A2 | journal | m | newspaper / diary
        A2 | hôpital | m | hospital
        A2 | oiseau | m | bird
        A2 | château | m | castle
        A2 | jeu | m | game
        A2 | cheveu | m | hair (a single one)
        A2 | œil | m | eye | yeux
        A2 | prix | m | price
        A2 | voix | f | voice
        A2 | dent | f | tooth
        A2 | plage | f | beach
        A2 | voyage | m | trip / journey
        A2 | fromage | m | cheese
        A2 | image | f | picture / image
        A2 | santé | f | health
        A2 | été | m | summer
        A2 | arbre | m | tree
        A2 | fleur | f | flower
        A2 | bateau | m | boat
        A2 | genou | m | knee | genoux
        A2 | bijou | m | jewel / piece of jewellery / piece of jewelry | bijoux
        B1 | travail | m | work / job | travaux
        B1 | conseil | m | advice / piece of advice
        B1 | détail | m | detail
        B1 | festival | m | festival | festivals
        B1 | pneu | m | tyre / tire | pneus
        B1 | choix | m | choice
        B1 | manque | m | lack
        B1 | silence | m | silence
        B1 | expérience | f | experience / experiment
        B1 | liberté | f | freedom / liberty
        B1 | comportement | m | behaviour / behavior
        B1 | connaissance | f | knowledge / acquaintance
        B1 | paysage | m | landscape / scenery
        B1 | réseau | m | network
        B1 | caillou | m | pebble | cailloux
        B2 | vitrail | m | stained-glass window | vitraux
        B2 | carnaval | m | carnival | carnavals
        B2 | enjeu | m | what is at stake / issue
        B2 | bilan | m | assessment / outcome
        B2 | squelette | m | skeleton
        B2 | espèce | f | species
        B2 | musique | f | music
        B2 | phénomène | m | phenomenon
        B2 | hypothèse | f | hypothesis
        B2 | atout | m | asset / advantage
        B2 | fléau | m | scourge / plague
        B2 | seuil | m | threshold
        C1 | pétale | m | petal
        C1 | éloge | m | praise
        C1 | apogée | m | peak (highest point) / height (highest point)
        C1 | oasis | f | oasis
        C1 | aléa | m | hazard / uncertainty
        C1 | corail | m | coral | coraux
        """

    static let entries: [Entry] = ContentParser.lines(list).flatMap { _, _, fields -> [Entry] in
        let level = Level(name: fields[0])!, noun = fields[1], isFeminine = fields[2] == "f"
        let english = Word.split(fields[3]), plural = fields.count > 4 ? fields[4] : plural(of: noun)
        let gloss = english.joined(separator: " / ")
        let silentStart = "aeiouhyœ".contains(AnswerChecker.fold(String(noun.prefix(1))))
        let article = isFeminine ? "la" : "le"
        let definite = silentStart ? "l'\(noun)" : "\(article) \(noun)"
        let indefinite = isFeminine ? "une" : "un"

        func drill(_ topic: String, _ instruction: String, _ prompt: String, _ answer: String, _ accepted: [String], _ note: String?) -> Entry {
            let id = "nouns/\(topic)/\(noun)"
            return Entry(id: id, section: .nouns, topic: topic, level: level, content: .drill(Exercise(
                id: id, instruction: instruction, prompt: prompt, detail: gloss, answer: answer, accepted: accepted,
                answerLanguage: .french, note: note, precision: .form)))
        }
        return [
            // L' hides the gender, so those nouns ask for un or une instead.
            silentStart
                ? drill(genderTopic, "Un or une?", "___ \(noun)", indefinite, [indefinite, "\(indefinite) \(noun)"], "\(indefinite) \(noun), \(definite)")
                : drill(genderTopic, "Le or la?", "___ \(noun)", article, [article, definite, indefinite, "\(indefinite) \(noun)"], "\(definite), \(indefinite) \(noun)"),
            drill(pluralTopic, "Make it plural", "\(indefinite) \(noun)", "des \(plural)", ["des \(plural)", plural, "les \(plural)"], nil),
            // Shares its id with the same word in Vocabulary, so progress counts in both.
            Entry(id: "word/\(definite)", section: .nouns, topic: meaningTopic, level: level,
                  content: .translation(french: [definite], english: english, isSentence: false)),
        ]
    }

    static func plural(of noun: String) -> String {
        if let last = noun.last, "sxz".contains(last) { return noun }
        if noun.hasSuffix("al") { return noun.dropLast() + "ux" }
        if noun.hasSuffix("au") || noun.hasSuffix("eu") { return noun + "x" }
        return noun + "s"
    }
}
