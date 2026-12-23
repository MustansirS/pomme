import Foundation

public enum Tense: String, Codable, CaseIterable, Identifiable, Sendable {
    case present, nearFuture, imperative
    case perfect, imperfect, future, recentPast
    case conditional, subjunctive, pluperfect
    case futurePerfect, pastConditional, pastSubjunctive
    case simplePast

    public var id: Self { self }

    public var name: String {
        switch self {
        case .present: "Présent"
        case .nearFuture: "Futur proche"
        case .imperative: "Impératif"
        case .perfect: "Passé composé"
        case .imperfect: "Imparfait"
        case .future: "Futur simple"
        case .recentPast: "Passé récent"
        case .conditional: "Conditionnel présent"
        case .subjunctive: "Subjonctif présent"
        case .pluperfect: "Plus-que-parfait"
        case .futurePerfect: "Futur antérieur"
        case .pastConditional: "Conditionnel passé"
        case .pastSubjunctive: "Subjonctif passé"
        case .simplePast: "Passé simple"
        }
    }

    public var example: String {
        switch self {
        case .present: "je parle"
        case .nearFuture: "je vais parler"
        case .imperative: "parle !"
        case .perfect: "j'ai parlé"
        case .imperfect: "je parlais"
        case .future: "je parlerai"
        case .recentPast: "je viens de parler"
        case .conditional: "je parlerais"
        case .subjunctive: "que je parle"
        case .pluperfect: "j'avais parlé"
        case .futurePerfect: "j'aurai parlé"
        case .pastConditional: "j'aurais parlé"
        case .pastSubjunctive: "que j'aie parlé"
        case .simplePast: "je parlai"
        }
    }

    public var level: Level {
        switch self {
        case .present, .nearFuture, .imperative: .a1
        case .perfect, .imperfect, .future, .recentPast: .a2
        case .conditional, .subjunctive, .pluperfect: .b1
        case .futurePerfect, .pastConditional, .pastSubjunctive: .b2
        case .simplePast: .c1
        }
    }

    /// The tense of avoir or être in a compound tense.
    var auxiliaryTense: Tense? {
        switch self {
        case .perfect: .present
        case .pluperfect: .imperfect
        case .futurePerfect: .future
        case .pastConditional: .conditional
        case .pastSubjunctive: .subjunctive
        default: nil
        }
    }

    var takesQue: Bool { self == .subjunctive || self == .pastSubjunctive }
}

public enum Pronoun: String, CaseIterable, Sendable {
    case je, tu, il, elle, on, nous, vous, ils, elles

    /// Position in a six-form table.
    var row: Int {
        switch self {
        case .je: 0
        case .tu: 1
        case .il, .elle, .on: 2
        case .nous: 3
        case .vous: 4
        case .ils, .elles: 5
        }
    }
    var reflexive: String { ["me", "te", "se", "nous", "vous", "se"][row] }
}

public struct Verb: Hashable, Identifiable, Sendable {
    public enum Kind: String, Codable, CaseIterable, Identifiable, Sendable {
        case er, ir, re, irregular, reflexive
        public var id: Self { self }
        public var name: String {
            switch self {
            case .er, .ir, .re: "Regular -\(rawValue)"
            case .irregular: "Irregular"
            case .reflexive: "Reflexive"
            }
        }
        var skill: String { "\(name) verbs" }

        /// How French schools sort verbs. Reflexive verbs come from all three groups.
        public var group: Int? {
            switch self {
            case .er: 1
            case .ir: 2
            case .re, .irregular: 3
            case .reflexive: nil
            }
        }
        public var groupName: String {
            switch self {
            case .er: "Group 1: -er"
            case .ir: "Group 2: -ir"
            case .irregular: "Group 3: irregular"
            case .re: "Group 3: regular -re"
            case .reflexive: "Reflexive"
            }
        }
        public var examples: String {
            switch self {
            case .er: "parler, manger"
            case .ir: "finir, choisir"
            case .irregular: "être, avoir, prendre, dormir"
            case .re: "vendre, attendre"
            case .reflexive: "se laver, se souvenir"
            }
        }
    }

    /// With its reflexive pronoun, as in "se laver".
    public let infinitive: String
    public let english: [String]
    public let level: Level
    public let kind: Kind
    /// The same without its reflexive pronoun, so never `reflexive`: "se laver" goes like "laver".
    public let baseKind: Kind
    let bare: String
    let isReflexive: Bool
    let usesEtre: Bool
    let forms: VerbForms

    public var id: String { infinitive }
    public var pastParticiple: String { forms.pastParticiple }
    public var presentParticiple: String? { forms.presentParticiple }

