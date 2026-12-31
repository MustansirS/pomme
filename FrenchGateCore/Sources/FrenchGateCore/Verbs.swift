import Foundation

public struct VerbOptions: Codable, Hashable, Sendable {
    public enum Practice: String, Codable, CaseIterable, Identifiable, Sendable {
        case infinitives, pastParticiples, presentParticiples, conjugations, links
        public var id: Self { self }
        public var name: String {
            switch self {
            case .infinitives: "Infinitives"
            case .pastParticiples: "Past participles"
            case .presentParticiples: "Present participles"
            case .conjugations: "Conjugations"
            case .links: "À, de or nothing?"
            }
        }
        var level: Level {
            switch self {
            case .infinitives, .conjugations, .links: .a1
            case .pastParticiples: .a2
            case .presentParticiples: .b1
            }
        }
    }

    /// How much of the verb to show once a conjugation has been answered.
    public enum PresentReference: String, Codable, CaseIterable, Identifiable, Sendable {
        case allPersons, samePerson, off
        public var id: Self { self }
        public var name: String {
            switch self {
            case .allPersons: "All persons"
            case .samePerson: "Same person"
            case .off: "Off"
            }
        }
    }

    public var practice: Set<Practice>
    /// `nil` follows the user's level. A chosen set wins over the level.
    public var tenses: Set<Tense>?
    public var kinds: Set<Verb.Kind>
    public var presentReference = PresentReference.allPersons

    public init(practice: Set<Practice> = [.conjugations], tenses: Set<Tense>? = nil, kinds: Set<Verb.Kind> = Set(Verb.Kind.allCases)) {
        self.practice = practice
        self.tenses = tenses
        self.kinds = kinds
    }

    /// Options added in a later version take their defaults, so saved sessions keep loading.
    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init()
        practice = try c.decodeIfPresent(Set<Practice>.self, forKey: .practice) ?? practice
        tenses = try c.decodeIfPresent(Set<Tense>.self, forKey: .tenses)
        kinds = try c.decodeIfPresent(Set<Verb.Kind>.self, forKey: .kinds) ?? kinds
        presentReference = try c.decodeIfPresent(PresentReference.self, forKey: .presentReference) ?? presentReference
    }

    public func activeTenses(at level: Level) -> [Tense] {
        Tense.allCases.filter { tenses?.contains($0) ?? ($0.level <= level) }
    }
}

