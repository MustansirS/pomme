import XCTest
@testable import FrenchGateCore

final class SentenceVariantTests: XCTestCase {
    private func variants(_ answers: String, _ english: String = "", person: String? = nil, upTo style: Variant.Style = .casual) -> Set<String> {
        Set(SentenceVariants.french(Word.split(answers), english: english, person: person).filter { $0.style <= style }.map(\.text))
    }

    func testCuttingUpASentenceLosesNothing() {
        for entry in SentenceContent.entries {
            for text in entry.answers(in: .french) {
                XCTAssertEqual(Phrase(SentenceTokens(text).text, language: .french, isSentence: true).body, Phrase(text, language: .french, isSentence: true).body)
            }
        }
    }

    private func sentence(_ french: String, _ english: String, hint: String? = nil) -> Exercise {
        Entry(id: "sentence/test", section: .sentences, topic: "", level: .a1,
              content: .translation(french: Word.split(french), english: Word.split(english), isSentence: true), hint: hint).exercise(toFrench: true)
    }

    private func submit(_ typed: String, to exercise: Exercise, _ strictness: CheckingRules.Strictness = .normal, own: [String] = []) -> Verdict {
        let isFrench = exercise.answerLanguage == .french
        let entry = Entry(id: exercise.id, section: .sentences, topic: "", level: .a1, content: .translation(
            french: isFrench ? exercise.accepted : [exercise.prompt], english: isFrench ? [exercise.prompt] : exercise.accepted, isSentence: true), hint: exercise.detail)
        let type = SessionType(section: .sentences) { $0.direction = isFrench ? .englishToFrench : .frenchToEnglish; $0.checking.strictness = strictness }
        var generator = SystemRandomNumberGenerator()
        var session = Session(type: type, entries: [entry], now: Date(), using: &generator)
        return session.submit(typed, ownAnswers: own, now: Date())!
    }

    func testAllSixWaysToAskDoYouLikeToRead() {
        let exercise = sentence("Tu aimes lire ?", "Do you like to read?")
        for strictness in CheckingRules.Strictness.allCases {
            for answer in ["Aimes-tu lire ?", "Tu aimes lire ?", "Est-ce que tu aimes lire ?", "Aimez-vous lire ?", "Vous aimez lire ?", "Est-ce que vous aimez lire ?", "aimes tu lire"] {
                XCTAssertTrue(submit(answer, to: exercise, strictness).isCorrect, "\(strictness): \(answer)")
            }
            for answer in ["Est-ce que aimes-tu lire ?", "Tu aimez lire ?", "Vous aimes lire ?", "Tu aimes écrire ?", "Il aime lire ?", "Tu n'aimes pas lire ?"] {
                XCTAssertFalse(submit(answer, to: exercise, strictness).isCorrect, "\(strictness): \(answer)")
            }
        }
    }

    func testQuestionForms() {
        XCTAssertTrue(variants("Où habites-tu ?", person: "tu").isSuperset(of: ["Où est-ce que tu habites ?", "Où tu habites ?", "Tu habites où ?"]))
        XCTAssertTrue(variants("Qu'est-ce que tu veux ?", person: "tu").isSuperset(of: ["Que veux-tu ?", "Tu veux quoi ?"]))
        XCTAssertTrue(variants("Est-ce qu'il a une voiture ?").isSuperset(of: ["A-t-il une voiture ?", "Il a une voiture ?"]))
        XCTAssertTrue(variants("Le cheval est-il noir ?").isSuperset(of: ["Est-ce que le cheval est noir ?", "Le cheval est noir ?"]))
        XCTAssertTrue(variants("Tu ne veux pas venir ?", person: "tu").contains("Ne veux-tu pas venir ?"))
        XCTAssertTrue(variants("Est-ce que je peux aider ?").contains("Puis-je aider ?"))
        XCTAssertTrue(variants("Est-ce que c'est votre vélo ?", person: "vous").isSuperset(of: ["C'est votre vélo ?", "Est-ce votre vélo ?"]))
        XCTAssertEqual(variants("Où est l'erreur ?"), ["Où est l'erreur ?", "Où se trouve l'erreur ?", "L'erreur est où ?"])
        XCTAssertFalse(variants("Est-ce que je mange ?").contains("Mange-je ?"))
    }