    init(_ infinitive: String, english: [String], level: Level, usesEtre: Bool) {
        self.infinitive = infinitive
        self.english = english
        self.level = level
        isReflexive = infinitive.hasPrefix("se ") || infinitive.hasPrefix("s'")
        bare = isReflexive ? String(infinitive.dropFirst(infinitive.hasPrefix("se ") ? 3 : 2)) : infinitive
        self.usesEtre = usesEtre || isReflexive
        let (forms, kind) = VerbForms.make(bare)
        self.forms = forms
        self.kind = isReflexive ? .reflexive : kind
        baseKind = kind
    }

    public var group: Int { baseKind.group ?? 3 }

    /// The part of the infinitive that shows its group: "er", "ir", "oir" or "re".
    public var ending: String { String(infinitive.suffix(infinitive.hasSuffix("oir") ? 3 : 2)) }

    /// Reflexive verbs follow the chosen groups too, unless reflexive verbs are all that was chosen.
    func belongs(to kinds: Set<Kind>) -> Bool {
        guard isReflexive else { return kinds.contains(kind) }
        return kinds.contains(.reflexive) && (kinds.contains(baseKind) || kinds == [.reflexive])
    }

    /// `nil` when the verb has no such form, as with the imperative of pouvoir.
    public func conjugate(_ tense: Tense, _ pronoun: Pronoun) -> Conjugated? {
        let row = pronoun.row
        if forms.isImpersonal && pronoun != .il { return nil }
        let reflexive = isReflexive ? pronoun.reflexive : nil

        if tense == .imperative {
            guard let index = [1: 0, 3: 1, 4: 2][row], pronoun != .on, let form = forms.imperative?[index] else { return nil }
            let tail = isReflexive ? ["-toi", "-nous", "-vous"][index] : ""
            return Conjugated(shown: form + tail, accepted: [form + tail] + (isReflexive ? [form + tail.replacing("-", with: " ")] : []))
        }

        // Each version is what follows the subject; the first is the one to show.
        var versions: [String]
        var shown: String?
        if let auxiliaryTense = tense.auxiliaryTense {
            let auxiliary = VerbForms.make(usesEtre ? "être" : "avoir").forms.simple(auxiliaryTense)![row]
            let start = Self.join(reflexive, auxiliary)
            if usesEtre {
                versions = Self.agreements(of: forms.pastParticiple, with: pronoun).map { "\(start) \($0)" }
                let plural = pronoun == .nous || pronoun == .vous
                if versions.count > 1 { shown = "\(start) \(forms.pastParticiple)(e)\(plural ? (pronoun == .vous ? "(s)" : "s") : "")" }
            } else {
                versions = ["\(start) \(forms.pastParticiple)"]
            }
        } else if tense == .nearFuture || tense == .recentPast {
            let helper = VerbForms.make(tense == .nearFuture ? "aller" : "venir").forms.present[row]
            let ending = Self.join(reflexive, bare)
            let start = tense == .nearFuture ? helper : Self.join("\(helper) de", ending)
            versions = [tense == .nearFuture ? "\(start) \(ending)" : start]
        } else {
            guard let form = forms.simple(tense)?[row] else { return nil }
            // "je paie" and "je paye" are both correct.
            let other = bare.hasSuffix("ayer") ? form.replacing(bare.dropLast(3) + "i", with: bare.dropLast(3) + "y") : form
            versions = (other == form ? [form] : [form, other]).map { Self.join(reflexive, $0) }
        }

        let que = tense.takesQue
        func full(_ version: String) -> String {
            let clause = Self.join(pronoun.rawValue, version, elides: pronoun == .je)
            return que ? Self.join("que", clause) : clause
        }
        var accepted = versions.map(full)
        if que { accepted += versions.map { Self.join(pronoun.rawValue, $0, elides: pronoun == .je) } }
        accepted += versions
        return Conjugated(shown: full(shown ?? versions[0]), accepted: accepted)
    }

    /// Every spelling the verb can take, used to tell a slip from a different form.
    var allForms: Set<String> {
        let tables = Tense.allCases.compactMap { forms.simple($0) }.flatMap { $0 }
        return Set(tables + (forms.imperative ?? []) + [bare, forms.pastParticiple] + [forms.presentParticiple].compactMap { $0 })
    }

    private static func agreements(of participle: String, with pronoun: Pronoun) -> [String] {
        let m = participle, f = participle + "e"
        let ms = participle.hasSuffix("s") ? participle : participle + "s", fs = f + "s"
        switch pronoun {
        case .je, .tu: return [m, f]
        case .il: return [m]
        case .elle: return [f]
        case .on: return [m, f, ms, fs]
        case .nous: return [ms, fs]
        case .vous: return [m, f, ms, fs]
        case .ils: return [ms]
        case .elles: return [fs]
        }
    }