public enum VerbCatalog {
    /// `*` marks verbs that use être in compound tenses. Reflexive verbs always do.
    private static let list: [(Level, String)] = [
        (.a1, """
            être = to be
            avoir = to have
            aller* = to go
            faire = to do / to make
            venir* = to come
            pouvoir = to be able to / can
            vouloir = to want
            devoir = to have to / must
            savoir = to know (a fact)
            connaître = to know (a person or place)
            prendre = to take
            comprendre = to understand
            apprendre = to learn
            voir = to see
            dire = to say / to tell
            lire = to read
            écrire = to write
            boire = to drink
            dormir = to sleep
            partir* = to leave
            sortir* = to go out
            ouvrir = to open
            parler = to speak / to talk
            aimer = to like / to love
            habiter = to live (in a place)
            travailler = to work
            manger = to eat
            regarder = to watch / to look at
            écouter = to listen / to listen to
            acheter = to buy
            donner = to give
            chercher = to look for
            trouver = to find
            fermer = to close / to shut
            jouer = to play
            étudier = to study
            commencer = to start / to begin
            préférer = to prefer
            payer = to pay
            arriver* = to arrive
            finir = to finish
            choisir = to choose
            attendre = to wait / to wait for
            vendre = to sell
            répondre = to answer / to reply
            s'appeler = to be called / to be named
            se lever = to get up
            se laver = to wash (oneself)
            se coucher = to go to bed
            """),
        (.a2, """
            mettre = to put / to put on
            recevoir = to receive / to get
            tenir = to hold
            devenir* = to become
            revenir* = to come back
            croire = to believe
            vivre = to live (to be alive)
            suivre = to follow
            courir = to run
            conduire = to drive
            servir = to serve
            offrir = to offer / to give (a present)
            découvrir = to discover
            naître* = to be born
            mourir* = to die
            rire = to laugh
            falloir = to be necessary
            pleuvoir = to rain
            entrer* = to enter / to go in
            rester* = to stay
            tomber* = to fall
            rentrer* = to go home / to go back
            monter* = to go up
            descendre* = to go down
            oublier = to forget
            aider = to help
            demander = to ask / to ask for
            penser = to think
            voyager = to travel
            nettoyer = to clean
            essayer = to try
            envoyer = to send
            espérer = to hope
            jeter = to throw / to throw away
            réussir = to succeed
            grandir = to grow up / to grow
            perdre = to lose
            entendre = to hear
            rendre = to give back / to return (something)
            se réveiller = to wake up
            s'habiller = to get dressed
            se reposer = to rest
            se dépêcher = to hurry / to hurry up
            se promener = to go for a walk
            """),
        (.b1, """
            permettre = to allow / to permit
            promettre = to promise
            obtenir = to obtain
            décrire = to describe
            reconnaître = to recognise / to recognize
            sentir = to smell / to feel
            mentir = to lie (not tell the truth)
            sourire = to smile
            craindre = to fear
            peindre = to paint
            construire = to build
            traduire = to translate
            plaire = to please
            valoir = to be worth
            battre = to beat
            prévenir = to warn
            changer = to change
            expliquer = to explain
            partager = to share
            répéter = to repeat
            protéger = to protect
            améliorer = to improve
            empêcher = to prevent
            réfléchir = to think over / to reflect
            remplir = to fill / to fill in
            réagir = to react
            défendre = to defend / to forbid
            dépendre = to depend
            se souvenir = to remember
            se tromper = to make a mistake / to be wrong
            s'inquiéter = to worry
            s'ennuyer = to be bored / to get bored
            s'asseoir = to sit down
            se plaindre = to complain
            """),
        (.b2, """
            convaincre = to convince
            résoudre = to solve / to resolve
            maintenir = to maintain
            soutenir = to support
            appartenir = to belong
            admettre = to admit
            poursuivre = to pursue
            rejoindre = to join / to meet up with
            ressentir = to feel (an emotion)
            surprendre = to surprise
            remplacer = to replace
            exiger = to demand / to require
            élever = to raise / to bring up
            influencer = to influence
            enrichir = to enrich
            investir = to invest
            répandre = to spread
            confondre = to confuse / to mix up
            se méfier = to be wary / to distrust
            s'engager = to commit oneself / to commit
            """),
        (.c1, """
            acquérir = to acquire
            entreprendre = to undertake
            parcourir = to travel through / to skim
            survivre = to survive
            susciter = to arouse / to give rise to
            entraver = to hinder
            aboutir = to lead to / to succeed in the end
            fléchir = to bend / to weaken
            """),
    ]

    public static let verbs: [Verb] = list.flatMap { level, text in
        PasteParser.parse(text).compactMap(\.word).map { word in
            let name = word.french[0]
            return Verb(name.replacing("*", with: ""), english: word.english, level: level, usesEtre: name.hasSuffix("*"))
        }
    }

    private static let byInfinitive = Dictionary(uniqueKeysWithValues: verbs.map { ($0.infinitive, $0) })

    /// The verb a question is about, or `nil` for anything but a verb question.
    public static func verb(ofExercise id: String) -> Verb? {
        let parts = id.split(separator: "/")
        return parts.count >= 3 && parts[0] == "verb" ? byInfinitive[String(parts[1])] : nil
    }

    /// How many verbs these options draw on.
    public static func verbCount(_ options: VerbOptions, level: Level) -> Int {
        verbs.count { $0.level <= level && $0.belongs(to: options.kinds) }
    }

    /// Read from the id, because there are far too many conjugations to list them all.
    static func skills(forExercise id: String) -> [String] {
        let parts = id.split(separator: "/").map(String.init)
        if parts.count >= 3, parts[2] == "link" { return [VerbLinks.skill] }
        guard parts.count >= 3, let verb = byInfinitive[parts[1]] else { return [] }
        switch parts[2] {
        case "meaning": return ["Verb meanings"]
        case "past-participle": return ["Past participles", verb.kind.skill]
        case "present-participle": return ["Present participles", verb.kind.skill]
        default:
            guard let tense = Tense(rawValue: parts[2]) else { return [] }
            let choosesEtre = tense.auxiliaryTense != nil && verb.usesEtre && !verb.isReflexive
            return [tense.name, verb.kind.skill] + (choosesEtre ? ["Verbs with être"] : [])
        }
    }

