import XCTest
@testable import FrenchGateCore

final class ConjugationTests: XCTestCase {
    private func shown(_ verb: String, _ tense: Tense, _ pronoun: Pronoun) -> String? {
        guard let verb = VerbCatalog.verbs.first(where: { $0.infinitive == verb }) else { XCTFail("no \(verb)"); return nil }
        return verb.conjugate(tense, pronoun)?.shown
    }

    /// Forms written out by hand, covering every spelling rule and irregular pattern.
    func testKnownForms() {
        let table: [(String, Tense, Pronoun, String)] = [
            ("parler", .present, .je, "je parle"), ("parler", .present, .ils, "ils parlent"),
            ("aimer", .present, .je, "j'aime"), ("habiter", .present, .je, "j'habite"),
            ("manger", .present, .nous, "nous mangeons"), ("manger", .imperfect, .je, "je mangeais"),
            ("manger", .imperfect, .nous, "nous mangions"), ("manger", .subjunctive, .vous, "que vous mangiez"),
            ("commencer", .present, .nous, "nous commençons"), ("commencer", .imperfect, .vous, "vous commenciez"),
            ("commencer", .simplePast, .ils, "ils commencèrent"), ("commencer", .simplePast, .elle, "elle commença"),
            ("acheter", .present, .tu, "tu achètes"), ("acheter", .present, .nous, "nous achetons"),
            ("acheter", .future, .je, "j'achèterai"), ("préférer", .present, .elles, "elles préfèrent"),
            ("préférer", .future, .nous, "nous préférerons"), ("protéger", .present, .nous, "nous protégeons"),
            ("protéger", .present, .je, "je protège"), ("jeter", .present, .je, "je jette"), ("jeter", .future, .tu, "tu jetteras"),
            ("s'appeler", .present, .je, "je m'appelle"), ("s'appeler", .present, .nous, "nous nous appelons"),
            ("élever", .present, .ils, "ils élèvent"), ("étudier", .imperfect, .nous, "nous étudiions"),
            ("nettoyer", .present, .je, "je nettoie"), ("nettoyer", .future, .on, "on nettoiera"),
            ("envoyer", .future, .je, "j'enverrai"), ("envoyer", .present, .ils, "ils envoient"),
            ("payer", .present, .je, "je paie"), ("payer", .imperfect, .nous, "nous payions"),
            ("finir", .present, .nous, "nous finissons"), ("finir", .subjunctive, .je, "que je finisse"),
            ("finir", .simplePast, .nous, "nous finîmes"), ("vendre", .present, .il, "il vend"),
            ("vendre", .conditional, .je, "je vendrais"), ("être", .imperfect, .nous, "nous étions"),
            ("être", .imperative, .vous, "soyez"), ("être", .simplePast, .ils, "ils furent"),
            ("avoir", .present, .je, "j'ai"), ("avoir", .subjunctive, .il, "qu'il ait"),
            ("avoir", .imperative, .tu, "aie"), ("avoir", .future, .elle, "elle aura"),
            ("aller", .imperative, .tu, "va"), ("aller", .subjunctive, .nous, "que nous allions"),
            ("aller", .future, .je, "j'irai"), ("aller", .simplePast, .ils, "ils allèrent"),
            ("faire", .present, .vous, "vous faites"), ("faire", .imperfect, .je, "je faisais"),
            ("faire", .subjunctive, .tu, "que tu fasses"), ("dire", .present, .vous, "vous dites"),
            ("dire", .imperative, .vous, "dites"), ("pouvoir", .conditional, .je, "je pourrais"),
            ("vouloir", .subjunctive, .vous, "que vous vouliez"), ("vouloir", .imperative, .vous, "veuillez"),
            ("devoir", .subjunctive, .nous, "que nous devions"), ("devoir", .perfect, .je, "j'ai dû"),
            ("savoir", .imperative, .nous, "sachons"), ("savoir", .future, .tu, "tu sauras"),
            ("venir", .present, .ils, "ils viennent"), ("venir", .simplePast, .nous, "nous vînmes"),
            ("devenir", .future, .elle, "elle deviendra"), ("obtenir", .subjunctive, .je, "que j'obtienne"),
            ("prendre", .present, .ils, "ils prennent"), ("comprendre", .subjunctive, .nous, "que nous comprenions"),
            ("apprendre", .present, .je, "j'apprends"), ("voir", .future, .je, "je verrai"),
            ("voir", .imperfect, .nous, "nous voyions"), ("croire", .present, .ils, "ils croient"),
            ("boire", .present, .nous, "nous buvons"), ("boire", .subjunctive, .elles, "qu'elles boivent"),
            ("écrire", .imperfect, .je, "j'écrivais"), ("décrire", .present, .vous, "vous décrivez"),
            ("connaître", .present, .il, "il connaît"), ("connaître", .future, .je, "je connaîtrai"),
            ("ouvrir", .imperative, .tu, "ouvre"), ("ouvrir", .perfect, .tu, "tu as ouvert"),
            ("courir", .future, .je, "je courrai"), ("mourir", .conditional, .il, "il mourrait"),
            ("recevoir", .present, .je, "je reçois"), ("recevoir", .imperfect, .je, "je recevais"),
            ("conduire", .imperfect, .ils, "ils conduisaient"), ("craindre", .present, .nous, "nous craignons"),
            ("se plaindre", .present, .je, "je me plains"), ("rire", .imperfect, .nous, "nous riions"),
            ("s'asseoir", .imperative, .tu, "assieds-toi"), ("s'asseoir", .present, .vous, "vous vous asseyez"),
            ("convaincre", .present, .il, "il convainc"), ("convaincre", .present, .nous, "nous convainquons"),
            ("résoudre", .present, .vous, "vous résolvez"), ("acquérir", .future, .je, "j'acquerrai"),
            ("acquérir", .subjunctive, .ils, "qu'ils acquièrent"), ("valoir", .present, .il, "il vaut"),
            ("falloir", .present, .il, "il faut"), ("falloir", .conditional, .il, "il faudrait"),
            ("pleuvoir", .perfect, .il, "il a plu"), ("naître", .perfect, .elle, "elle est née"),
            // Compound tenses
            ("parler", .nearFuture, .je, "je vais parler"), ("se laver", .nearFuture, .nous, "nous allons nous laver"),
            ("arriver", .recentPast, .il, "il vient d'arriver"), ("s'habiller", .recentPast, .je, "je viens de m'habiller"),
            ("aller", .perfect, .je, "je suis allé(e)"), ("aller", .perfect, .nous, "nous sommes allé(e)s"),
            ("aller", .perfect, .elles, "elles sont allées"), ("partir", .pluperfect, .ils, "ils étaient partis"),
            ("se lever", .perfect, .je, "je me suis levé(e)"), ("se tromper", .perfect, .elle, "elle s'est trompée"),
            ("finir", .futurePerfect, .nous, "nous aurons fini"), ("venir", .pastConditional, .tu, "tu serais venu(e)"),
            ("faire", .pastSubjunctive, .je, "que j'aie fait"), ("s'asseoir", .perfect, .ils, "ils se sont assis"),
        ]
        for (verb, tense, pronoun, expected) in table {
            XCTAssertEqual(shown(verb, tense, pronoun), expected, "\(verb) \(tense)")
        }
    }