    func testPersons() {
        XCTAssertTrue(variants("Je sais que tu te lèves avec ton frère.").contains("Je sais que vous vous levez avec votre frère.") == false, "it could be a subjunctive, so it gives up")
        XCTAssertTrue(variants("Tu as perdu tes clés.").contains("Vous avez perdu vos clés."))
        XCTAssertFalse(variants("Tu as perdu tes clés.", person: "tu").contains("Vous avez perdu vos clés."))
        XCTAssertTrue(variants("Nous nous levons tôt.", "We get up early.").contains("On se lève tôt."))
        XCTAssertTrue(variants("On va partir.", "We're going to leave.").contains("Nous allons partir."))
        XCTAssertFalse(variants("On parle français ici.", "French is spoken here.").contains("Nous parlons français ici."))
        XCTAssertEqual(variants("Il nous faut une réponse.", "We need an answer."), ["Il nous faut une réponse."])
    }

    func testSmallerPatterns() {
        XCTAssertTrue(variants("Je veux faire ça.").contains("Je veux faire cela."))
        XCTAssertEqual(variants("Ça va ?"), ["Ça va ?", "Est-ce que ça va ?"])
        XCTAssertTrue(variants("Je suis très fatigué.").contains("Je suis très fatiguée."))
        XCTAssertFalse(variants("Il est très fatigué.").contains("Il est très fatiguée."))
        XCTAssertTrue(variants("Vous êtes content.", person: "vous").isSuperset(of: ["Vous êtes contente.", "Vous êtes contents.", "Vous êtes contentes."]))
        XCTAssertTrue(variants("Hier, j'ai mangé du poisson.").contains("J'ai mangé du poisson hier."))
        XCTAssertFalse(variants("Il travaille depuis hier.").contains("Hier, il travaille depuis."))
    }

    func testFuture() {
        XCTAssertTrue(variants("Je ne vais pas te le dire.", "I'm not going to tell you.").contains("Je ne te le dirai pas."))
        XCTAssertTrue(variants("Tu ne trouveras jamais.", "You'll never find it.", person: "tu").contains("Tu ne vas jamais trouver."))
        XCTAssertTrue(variants("Vous n'arriverez pas demain.", "You won't arrive tomorrow.").isSuperset(of: ["Tu n'arriveras pas demain.", "Tu ne vas pas arriver demain.", "Vous n'allez pas arriver demain."]))
        XCTAssertTrue(variants("Ce sera difficile.", "It will be hard.").contains("Ça va être difficile."))
        XCTAssertEqual(variants("Je vais manger.", "I go and eat."), ["Je vais manger."])
        XCTAssertFalse(variants("Quand tu arriveras, il dormira.", "When you arrive, he'll be asleep.").contains { $0.contains("vas") })
    }

    func testDroppedNe() {
        let exercise = sentence("Je n'aime pas lire.", "I don't like to read.")
        XCTAssertTrue(submit("J'aime pas lire", to: exercise, .relaxed).isCorrect)
        XCTAssertEqual(submit("J'aime pas lire", to: exercise), .wrong(answer: "Je n'aime pas lire.", mistake: .spoken))
        XCTAssertEqual(submit("J'aime pas lire", to: exercise, .strict), .wrong(answer: "Je n'aime pas lire.", mistake: .spoken))
        XCTAssertFalse(submit("J'aime lire", to: exercise, .relaxed).isCorrect)
        XCTAssertEqual(variants("Elle a expliqué pourquoi elle ne pouvait venir.", upTo: .spoken).count, 1, "without 'pas', dropping 'ne' changes the meaning")
    }