    public struct TenseTable: Hashable, Identifiable, Sendable {
        public struct Form: Hashable, Identifiable, Sendable {
            public let text: String
            /// The person the question asked for.
            public let isAsked: Bool
            public var id: String { text }
        }

        public let tense: Tense
        /// Singular then plural. The impératif has three, and a verb like "falloir" has one.
        public let forms: [Form]
        /// The tense the question asked for.
        public let isAsked: Bool
        public var id: Tense { tense }
        public var asked: Form? { forms.first(where: \.isAsked) }
        public var isImperative: Bool { tense == .imperative }
    }

    /// The verb of a conjugation exercise in every tense, in the order they are learned. Empty for other exercises.
    public static func tables(for exercise: Exercise) -> [TenseTable] {
        let parts = exercise.id.split(separator: "/").map(String.init)
        guard parts.count == 4, parts[0] == "verb", let askedTense = Tense(rawValue: parts[2]),
              let asked = Pronoun(rawValue: parts[3]), let verb = byInfinitive[parts[1]] else { return [] }
        return Tense.allCases.compactMap { tense in
            let forms = [Pronoun.je, .tu, .il, .nous, .vous, .ils].compactMap { usual -> TenseTable.Form? in
                let isAsked = usual.row == asked.row
                return verb.conjugate(tense, isAsked ? asked : usual).map { .init(text: $0.shown, isAsked: isAsked) }
            }
            return forms.isEmpty ? nil : TenseTable(tense: tense, forms: forms, isAsked: tense == askedTense)
        }
    }

    /// Asked more often than other verbs at every level, because so much else is built on them.
    private static let essential: Set = ["être", "avoir", "aller", "faire"]
    /// Next to 1 for all other verbs, so about one new question in seven.
    static let essentialShare = 0.17
    static func isEssential(_ entry: Entry) -> Bool {
        !entry.id.contains("/link/") && verb(ofExercise: entry.id).map { essential.contains($0.infinitive) } ?? false
    }

    private static let common: Set = ["pouvoir", "vouloir", "devoir", "savoir", "venir", "prendre", "dire", "voir", "mettre"]

    /// How much likelier a new question about this verb is than one about any other verb of its level.
    static func weight(_ verb: Verb) -> Double {
        common.contains(verb.infinitive) ? 4 : 1
    }

    /// - Parameters:
    ///   - level: decides which tenses there are.
    ///   - limit: the level of the hardest verbs, if not `level` too.
    static func entries(_ options: VerbOptions, level: Level, limit: Level? = nil) -> [Entry] {
        let limit = limit ?? level
        let tenses = options.activeTenses(at: level)
        let practice = options.practice
        let links = practice.contains(.links) ? VerbLinks.entries(options.kinds, level: limit) : []
        return verbs.filter { $0.level <= limit && $0.belongs(to: options.kinds) }.flatMap { verb -> [Entry] in
            var result: [Entry] = []
            if practice.contains(.infinitives) { result.append(infinitive(verb)) }
            if practice.contains(.pastParticiples) {
                result.append(participle(verb, "past", verb.pastParticiple, level: .a2))
            }
            if practice.contains(.presentParticiples), let form = verb.presentParticiple {
                result.append(participle(verb, "present", form, level: .b1))
            }
            if practice.contains(.conjugations) {
                for tense in tenses { result += conjugations(verb, tense, tenseIsChosen: options.tenses != nil) }
            }
            return result
        } + links
    }

    static func infinitive(_ verb: Verb) -> Entry {
        Entry(id: "verb/\(verb.infinitive)/meaning", section: .verbs, topic: "Infinitives", level: verb.level,
              content: .translation(french: [verb.infinitive], english: verb.english, isSentence: false),
              skills: skills(forExercise: "verb/\(verb.infinitive)/meaning"))
    }