    func testTablesOfEveryTense() {
        func tables(_ id: String) -> [VerbCatalog.TenseTable] {
            VerbCatalog.tables(for: Exercise(id: id, instruction: "", prompt: "", answer: "", accepted: [], answerLanguage: .french))
        }
        func forms(_ id: String, _ tense: Tense) -> [String] {
            tables(id).first { $0.tense == tense }?.forms.map { $0.isAsked ? "*\($0.text)" : $0.text } ?? []
        }
        let finir = "verb/finir/imperfect/elle"
        XCTAssertEqual(tables(finir).map(\.tense), Tense.allCases)
        XCTAssertEqual(tables(finir).filter(\.isAsked).map(\.tense), [.imperfect])
        XCTAssertEqual(forms(finir, .present), ["je finis", "tu finis", "*elle finit", "nous finissons", "vous finissez", "ils finissent"])
        XCTAssertEqual(forms(finir, .imperfect), ["je finissais", "tu finissais", "*elle finissait", "nous finissions", "vous finissiez", "ils finissaient"])
        XCTAssertEqual(forms(finir, .imperative), ["finis", "finissons", "finissez"], "no one gives orders to 'elle'")
        XCTAssertEqual(forms("verb/finir/imperative/tu", .imperative).first, "*finis")
        XCTAssertEqual(forms("verb/partir/perfect/elles", .perfect).last, "*elles sont parties")
        XCTAssertEqual(forms("verb/falloir/future/il", .present), ["*il faut"])
        XCTAssertEqual(tables("verb/pouvoir/present/je").count, Tense.allCases.count - 1, "pouvoir has no impératif")
        XCTAssertEqual(tables("verb/finir/meaning"), [])
        XCTAssertEqual(tables("word/la maison"), [])
    }

    func testMissingForms() {
        XCTAssertNil(shown("pouvoir", .imperative, .tu))
        XCTAssertNil(shown("falloir", .present, .je))
        XCTAssertNil(shown("parler", .imperative, .je))
    }