    func testSlipsInSentences() {
        let exercise = sentence("J'ai mangé une grande tartine.", "I ate a big slice of bread.")
        let answer = "J'ai mangé une grande tartine."
        XCTAssertEqual(submit("J'ai mange une grande tartine", to: exercise), .correct(spelling: answer, slips: [.accent]))
        XCTAssertEqual(submit("J'ai màngé une grande tartine", to: exercise), .correct(spelling: answer, slips: [.accent]))
        XCTAssertEqual(submit("J'ai mangé une grande tratine", to: exercise), .correct(spelling: answer, slips: [.typo]))
        XCTAssertEqual(submit("Jai mangé une grande tartine", to: exercise), .correct(spelling: answer, slips: [.typo]))
        XCTAssertFalse(submit("J'ai mangé une garnde tratine", to: exercise).isCorrect)
        XCTAssertTrue(submit("J'ai mangé une garnde tratine", to: exercise, .relaxed).isCorrect)
        for wrong in ["J'ai manger une grande tartine", "J'ai mangé une grand tartine", "J'ai mangé une grandes tartine", "J'ai mangé une grande tartines", "J'ai mangé un grande tartine"] {
            XCTAssertFalse(submit(wrong, to: exercise, .relaxed).isCorrect, wrong)
        }
        for slip in ["J'ai mange une grande tartine", "J'ai mangé une grande tratine"] { XCTAssertFalse(submit(slip, to: exercise, .strict).isCorrect, slip) }
    }

    func testNumbersMayBeDigits() {
        XCTAssertTrue(submit("Nous avons 2 enfants", to: sentence("Nous avons deux enfants.", "We have two children."), .strict).isCorrect)
    }

    func testOwnAnswersCount() {
        let exercise = sentence("Tu aimes lire ?", "Do you like to read?")
        XCTAssertFalse(submit("Tu aimes bouquiner ?", to: exercise).isCorrect)
        XCTAssertEqual(submit("tu aimes bouquiner", to: exercise, own: ["Tu aimes bouquiner ?"]), .correct(spelling: "Tu aimes bouquiner ?", slips: []))
    }

    func testClosestAnswerAndTheWordsThatDiffer() {
        let exercise = sentence("Tu aimes lire ?", "Do you like to read?")
        guard case let .wrong(closest, _) = submit("Est-ce que tu aimes livre ?", to: exercise) else { return XCTFail() }
        XCTAssertEqual(closest, "Est-ce que tu aimes lire ?")
        let diff = AnswerDiff.compare(typed: "Est-ce que tu aimes livre ?", with: closest, language: .french)
        XCTAssertEqual(diff.typed.filter(\.isDifferent).map(\.text), ["livre "])
        XCTAssertEqual(diff.answer.filter(\.isDifferent).map(\.text), ["lire "])
        XCTAssertEqual(diff.typed.map(\.text).joined(), "Est-ce que tu aimes livre ?")
        XCTAssertEqual(submit("bonjour", to: exercise), .wrong(answer: "Tu aimes lire ?", mistake: .different))
        XCTAssertEqual(submit("", to: exercise), .wrong(answer: "Tu aimes lire ?", mistake: .different))
        let english = AnswerDiff.compare(typed: "I do not like", with: "I don't love.", language: .english)
        XCTAssertEqual(english.answer.filter(\.isDifferent).map(\.text), ["love."])
    }

    func testAlternatives() {
        let exercise = sentence("Tu aimes lire ? / Tu aimes la lecture ?", "Do you like to read?")
        let shown = exercise.alternatives(to: "Tu aimes lire ?")
        XCTAssertEqual(shown.first?.text, "Tu aimes la lecture ?", "other words first")
        XCTAssertTrue(shown.contains { $0.text == "Vous aimez lire ?" && $0.label == "polite, or to several people" }, "\(shown)")
        XCTAssertTrue(shown.contains { ["Aimes-tu lire ?", "Est-ce que tu aimes lire ?"].contains($0.text) }, "\(shown)")
        XCTAssertFalse(shown.contains { $0.text == "Tu aimes lire ?" })
        XCTAssertLessThanOrEqual(shown.count, 4)
        XCTAssertEqual(sentence("Je suis fatigué.", "I'm tired.").alternatives(to: "Je suis fatigué."), [Alternative(text: "Je suis fatiguée.", label: "if a woman is speaking")])
        let word = Entry(id: "word/x", section: .vocabulary, topic: "", level: nil, content: .translation(french: ["la voiture"], english: ["car", "automobile"], isSentence: false))
        XCTAssertEqual(word.exercise(toFrench: false).alternatives(to: "car").map(\.text), ["automobile"])
    }

