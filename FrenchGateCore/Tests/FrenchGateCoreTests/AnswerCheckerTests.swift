import XCTest
@testable import FrenchGateCore

final class AnswerCheckerTests: XCTestCase {
    private func check(
        _ typed: String, _ accepted: String, _ language: Language = .french,
        strict: Bool = false, typos: Bool = false, article: Bool = true, others: [String] = []
    ) -> Verdict {
        AnswerChecker(rules: CheckingRules(strictAccents: strict, allowTypos: typos, requireArticle: article))
            .check(typed, accepted: Word.split(accepted), language: language, otherAnswers: others)
    }

    // Tidying
    func testIgnoresCapitalsSpacesAndEndingPunctuation() {
        XCTAssertEqual(check("  La   MAISON !", "la maison"), .correct(spelling: "la maison", slips: []))
        XCTAssertEqual(check("ça va", "Ça va ?"), .correct(spelling: "Ça va ?", slips: []))
    }

    func testApostrophes() {
        for typed in ["l'eau", "l’eau", "l‘eau", "l' eau"] {
            XCTAssertEqual(check(typed, "l'eau"), .correct(spelling: "l'eau", slips: []), typed)
        }
        XCTAssertEqual(check("l'eau", "l’eau"), .correct(spelling: "l’eau", slips: []))
        XCTAssertTrue(check("aujourd’hui", "aujourd'hui", strict: true).isCorrect)
    }

    func testLigature() {
        XCTAssertEqual(check("la soeur", "la sœur", strict: true), .correct(spelling: "la sœur", slips: []))
        XCTAssertEqual(check("la sœur", "la soeur", strict: true), .correct(spelling: "la soeur", slips: []))
    }

    func testDecomposedAccentsAreTheSame() {
        XCTAssertEqual(check("l'e\u{301}cole", "l'\u{e9}cole", strict: true), .correct(spelling: "l'école", slips: []))
    }

    func testEmptyAnswerIsWrong() {
        for typed in ["", "   ", "?"] { XCTAssertFalse(check(typed, "la maison", typos: true).isCorrect) }
    }

    func testNotesInBracketsAreIgnored() {
        XCTAssertTrue(check("you", "you (informal)", .english).isCorrect)
    }

    // Accents
    func testMissingAccentIsAcceptedButPointedOut() {
        XCTAssertEqual(check("l'ecole", "l'école"), .correct(spelling: "l'école", slips: [.accent]))
        XCTAssertEqual(check("le garcon", "le garçon"), .correct(spelling: "le garçon", slips: [.accent]))
    }

    func testStrictAccents() {
        XCTAssertEqual(check("l'ecole", "l'école", strict: true), .wrong(answer: "l'école", mistake: .accent))
        XCTAssertEqual(check("l'ecole", "l'école", strict: true, typos: true), .wrong(answer: "l'école", mistake: .accent))
        XCTAssertTrue(check("cafe", "café", .english, strict: true).isCorrect)
    }

    func testWrongAccentIsNotAMissingAccent() {
        XCTAssertEqual(check("l'éléve", "l'élève"), .wrong(answer: "l'élève", mistake: .accent))
        XCTAssertEqual(check("où", "ou"), .wrong(answer: "ou", mistake: .accent))
    }

    // Articles
    func testMissingOrWrongArticle() {
        for typed in ["maison", "le maison", "une maison", "l'maison"] {
            XCTAssertEqual(check(typed, "la maison"), .wrong(answer: "la maison", mistake: .article), typed)
        }
        XCTAssertEqual(check("eau", "l'eau"), .wrong(answer: "l'eau", mistake: .article))
        XCTAssertEqual(check("le rouge", "rouge"), .wrong(answer: "rouge", mistake: .article))
        XCTAssertTrue(check("de l'eau", "de l’eau").isCorrect)
    }

    func testArticleSettingOff() {
        XCTAssertEqual(check("le maison", "la maison", article: false), .correct(spelling: "la maison", slips: [.article]))
    }