    private static func participle(_ verb: Verb, _ name: String, _ form: String, level: Level) -> Entry {
        let id = "verb/\(verb.infinitive)/\(name)-participle"
        // A participle on its own is given without the reflexive pronoun: lavé, not "se lavé".
        let shown = name == "present" && verb.isReflexive ? Verb.join("se", form) : form
        return Entry(id: id, section: .verbs, topic: "\(name.capitalized) participles", level: max(verb.level, level), content: .drill(Exercise(
            id: id, instruction: "Give the \(name) participle", prompt: verb.infinitive, detail: verb.english.joined(separator: " / "),
            answer: shown, accepted: Array(Set([shown, form])), answerLanguage: .french, precision: precision(form, verb))),
                     skills: skills(forExercise: id))
    }

    private static func conjugations(_ verb: Verb, _ tense: Tense, tenseIsChosen: Bool) -> [Entry] {
        // Il and elle only differ when the participle agrees. Otherwise pick one per verb and tense, for variety.
        let agrees = tense.auxiliaryTense != nil && verb.usesEtre
        let pick = (verb.infinitive + tense.rawValue).unicodeScalars.reduce(0) { $0 + Int($1.value) }
        let third: [Pronoun] = agrees ? [.il, .elle, .ils, .elles] : [[.il, .elle, .on][pick % 3], [.ils, .elles][pick % 2]]
        let pronouns = verb.forms.isImpersonal ? [.il] : [.je, .tu, .nous, .vous] + third

        return pronouns.compactMap { pronoun in
            guard let form = verb.conjugate(tense, pronoun) else { return nil }
            let id = "verb/\(verb.infinitive)/\(tense.rawValue)/\(pronoun.rawValue)"
            return Entry(id: id, section: .verbs, topic: tense.name, level: tenseIsChosen ? verb.level : max(verb.level, tense.level), content: .drill(Exercise(
                id: id, instruction: tense.name, prompt: "\(pronoun.rawValue) + \(verb.infinitive)", detail: verb.english.joined(separator: " / "),
                answer: form.shown, accepted: form.accepted, answerLanguage: .french,
                precision: precision(form.accepted.last!, verb))),
                         skills: skills(forExercise: id))
        }
    }

    /// Forms that differ from `matched` only in their last word: "je suis allée" for "je suis allé", or "je paye" for "je paie".
    static func otherForms(than matched: String, for exercise: Exercise) -> [Alternative] {
        guard let verb = verb(ofExercise: exercise.id), let pronoun = exercise.id.split(separator: "/").last.flatMap({ Pronoun(rawValue: String($0)) }) else { return [] }
        func split(_ text: String) -> (start: Substring, last: String) {
            let end = text.lastIndex(of: " ").map(text.index(after:)) ?? text.startIndex
            return (text[..<end], String(text[end...]))
        }
        let given = split(matched), forms = Verb.agreements(of: verb.forms.pastParticiple, with: pronoun)
        let labels: [String?] = switch pronoun {
        case .je: ["if you are a man", "if you are a woman"]
        case .tu: ["to a man", "to a woman"]
        case .nous: ["if there is a man among you", "if you are all women"]
        case .vous: ["to a man", "to a woman", "to several people", "to several women"]
        case .on: [nil, nil, "when on means we", "when on means we, all women"]
        case .il, .elle, .ils, .elles: [nil]
        }
        let agrees = verb.usesEtre && forms.contains(given.last)
        return exercise.accepted.map(split).filter { $0.start == given.start && $0.last != given.last && !given.last.hasSuffix("'\($0.last)") }.map { other in
            Alternative(text: other.start + other.last, label: agrees ? forms.firstIndex(of: other.last).flatMap { labels[$0] } : nil)
        }.filter { !agrees || $0.label != nil }
    }

    private static func precision(_ answer: String, _ verb: Verb) -> Exercise.Precision {
        let last = answer.split { $0 == " " || $0 == "'" }.last.map(String.init) ?? answer
        let plain = AnswerChecker.fold(last)
        return plain != last && verb.allForms.contains(plain) ? .accents : .form
    }
}