    /// Joins two words, turning "je ai" into "j'ai".
    static func join(_ first: String?, _ second: String, elides: Bool = true) -> String {
        guard let first else { return second }
        let start = AnswerChecker.fold(String(second.prefix(1))).lowercased()
        // Every verb here that starts with h has a silent one.
        let words = ["je", "me", "te", "se", "que", "de"]
        if elides, "aeiouhyœ".contains(start), let last = first.split(separator: " ").last, words.contains(String(last)) {
            return first.dropLast() + "'" + second
        }
        return "\(first) \(second)"
    }
}

public struct Conjugated: Equatable, Sendable {
    public let shown: String
    public let accepted: [String]
}

/// The building blocks of one verb's forms.
struct VerbForms: Hashable, Sendable {
    var present: [String]
    var imperfect: [String]
    var futureStem: String
    var subjunctive: [String]
    var imperative: [String]?
    var pastParticiple: String
    var presentParticiple: String?
    var simplePast: [String]
    var isImpersonal = false

    func simple(_ tense: Tense) -> [String]? {
        switch tense {
        case .present: present
        case .imperfect: imperfect
        case .future: ["ai", "as", "a", "ons", "ez", "ont"].map { futureStem + $0 }
        case .conditional: ["ais", "ais", "ait", "ions", "iez", "aient"].map { futureStem + $0 }
        case .subjunctive: subjunctive
        case .simplePast: simplePast
        default: nil
        }
    }

    static func make(_ verb: String) -> (forms: VerbForms, kind: Verb.Kind) {
        if let irregular = IrregularVerbs.forms(of: verb) { return (irregular, .irregular) }
        let stem = String(verb.dropLast(2))
        if verb.hasSuffix("er") { return (regularER(verb, stem), .er) }
        if verb.hasSuffix("ir") {
            return (derive(present: ["is", "is", "it", "issons", "issez", "issent"].map { stem + $0 },
                           futureStem: verb, participle: stem + "i", past: (stem, "i")), .ir)
        }
        return (derive(present: ["s", "s", stem.hasSuffix("d") ? "" : "t", "ons", "ez", "ent"].map { stem + $0 },
                       futureStem: String(verb.dropLast()), participle: stem + "u", past: (stem, "i")), .re)
    }

    private static func regularER(_ verb: String, _ stem: String) -> VerbForms {
        let letters = Array(stem)
        let last = letters.last!, before = letters.dropLast().last
        let isConsonant = !"aeiouyéèêâîôû".contains(last)
        /// The stem when the ending is silent: j'achète, j'appelle, je nettoie.
        var strong = stem, futureStem = verb
        if ["appel", "rappel", "jet", "rejet"].contains(stem) {
            strong = stem + String(last)
            futureStem = strong + "er"
        } else if isConsonant, before == "e" {
            strong = String(letters.dropLast(2)) + "è" + String(last)
            futureStem = strong + "er"
        } else if isConsonant, before == "é" {
            strong = String(letters.dropLast(2)) + "è" + String(last)
        } else if last == "y" {
            strong = String(letters.dropLast()) + "i"
            futureStem = strong + "er"
        }
        if stem.hasSuffix("envoy") { futureStem = String(stem.dropLast(3)) + "verr" }
        /// Keeps the soft sound before a and o: nous mangeons, nous commençons.
        let soft = last == "g" ? stem + "e" : last == "c" ? stem.dropLast() + "ç" : stem
        return derive(present: [strong + "e", strong + "es", strong + "e", soft + "ons", stem + "ez", strong + "ent"],
                      futureStem: futureStem, participle: stem + "é", past: (stem, "a"))
    }