    func testEnglishVariants() {
        func all(_ english: String, _ french: String) -> Set<String> { Set(EnglishVariants.all([english], french: french).map(\.text)) }
        XCTAssertTrue(all("That's strange.", "C'est bizarre.").isSuperset(of: ["It is strange.", "This is strange."]))
        XCTAssertTrue(all("I'm going to eat.", "Je vais manger.").contains("I will eat."))
        XCTAssertEqual(all("I'm going to school.", "Je vais à l'école."), ["I'm going to school.", "I go to school."])
        XCTAssertTrue(all("I think that he is ill.", "Je pense qu'il est malade.").contains("I think he is ill."))
        XCTAssertTrue(all("Someone called.", "Quelqu'un a appelé.").contains("Somebody called."))
    }

    func testEnglishPhrasesMove() {
        func all(_ english: String, _ french: String = "") -> Set<String> { Set(EnglishVariants.all([english], french: french).map(\.text)) }
        XCTAssertEqual(all("In my free time, I write poetry.", "J'écris de la poésie pendant mon temps libre."), [
            "In my free time, I write poetry.", "I write poetry in my free time.", "During my free time, I write poetry.", "I write poetry during my free time."])
        XCTAssertTrue(all("After the storm, the sea was calm.").contains("The sea was calm after the storm."))
        XCTAssertTrue(all("My cousin is having a baby next month.").contains("Next month, my cousin is having a baby."))
        XCTAssertTrue(all("In a month, I'll be on vacation.").contains("I'll be on vacation in a month."))
        for alone in ["I don't work every day.", "I remember last night.", "It's tomorrow.", "I slept better than I did last night.", "Tomorrow is Monday.", "He left yesterday because he was ill.", "What are you doing tonight?", "In the class, it was noisy, but fun."] {
            XCTAssertEqual(all(alone), [alone])
        }
        XCTAssertEqual(all("We talked for thirty minutes.", "Nous avons parlé pendant trente minutes."), ["We talked for thirty minutes.", "We've talked for thirty minutes."])
        XCTAssertEqual(all("I sleep in the morning.", "Je dors le matin."), ["I sleep in the morning.", "In the morning, I sleep."])
    }

    func testEnglishPairs() {
        /// Each row: French, English, and what else is right.
        let rows: [(String, String, Set<String>)] = [
            ("J'ai fini.", "I finished.", ["I've finished."]),
            ("Il est parti.", "He has left.", ["He left.", "He's left."]),
            ("Elle a perdu ses clés.", "She's lost her keys.", ["She lost her keys.", "She has lost her keys."]),
            ("Je n'ai pas vu ton chien.", "I didn't see your dog.", ["I haven't seen your dog."]),
            ("As-tu vu mon chien ?", "Did you see my dog?", ["Have you seen my dog?"]),
            ("Il vient d'arriver.", "He just arrived.", ["He has just arrived.", "He's just arrived."]),
            ("Qu'as-tu fait ?", "What did you do?", ["What have you done?"]),
            ("Je mange une pomme.", "I'm eating an apple.", ["I eat an apple."]),
            ("Elle ne travaille pas.", "She doesn't work.", ["She's not working."]),
            ("Que mange-t-il ?", "What is he eating?", ["What does he eat?"]),
            ("Les enfants jouent dehors.", "The children play outside.", ["The children are playing outside."]),
            ("Tu dois partir.", "You must leave.", ["You have to leave."]),
            ("Elle doit partir.", "She's got to leave.", ["She must leave.", "She has to leave.", "She has got to leave."]),
            ("Est-ce que je dois attendre ?", "Do I have to wait?", ["Must I wait?"]),
        ]
        for (french, english, others) in rows {
            XCTAssertEqual(Set(EnglishVariants.all([english], french: french).map(\.text)), others.union([english]), french)
        }
        for (french, english) in [
            ("Je finissais.", "I finished."), ("J'ai fini en 2020.", "I finished in 2020."), ("Je savais.", "I knew."), ("Il est cassé.", "It's broken."),
            ("Je mange maintenant.", "I'm eating now."), ("Je mange tous les jours.", "I eat every day."), ("Demain je mangerai ici.", "I'm eating here."),
            ("J'ai lu un livre.", "I like books."), ("Que fait ton père ?", "What does your father do?"), ("Attends ici.", "You wait here."),
            ("Tu ne dois pas partir.", "You must not leave."), ("Il a dû partir.", "He must have left."),
        ] {
            let all = Set(EnglishVariants.all([english], french: french).map(\.text))
            XCTAssertEqual(all, [english], french)
        }
    }

