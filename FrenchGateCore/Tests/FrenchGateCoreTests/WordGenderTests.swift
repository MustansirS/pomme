import XCTest
@testable import FrenchGateCore

final class WordGenderTests: XCTestCase {
    private func exercise(_ id: String, toFrench: Bool = true) -> Exercise { Catalog.words.first { $0.id == id }!.exercise(toFrench: toFrench) }
    private func check(_ typed: String, _ exercise: Exercise, _ strictness: CheckingRules.Strictness = .strict) -> Verdict {
        var rules = CheckingRules()
        rules.strictness = strictness
        return AnswerChecker(rules: rules).check(typed, accepted: exercise.accepted, language: exercise.answerLanguage)
    }

    func testEitherGenderIsRightAndTheOthersAreShown() {
        let old = exercise("word/vieux")
        XCTAssertEqual(old.answer, "vieux", "still the one to learn")
        for form in ["vieux", "vieille", "vieil"] { XCTAssertEqual(check(form, old), .correct(spelling: form, slips: [])) }
        XCTAssertFalse(check("vieilles", old).isCorrect)
        XCTAssertEqual(old.alternatives(to: "vieille"), [Alternative(text: "vieux", label: "masculine"), Alternative(text: "vieil", label: "masculine, before a vowel sound")])
        XCTAssertEqual(old.alternatives(to: "vieux", isRight: false).map(\.text), ["vieille", "vieil"], "also after a mistake")
        XCTAssertEqual(exercise("word/content").alternatives(to: "content").map(\.text), ["contente"])

        let boss = exercise("word/le patron"), nurse = exercise("word/l'infirmière")
        XCTAssertTrue(check("la patronne", boss).isCorrect)
        XCTAssertFalse(check("la patron", boss).isCorrect)
        XCTAssertEqual(nurse.alternatives(to: "l'infirmière"), [Alternative(text: "l'infirmier", label: "masculine")])
        XCTAssertTrue(check("la collègue", exercise("word/le collègue")).isCorrect)

        // Two spellings of one form are not two forms.
        XCTAssertTrue(check("aigüe", exercise("word/aigu")).isCorrect)
        XCTAssertEqual(exercise("word/aigu").alternatives(to: "aigüe").map(\.text), ["aigu"])
        XCTAssertEqual(exercise("word/heureux", toFrench: false).alternatives(to: "happy"), [])
    }

    func testEveryLineIsUsed() {
        let taught = Set(Catalog.words.flatMap { $0.answers(in: .french) })
        for word in WordGender.words { XCTAssertFalse(taught.isDisjoint(with: WordGender.withOthers([word])), word) }
    }

    /// A new adjective needs a line in genders.tsv, unless it is the same for both.
    func testNoAdjectiveIsForgotten() {
        let endings = ["eux", "if", "é", "ant", "ent", "eur", "ais", "ois", "ain", "u", "al", "el", "et"]
        let others: Set<String> = ["souvent", "maintenant", "auparavant", "environ", "beaucoup", "surtout", "volontiers", "tant", "sciemment", "simultanément", "éventuellement", "actuellement", "notamment", "quasiment", "dûment", "nonobstant",
                                    "demain", "soudain", "jamais", "deux", "cent", "mal", "peu", "parfois", "quelquefois", "autrefois", "désormais", "dorénavant"]
        for word in Catalog.words.flatMap({ $0.answers(in: .french) }) where !word.contains(" ") && !word.contains("'") && !word.contains("-") {
            guard endings.contains(where: word.hasSuffix), !word.hasSuffix("ment"), !others.contains(word) else { continue }
            XCTAssertGreaterThan(WordGender.withOthers([word]).count, 1, word)
        }
    }

    func testVerbForms() {
        func form(_ id: String) -> Exercise {
            VerbCatalog.entries(VerbOptions(practice: [.conjugations], tenses: Set(Tense.allCases)), level: .c1).first { $0.id == id }!.exercise(toFrench: true)
        }
        XCTAssertEqual(form("verb/aller/perfect/je").alternatives(to: "je suis allé"), [Alternative(text: "je suis allée", label: "if you are a woman")])
        XCTAssertEqual(form("verb/aller/perfect/vous").alternatives(to: "vous êtes allée").map(\.text), ["vous êtes allé", "vous êtes allés", "vous êtes allées"])
        XCTAssertEqual(form("verb/aller/perfect/elle").alternatives(to: "elle est allée"), [])
        XCTAssertEqual(form("verb/aller/future/je").alternatives(to: "j'irai"), [], "the same without its pronoun is not another answer")
        XCTAssertEqual(form("verb/payer/present/tu").alternatives(to: "tu paies").map(\.text), ["tu payes"])
    }

    func testSentences() {
        func alternatives(_ french: String, _ english: String, to matched: String? = nil) -> [Alternative] {
            Entry(id: "sentence/x", section: .sentences, topic: "", level: .a1, content: .translation(french: Word.split(french), english: [english], isSentence: true))
                .exercise(toFrench: true).alternatives(to: matched ?? Word.split(french)[0])
        }
        func label(_ french: String, _ english: String, _ other: String) -> String? { alternatives(french, english).first { $0.text == other }?.label }
        XCTAssertEqual(label("Nous sommes fatigués.", "We are tired.", "Nous sommes fatiguées."), "if you are all women")
        XCTAssertEqual(label("On est arrivés.", "We have arrived.", "On est arrivées."), "if you are all women")
        XCTAssertNil(label("On est fatigué.", "One is tired.", "On est fatiguées."), "nobody in particular")
        XCTAssertEqual(label("Tu es heureuse ?", "Are you happy?", "Tu es heureux ?"), "to a man")
        XCTAssertEqual(label("Où est mon ami ? / Où est mon amie ?", "Where is my friend?", "Où est mon amie ?"), "feminine")
        XCTAssertFalse(alternatives("Je crois que j'ai compris. / Je crois que j'aie compris.", "I think I got it.").contains { $0.label == "feminine" }, "another mood, not another gender")
        XCTAssertFalse(alternatives("Je suis un petit garçon.", "I'm a little boy.").contains { $0.text.contains("petite") })
    }
}