    func testAcceptedVersions() {
        func accepted(_ verb: String, _ tense: Tense, _ pronoun: Pronoun) -> [String] {
            VerbCatalog.verbs.first { $0.infinitive == verb }!.conjugate(tense, pronoun)!.accepted
        }
        XCTAssertEqual(Set(accepted("payer", .present, .je)), ["je paie", "je paye", "paie", "paye"])
        XCTAssertEqual(Set(accepted("aller", .perfect, .vous).filter { $0.hasPrefix("vous") }),
                       ["vous êtes allé", "vous êtes allée", "vous êtes allés", "vous êtes allées"])
        XCTAssertEqual(Set(accepted("être", .subjunctive, .il)), ["qu'il soit", "il soit", "soit"])
    }

    func testParticiples() {
        let expected = ["prendre": ("pris", "prenant"), "avoir": ("eu", "ayant"), "savoir": ("su", "sachant"), "être": ("été", "étant"),
                        "finir": ("fini", "finissant"), "manger": ("mangé", "mangeant"), "découvrir": ("découvert", "découvrant"),
                        "mourir": ("mort", "mourant"), "vivre": ("vécu", "vivant"), "peindre": ("peint", "peignant")]
        for (verb, (past, present)) in expected {
            let found = VerbCatalog.verbs.first { $0.infinitive == verb }!
            XCTAssertEqual(found.pastParticiple, past)
            XCTAssertEqual(found.presentParticiple, present)
        }
    }

    func testPracticeAndTenseControls() {
        func topics(_ options: VerbOptions, _ level: Level) -> Set<String> {
            Set(VerbCatalog.entries(options, level: level).map(\.topic))
        }
        XCTAssertEqual(topics(VerbOptions(), .a1), ["Présent", "Futur proche", "Impératif"])
        XCTAssertTrue(topics(VerbOptions(), .b1).isSuperset(of: ["Subjonctif présent", "Imparfait"]))
        XCTAssertEqual(topics(VerbOptions(tenses: [.pastConditional]), .a1), ["Conditionnel passé"], "a chosen tense beats the level")
        XCTAssertEqual(topics(VerbOptions(practice: [.infinitives]), .c1), ["Infinitives"])
        XCTAssertEqual(topics(VerbOptions(practice: [.pastParticiples, .presentParticiples]), .a1), ["Past participles", "Present participles"])
        let reflexive = VerbCatalog.entries(VerbOptions(practice: [.infinitives], kinds: [.reflexive]), level: .a1)
        XCTAssertEqual(Set(reflexive.map(\.id)), Set(["s'appeler", "se lever", "se laver", "se coucher"].map { "verb/\($0)/meaning" }))
        XCTAssertTrue(VerbCatalog.entries(VerbOptions(practice: []), level: .c1).isEmpty)
    }

    func testVerbGroups() throws {
        func verbs(_ kinds: Set<Verb.Kind>) -> [String] {
            VerbCatalog.entries(VerbOptions(practice: [.infinitives], kinds: kinds), level: .c1).map { $0.answers(in: .french)[0] }
        }
        for (name, group, ending) in [("parler", 1, "er"), ("envoyer", 1, "er"), ("finir", 2, "ir"), ("dormir", 3, "ir"), ("aller", 3, "er"), ("pouvoir", 3, "oir"),
                                      ("vendre", 3, "re"), ("se laver", 1, "er"), ("se souvenir", 3, "ir")] {
            let verb = try XCTUnwrap(VerbCatalog.verb(ofExercise: "verb/\(name)/meaning"), name)
            XCTAssertEqual(verb.group, group, name)
            XCTAssertEqual(verb.ending, ending, name)
        }
        XCTAssertNil(VerbCatalog.verb(ofExercise: "word/parler"))

        let third = verbs([.irregular, .re])
        XCTAssertTrue(Set(third).isSuperset(of: ["être", "vendre"]) && !third.contains("parler") && !third.contains("se souvenir"))
        XCTAssertEqual(Set(verbs([.irregular, .reflexive])).subtracting(third).sorted(), ["s'asseoir", "se plaindre", "se souvenir"])
        XCTAssertTrue(Set(verbs([.reflexive])).isSuperset(of: ["se laver", "se souvenir"]), "on their own, all of them")
        XCTAssertEqual(verbs(Set(Verb.Kind.allCases)).count, VerbCatalog.verbs.count)
        XCTAssertEqual(VerbCatalog.verbCount(VerbOptions(kinds: [.irregular, .re]), level: .c1), third.count)
    }
}