    func testHisOrHer() {
        func all(_ english: String, _ french: String) -> Set<String> { Set(EnglishVariants.all([english], french: french).map(\.text)) }
        for (french, english, other) in [
            ("Je lui donne mon adresse.", "I gave him my address.", "I gave her my address."), ("Son discours était long.", "Her speech was long.", "His speech was long."),
            ("Demande-lui son nom.", "Ask her her name.", "Ask him his name."), ("Il porte son sac.", "He carried her bag.", "He carried his bag."),
            ("Peux-tu l'entendre ?", "Can you hear her?", "Can you hear him?"),
        ] { XCTAssertEqual(all(english, french), [english, other], french) }
        for (french, english) in [
            ("Il porte son sac.", "He carried his bag."), ("Elle vend sa maison.", "She sold her house."), ("Je danse avec lui.", "I danced with him."),
            ("Dis-lui que c'est bon.", "Tell him he can go."), ("J'aime le son du piano.", "I love his piano."), ("Je danse avec elle.", "I danced with her."),
        ] { XCTAssertEqual(all(english, french), [english], french) }
    }

    func testShortFormsAreListedOnce() {
        let exercise = Entry(id: "sentence/x", section: .sentences, topic: "", level: .a1, content: .translation(
            french: ["Qui a gagné ?"], english: ["Who won?"], isSentence: true)).exercise(toFrench: false)
        XCTAssertEqual(exercise.alternatives(to: "Who won?").map(\.text), ["Who has won?"])
    }

    func testPoetryInMyFreeTime() throws {
        let exercise = try XCTUnwrap(SentenceContent.entries.first { $0.id == "sentence/t6309482" }).exercise(toFrench: false)
        for strictness in CheckingRules.Strictness.allCases {
            for answer in ["I write poetry during my free time.", "I write poetry in my free time", "during my free time I write poetry"] {
                XCTAssertTrue(submit(answer, to: exercise, strictness).isCorrect, "\(strictness): \(answer)")
            }
            for answer in ["Poetry writes I in my free time.", "I write poetry in your free time.", "I read poetry in my free time.", "I write poetry for my free time."] {
                XCTAssertFalse(submit(answer, to: exercise, strictness).isCorrect, "\(strictness): \(answer)")
            }
        }
        let dog = Entry(id: "sentence/x", section: .sentences, topic: "", level: .a1, content: .translation(
            french: ["Le chien mord l'homme."], english: ["The dog bites the man."], isSentence: true)).exercise(toFrench: false)
        XCTAssertFalse(submit("The man bites the dog.", to: dog, .relaxed).isCorrect)
    }

    func testMovedWordsAreNotMistakes() {
        let diff = AnswerDiff.compare(typed: "I write poems during my free time", with: "In my free time, I write poetry.", language: .english)
        XCTAssertEqual(diff.typed.filter(\.isDifferent).map(\.text), ["poems ", "during "])
        XCTAssertEqual(diff.typed.filter { $0.mark == .moved }.map(\.text), ["I ", "write "])
        XCTAssertEqual(diff.answer.filter { $0.mark == .moved }.map(\.text), ["I ", "write "])
        XCTAssertEqual(diff.answer.filter(\.isDifferent).map(\.text), ["In ", "poetry."])
    }