    /// Everything that follows from the present tense in the usual way.
    static func derive(
        present: [String], futureStem: String, participle: String, past: (stem: String, type: String),
        subjunctive: [String]? = nil
    ) -> VerbForms {
        let nous = String(present[3].dropLast(3)), ils = String(present[5].dropLast(3))
        // Before i, "mange" and "commenç" go back to "mang" and "commenc".
        let beforeI = nous.hasSuffix("ge") ? String(nous.dropLast()) : nous.replacing("ç", with: "c")
        let imperfect = [nous + "ais", nous + "ais", nous + "ait", beforeI + "ions", beforeI + "iez", nous + "aient"]

        let tu = present[1]
        let command = tu.hasSuffix("es") || tu == "vas" ? String(tu.dropLast()) : tu

        let endings = switch past.type {
        case "a": ["ai", "as", "a", "âmes", "âtes", "èrent"]
        case "i": ["is", "is", "it", "îmes", "îtes", "irent"]
        case "u": ["us", "us", "ut", "ûmes", "ûtes", "urent"]
        default: ["ins", "ins", "int", "înmes", "întes", "inrent"]
        }
        let pastStem = past.type == "a" ? nous : past.stem
        var simplePast = endings.map { pastStem + $0 }
        if past.type == "a" { simplePast[5] = past.stem + "èrent" }

        return VerbForms(
            present: present, imperfect: imperfect, futureStem: futureStem,
            subjunctive: subjunctive ?? [ils + "e", ils + "es", ils + "e", imperfect[3], imperfect[4], ils + "ent"],
            imperative: [command, present[3], present[4]],
            pastParticiple: participle, presentParticiple: nous + "ant", simplePast: simplePast)
    }
}

enum IrregularVerbs {
    /// infinitive | present | future stem | past participle | passé simple stem:type | subjunctive if unusual
    private static let table = """
        être | suis es est sommes êtes sont | ser | été | f:u | sois sois soit soyons soyez soient
        avoir | ai as a avons avez ont | aur | eu | e:u | aie aies ait ayons ayez aient
        aller | vais vas va allons allez vont | ir | allé | all:a | aille ailles aille allions alliez aillent
        faire | fais fais fait faisons faites font | fer | fait | f:i | fasse fasses fasse fassions fassiez fassent
        dire | dis dis dit disons dites disent | dir | dit | d:i
        pouvoir | peux peux peut pouvons pouvez peuvent | pourr | pu | p:u | puisse puisses puisse puissions puissiez puissent
        vouloir | veux veux veut voulons voulez veulent | voudr | voulu | voul:u | veuille veuilles veuille voulions vouliez veuillent
        devoir | dois dois doit devons devez doivent | devr | dû | d:u
        savoir | sais sais sait savons savez savent | saur | su | s:u | sache saches sache sachions sachiez sachent
        valoir | vaux vaux vaut valons valez valent | vaudr | valu | val:u | vaille vailles vaille valions valiez vaillent
        venir | viens viens vient venons venez viennent | viendr | venu | v:in
        tenir | tiens tiens tient tenons tenez tiennent | tiendr | tenu | t:in
        prendre | prends prends prend prenons prenez prennent | prendr | pris | pr:i
        mettre | mets mets met mettons mettez mettent | mettr | mis | m:i
        battre | bats bats bat battons battez battent | battr | battu | batt:i
        voir | vois vois voit voyons voyez voient | verr | vu | v:i
        croire | crois crois croit croyons croyez croient | croir | cru | cr:u
        boire | bois bois boit buvons buvez boivent | boir | bu | b:u
        lire | lis lis lit lisons lisez lisent | lir | lu | l:u
        écrire | écris écris écrit écrivons écrivez écrivent | écrir | écrit | écriv:i
        vivre | vis vis vit vivons vivez vivent | vivr | vécu | véc:u
        suivre | suis suis suit suivons suivez suivent | suivr | suivi | suiv:i
        connaître | connais connais connaît connaissons connaissez connaissent | connaîtr | connu | conn:u
        naître | nais nais naît naissons naissez naissent | naîtr | né | naqu:i
        partir | pars pars part partons partez partent | partir | parti | part:i
        sortir | sors sors sort sortons sortez sortent | sortir | sorti | sort:i
        dormir | dors dors dort dormons dormez dorment | dormir | dormi | dorm:i
        servir | sers sers sert servons servez servent | servir | servi | serv:i
        sentir | sens sens sent sentons sentez sentent | sentir | senti | sent:i
        mentir | mens mens ment mentons mentez mentent | mentir | menti | ment:i
        ouvrir | ouvre ouvres ouvre ouvrons ouvrez ouvrent | ouvrir | ouvert | ouvr:i
        offrir | offre offres offre offrons offrez offrent | offrir | offert | offr:i
        courir | cours cours court courons courez courent | courr | couru | cour:u
        mourir | meurs meurs meurt mourons mourez meurent | mourr | mort | mour:u
        recevoir | reçois reçois reçoit recevons recevez reçoivent | recevr | reçu | reç:u
        conduire | conduis conduis conduit conduisons conduisez conduisent | conduir | conduit | conduis:i
        construire | construis construis construit construisons construisez construisent | construir | construit | construis:i
        traduire | traduis traduis traduit traduisons traduisez traduisent | traduir | traduit | traduis:i
        craindre | crains crains craint craignons craignez craignent | craindr | craint | craign:i
        peindre | peins peins peint peignons peignez peignent | peindr | peint | peign:i
        plaindre | plains plains plaint plaignons plaignez plaignent | plaindr | plaint | plaign:i
        joindre | joins joins joint joignons joignez joignent | joindr | joint | joign:i
        rire | ris ris rit rions riez rient | rir | ri | r:i
        plaire | plais plais plaît plaisons plaisez plaisent | plair | plu | pl:u
        asseoir | assieds assieds assied asseyons asseyez asseyent | assiér | assis | ass:i
        convaincre | convaincs convaincs convainc convainquons convainquez convainquent | convaincr | convaincu | convainqu:i
        résoudre | résous résous résout résolvons résolvez résolvent | résoudr | résolu | résol:u
        acquérir | acquiers acquiers acquiert acquérons acquérez acquièrent | acquerr | acquis | acqu:i
        """