    func testAnArticleOnItsOwnIsAWord() {
        XCTAssertTrue(check("un", "un").isCorrect)
        XCTAssertFalse(check("la", "la maison", article: false).isCorrect)
    }

    func testEnglishArticlesAreOptional() {
        for typed in ["house", "the house", "a house"] { XCTAssertTrue(check(typed, "house", .english).isCorrect) }
        XCTAssertTrue(check("eat", "to eat", .english).isCorrect)
    }

    // Several answers
    func testSeveralAnswers() {
        XCTAssertEqual(check("car", "car / automobile", .english), .correct(spelling: "car", slips: []))
        XCTAssertEqual(check("automobile", "car / automobile", .english), .correct(spelling: "automobile", slips: []))
        XCTAssertFalse(check("train", "car / automobile", .english).isCorrect)
        XCTAssertEqual(check("le auto", "la voiture / l'auto"), .wrong(answer: "l'auto", mistake: .article))
    }

    // Typos
    func testTyposAreRejectedByDefault() {
        XCTAssertEqual(check("la voitute", "la voiture"), .wrong(answer: "la voiture", mistake: .different))
    }

    func testOneWrongMissingOrExtraLetter() {
        for typed in ["la voitute", "la voture", "la voiiture", "la voitur", "la voituree"] {
            XCTAssertEqual(check(typed, "la voiture", typos: true), .correct(spelling: "la voiture", slips: [.typo]), typed)
        }
        XCTAssertFalse(check("la voutute", "la voiture", typos: true).isCorrect)
    }

    func testTypoNeedsFiveLetters() {
        XCTAssertFalse(check("le chot", "le chat", typos: true).isCorrect)
        XCTAssertTrue(check("le chein", "le chien", typos: true).isCorrect == false, "a swap is two wrong letters")
        XCTAssertTrue(check("le chiem", "le chien", typos: true).isCorrect)
        XCTAssertFalse(check("la pomme du terre", "la pomme de terre", typos: true).isCorrect)
    }

    func testTypoNeverExcusesTheArticle() {
        XCTAssertEqual(check("le voitute", "la voiture", typos: true), .wrong(answer: "la voiture", mistake: .article))
    }

    func testTypoMatchingAnotherWordIsRejected() {
        XCTAssertTrue(check("le boisson", "le poisson", typos: true).isCorrect)
        XCTAssertFalse(check("le boisson", "le poisson", typos: true, others: ["la boisson"]).isCorrect)
        XCTAssertFalse(check("le desert", "le dessert", typos: true, others: ["le désert"]).isCorrect)
    }

    func testTypoTogetherWithMissingAccent() {
        XCTAssertTrue(check("la bibliotheqe", "la bibliothèque", typos: true).isCorrect)
        XCTAssertFalse(check("la bibliotheqe", "la bibliothèque", strict: true, typos: true).isCorrect)
    }

    // Sentences
    func testSentencesIgnoreInnerPunctuationHyphensAndContractions() {
        let checker = AnswerChecker()
        func ok(_ typed: String, _ answer: String, _ language: Language) -> Bool {
            checker.check(typed, accepted: [answer], language: language, isSentence: true).isCorrect
        }
        XCTAssertTrue(ok("I don't understand", "I do not understand.", .english))
        XCTAssertTrue(ok("It’s cold today!", "It is cold today.", .english))
        XCTAssertTrue(ok("I can't come, I'm ill", "I cannot come; I am ill.", .english))
        XCTAssertTrue(ok("I'd like a coffee please", "I would like a coffee, please.", .english))
        XCTAssertTrue(ok("Hier j'ai mangé", "Hier, j'ai mangé.", .french))
        XCTAssertTrue(ok("Est ce que tu parles", "Est-ce que tu parles ?", .french))
        XCTAssertFalse(ok("I do understand", "I do not understand.", .english))
    }
}