    func testPrintAudit() throws {
        guard let path = ProcessInfo.processInfo.environment["AUDIT"] else { throw XCTSkip("only on request") }
        var lines: [String] = []
        for entry in SentenceContent.entries {
            let french = entry.answers(in: .french), english = entry.answers(in: .english)
            let person = entry.hint.map { $0.contains("vous") ? "vous" : "tu" }
            for new in SentenceVariants.french(french, english: english[0], person: person) where !french.contains(new.text) {
                lines.append("\(new.style)\t\(new.text)\t\(french[0])\t\(english[0])")
            }
        }
        try lines.joined(separator: "\n").write(toFile: path, atomically: true, encoding: .utf8)
    }

    func testAddedAnswersFitTheirSentences() throws {
        let originals = Dictionary(uniqueKeysWithValues: TatoebaContent.lines(of: "sentences").map { line in
            let fields = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            return (fields[0], Set(Word.split(fields[3])))
        })
        for (number, correction) in TatoebaContent.corrections {
            let original = try XCTUnwrap(originals[number], number)
            XCTAssertTrue(correction.removed.isSubset(of: original), "\(number): nothing to take out")
        }
        for entry in TatoebaContent.entries {
            let french = entry.answers(in: .french)
            XCTAssertFalse(french.isEmpty, entry.id)
            XCTAssertEqual(Set(french).count, french.count, entry.id)
            for text in french { XCTAssertNil(text.firstMatch(of: #/[\[\]^|;]|  /#), text) }
        }
    }

    /// Bad sentences that reading through every generated answer has turned up.
    func testNothingUngrammatical() {
        for (sentence, english, bad) in [
            ("Tu étais où hier ?", "Where were you yesterday?", ["Est-ce que tu étais où hier ?", "Étais-tu où hier ?"]),
            ("Et ton fils conduit-il ?", "And does your son drive?", ["Est-ce qu'Et ton fils conduit ?"]),
            ("On peut se parler ?", "Can we talk?", ["Nous pouvons se parler ?"]),
            ("Je n'oublierai jamais cette nuit.", "I will never forget that night.", ["Cette nuit, je n'oublierai jamais."]),
            ("Tu devrais être fier de toi-même.", "You should be proud of yourself.", ["Vous devriez être fier de toi-même."]),
            ("Nous nous sommes assis et avons chanté.", "We sat down and sang.", ["On s'est assis et avons chanté."]),
            ("Je suis restée couchée.", "I stayed in bed.", ["Je suis resté couchée."]),
        ] {
            let all = SentenceVariants.french([sentence], english: english, person: nil).map(\.text)
            for text in bad { XCTAssertFalse(all.contains(text), text) }
        }
        let known = SentenceVariants.french(["Tu sais où il est ?"], english: "Do you know where he is?", person: nil).map(\.text)
        XCTAssertTrue(known.contains("Sais-tu où il est ?") && known.contains("Est-ce que vous savez où il est ?"), "\(known)")
    }

    func testSlangIsLabelled() {
        let exercise = Entry(id: "sentence/x", section: .sentences, topic: "", level: .a1, content: .translation(
            french: ["Il travaille ici.", "Il bosse ici."], english: ["He works here."], isSentence: true)).exercise(toFrench: true)
        XCTAssertEqual(exercise.alternatives(to: "Il travaille ici."), [Alternative(text: "Il bosse ici.", label: "slang")])
        XCTAssertEqual(exercise.slang(in: "Il bosse ici."), ["bosse"])
        XCTAssertEqual(exercise.slang(in: "Il travaille ici."), [])
    }

    func testSlangDependsOnTheSentence() {
        for (text, words) in [
            ("Qui est ce type ?", ["type"]), ("Quels types de produits vendez-vous ?", []), ("Quel type d'information ?", []),
            ("On m'a piqué mon sac.", ["piqué"]), ("Quelqu'un m'a piqué tout mon argent.", ["piqué"]), ("Une abeille m'a piqué dans la forêt.", []),
            ("Il ira à l'hosto.", ["hosto"]), ("Fichez le camp !", ["fichez le camp"]), ("On sera à la bourre.", ["à la bourre"]),
            ("Je vais à l'école à pied.", []), ("Tu as un ordi ?", []), ("Ton mec a trop de boulot.", ["mec", "boulot"]),
        ] { XCTAssertEqual(Slang.words(in: text), words, text) }
    }
}