    /// Verbs that follow another one behind a prefix.
    private static let families = [
        "devenir": "venir", "revenir": "venir", "souvenir": "venir", "prévenir": "venir",
        "obtenir": "tenir", "maintenir": "tenir", "soutenir": "tenir", "appartenir": "tenir",
        "apprendre": "prendre", "comprendre": "prendre", "surprendre": "prendre", "entreprendre": "prendre",
        "permettre": "mettre", "promettre": "mettre", "admettre": "mettre",
        "découvrir": "ouvrir", "revoir": "voir", "relire": "lire", "décrire": "écrire",
        "reconnaître": "connaître", "sourire": "rire", "poursuivre": "suivre", "rejoindre": "joindre",
        "parcourir": "courir", "survivre": "vivre", "ressentir": "sentir",
    ]

    private static let parsed: [String: VerbForms] = {
        var result: [String: VerbForms] = [:]
        for line in table.split(separator: "\n") {
            let parts = line.split(separator: "|").map { $0.trimmingCharacters(in: .whitespaces) }
            let past = parts[4].split(separator: ":").map(String.init)
            func words(_ i: Int) -> [String] { parts[i].split(separator: " ").map(String.init) }
            var forms = VerbForms.derive(
                present: words(1), futureStem: parts[2], participle: parts[3], past: (past[0], past[1]),
                subjunctive: parts.count > 5 ? words(5) : nil)
            switch parts[0] {
            case "être":
                forms.imperfect = ["étais", "étais", "était", "étions", "étiez", "étaient"]
                forms.imperative = ["sois", "soyons", "soyez"]
                forms.presentParticiple = "étant"
            case "avoir":
                forms.imperative = ["aie", "ayons", "ayez"]
                forms.presentParticiple = "ayant"
            case "savoir":
                forms.imperative = ["sache", "sachons", "sachez"]
                forms.presentParticiple = "sachant"
            case "vouloir": forms.imperative = ["veuille", "veuillons", "veuillez"]
            case "pouvoir", "devoir", "valoir": forms.imperative = nil
            default: break
            }
            result[parts[0]] = forms
        }
        result["falloir"] = impersonal("faut", "fallait", "faudr", "faille", "fallu", "fallut")
        result["pleuvoir"] = impersonal("pleut", "pleuvait", "pleuvr", "pleuve", "plu", "plut")
        for (verb, base) in families { result[verb] = result[base]!.prefixed(String(verb.dropLast(base.count))) }
        return result
    }()

    static func forms(of verb: String) -> VerbForms? { parsed[verb] }

    private static func impersonal(
        _ present: String, _ imperfect: String, _ future: String, _ subjunctive: String, _ participle: String, _ past: String
    ) -> VerbForms {
        func all(_ form: String) -> [String] { Array(repeating: form, count: 6) }
        return VerbForms(present: all(present), imperfect: all(imperfect), futureStem: future, subjunctive: all(subjunctive),
                         imperative: nil, pastParticiple: participle, presentParticiple: nil, simplePast: all(past), isImpersonal: true)
    }
}

private extension VerbForms {
    func prefixed(_ prefix: String) -> VerbForms {
        var copy = self
        copy.present = present.map { prefix + $0 }
        copy.imperfect = imperfect.map { prefix + $0 }
        copy.futureStem = prefix + futureStem
        copy.subjunctive = subjunctive.map { prefix + $0 }
        copy.imperative = imperative?.map { prefix + $0 }
        copy.pastParticiple = prefix + pastParticiple
        copy.presentParticiple = presentParticiple.map { prefix + $0 }
        copy.simplePast = simplePast.map { prefix + $0 }
        return copy
    }
}
