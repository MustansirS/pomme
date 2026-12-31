import FrenchGateCore
import SwiftUI
import XCTest

/// Each test starts with its own empty storage, as if the app had just been installed.
@MainActor
final class SessionFlowTests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = name.contains("Readable")
        // Silent, or the Mac would be talking all through the tests.
        app.launchArguments = ["-testRun", UUID().uuidString, "-readAnswersAloud", "NO", "-stillPictures", "YES"]
    }

    /// `waitForExistence` always takes a second, even for something already on screen.
    private func appears(_ element: XCUIElement, within seconds: TimeInterval = 5) -> Bool {
        element.exists || element.waitForExistence(timeout: seconds)
    }

    private var status: XCUIElement { app.descendants(matching: .any)["lock-status"].firstMatch }

    private func expectStatus(_ word: String) {
        XCTAssertTrue(appears(status, within: 10))
        XCTAssertEqual(status.label, "Instagram and YouTube are \(word)")
    }

    private func open(_ section: String) {
        let row = app.buttons["section-\(section)"]
        for _ in 0..<6 where !(row.exists && row.isHittable) { app.swipeUp() }
        row.tap()
    }

    private func start(_ session: String) {
        XCTAssertTrue(appears(app.buttons["session-\(session)"]))
        app.buttons["session-\(session)"].tap()
        XCTAssertTrue(appears(app.staticTexts["prompt"]))
    }

    private func goBack() { app.navigationBars.buttons.firstMatch.tap() }

    private lazy var exercises: [Exercise] = FrenchGateCore.Section.withContent.flatMap { section in
        Catalog.entries(for: SessionType(section: section) {
            $0.verbs = VerbOptions(practice: Set(VerbOptions.Practice.allCases), tenses: Set(Tense.allCases))
        }, level: .c1)
    }.flatMap { [$0.exercise(toFrench: true), $0.exercise(toFrench: false)] }

    @discardableResult
    private func answerCurrentWord(wrongly: Bool = false, withButton: Bool = false, _ change: (String) -> String = { $0 }) -> Exercise {
        XCTAssertTrue(appears(app.staticTexts["prompt"]))
        let prompt = app.staticTexts["prompt"].label, instruction = app.staticTexts["instruction"].label
        let exercise = exercises.first { $0.prompt == prompt && $0.instruction == instruction }!
        if !exercise.choices.isEmpty {
            let choice = wrongly ? exercise.choices.first { $0 != exercise.accepted[0] }! : exercise.accepted[0]
            app.buttons["choice-\(choice)"].tap()
            XCTAssertTrue(appears(app.buttons["Continue"]))
            return exercise
        }
        let field = app.descendants(matching: .any)["answer"].firstMatch
        // On a slow computer, tapping a field that is already active opens its edit menu, which swallows the typing.
        if field.value(forKey: "hasKeyboardFocus") as? Bool != true { field.tap() }
        let answer = wrongly ? "zut" : change(exercise.accepted[0])
        if withButton {
            field.typeText(answer)
            // Simulated typing hides the on-screen keyboard, then it returns and moves the button.
            Thread.sleep(forTimeInterval: 3)
            app.buttons["Check"].tap()
        } else {
            field.typeText(answer + "\n")
        }
        XCTAssertTrue(appears(app.buttons["Continue"]))
        return exercise
    }

    private func finishSession() {
        for _ in 0..<40 {
            answerCurrentWord()
            app.buttons["Continue"].tap()
            // Either the next question or the result is up by now.
            if app.staticTexts["right first time"].exists { return }
            if !app.staticTexts["prompt"].exists, appears(app.staticTexts["right first time"], within: 3) { return }
        }
        XCTFail("The session never finished")
    }

    private func screenshot(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testDeOrDu() {
        app.launchArguments += ["-blockingOn", "NO", "-level", "2"]
        app.launch()
        open("grammar")
        app.buttons["article-guide"].tap()
        let rule = app.descendants(matching: .any)["article-rule"].firstMatch
        XCTAssertTrue(appears(rule))
        XCTAssertTrue(rule.label.contains("Some of something"), rule.label)
        screenshot("91-guide-de")
        app.buttons["À, au or aux?"].tap()
        XCTAssertTrue(rule.label.contains("To the, at the"), rule.label)
        screenshot("92-guide-a")
        goBack()

        start("De or du, à or au?")
        screenshot("93-article-choices")
        XCTAssertFalse(rule.exists)
        for wrongly in [false, true] {
            let exercise = answerCurrentWord(wrongly: wrongly)
            XCTAssertTrue(appears(rule))
            XCTAssertTrue(rule.label.contains(ArticleRule.of(exercise)!.title), rule.label)
            XCTAssertFalse(app.descendants(matching: .any)["verb-links"].exists)
            screenshot(wrongly ? "95-article-wrong" : "94-article-right")
            app.buttons["Continue"].tap()
        }
    }

    func testWhatFollowsAVerb() {
        app.launchArguments += ["-blockingOn", "NO", "-level", "5"]
        app.launch()
        let panel = app.descendants(matching: .any)["verb-links"].firstMatch
        open("verbs")
        for _ in 0..<4 where !app.buttons["session-À, de or nothing?"].isHittable { app.swipeUp() }
        start("À, de or nothing?")
        XCTAssertFalse(app.buttons["Check"].exists, "a tap is the answer")
        screenshot("81-choices")
        XCTAssertFalse(panel.exists)
        answerCurrentWord()
        XCTAssertTrue(appears(panel))
        XCTAssertTrue(app.descendants(matching: .any)["feedback"].firstMatch.label.contains("Correct"))
        screenshot("82-choice-right")
        app.buttons["Continue"].tap()
        answerCurrentWord(wrongly: true)
        XCTAssertFalse(app.buttons["I was right"].exists)
        screenshot("83-choice-wrong")
        app.buttons["Continue"].tap()
        app.buttons["Leave"].tap()
        goBack()

        // Brackets show only once they are switched on.
        let gear = app.buttons["Settings"]
        for _ in 0..<6 where !gear.isHittable { app.swipeDown() }
        gear.tap()
        let toggle = app.switches["Show à and de after verbs"]
        for _ in 0..<4 where !toggle.isHittable { app.swipeUp(velocity: .slow) }
        XCTAssertEqual(toggle.value as? String, "0")
        toggle.switches.firstMatch.tap()
        XCTAssertEqual(toggle.value as? String, "1")
        screenshot("84-verb-setting")
        goBack()
        open("verbs")
        start("Conjugations")
        // About one verb in three takes something. Right answers bring new verbs, while wrong ones and an exercise left early come back.
        for _ in 0..<40 where !app.staticTexts["prompt"].label.contains("(") {
            answerCurrentWord()
            app.buttons["Continue"].tap()
            if !app.staticTexts["prompt"].exists, appears(app.buttons["Done"], within: 3) {
                app.buttons["Done"].tap()
                start("Conjugations")
            }
        }
        XCTAssertTrue(app.staticTexts["prompt"].label.contains("("), app.staticTexts["prompt"].label)
        screenshot("85-brackets")
        // Not with a button: they move while the keyboard comes back.
        let field = app.descendants(matching: .any)["answer"].firstMatch
        field.tap()
        field.typeText("zut\n")
        XCTAssertTrue(appears(app.buttons["Continue"]))
        for _ in 0..<4 where !(panel.exists && panel.isHittable) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(panel.exists)
        screenshot("86-explained")
    }

    func testLeavingEarnsNothingAndFinishingUnlocksAcrossRestart() {
        app.launch()
        expectStatus("locked")
        screenshot("1-home-locked")

        open("vocabulary")
        screenshot("2-section")
        start("Quick 5")
        app.buttons["I don't know"].tap()
        XCTAssertTrue(appears(app.buttons["Continue"]))
        screenshot("3-missed")
        app.buttons["Continue"].tap()
        answerCurrentWord()
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "example").count, 2, "the word in two sentences")
        // Right first time, so the word is known from now on, unless the user would rather practise it.
        XCTAssertEqual(app.staticTexts["changed-word"].label, "Added to the words you know.")
        screenshot("4-correct")
        app.buttons["keep-practising"].tap()
        XCTAssertEqual(app.staticTexts["changed-word"].label, "It stays in your practice.")
        app.buttons["Continue"].tap()
        app.buttons["Leave"].tap()
        XCTAssertTrue(appears(app.buttons["session-Quick 5"]), "back in the same section")
        goBack()
        expectStatus("locked")

        // The unfinished session survives the app being closed.
        app.terminate()
        app.launch()
        expectStatus("locked")
        open("vocabulary")
        XCTAssertTrue(appears(app.buttons["session-Quick 5"]))
        XCTAssertTrue(app.buttons["session-Quick 5"].label.contains("Resume"))
        start("Quick 5")
        finishSession()
        XCTAssertTrue(app.staticTexts["4 of 5"].exists)
        XCTAssertTrue(app.staticTexts["Unlocked for 15 minutes"].exists)
        XCTAssertFalse(app.staticTexts["go-back"].exists, "nobody asked for Instagram")
        XCTAssertTrue(app.staticTexts["what-happens-next"].label.contains("3 words you got right are now among the words you know. Anything else"))
        screenshot("5-finished")

        app.terminate()
        app.launch()
        expectStatus("unlocked")
        // Progress shows from the first day: five practised, one of them missed.
        let progress = app.descendants(matching: .any)["progress"].firstMatch
        for _ in 0..<4 where !(progress.exists && progress.isHittable) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(app.staticTexts["5, Practised"].exists)
        XCTAssertTrue(app.staticTexts["1, To retry"].exists)
        XCTAssertTrue(app.staticTexts["1, On the way"].exists)
        XCTAssertTrue(app.staticTexts["3, Learned"].exists)
        screenshot("6-home-unlocked")
        app.swipeUp(velocity: .slow)
        screenshot("61-progress")
    }

    func testLearningWithBlockingOff() {
        app.launchArguments += ["-blockingOn", "NO"]
        app.launch()
        XCTAssertTrue(appears(app.buttons["Level A1"], within: 10))
        XCTAssertFalse(status.exists)
        open("sentences")
        start("Into French")

        // A valid translation the app does not know can be overruled.
        answerCurrentWord(wrongly: true, withButton: true)
        screenshot("7-sentence")
        app.buttons["I was right"].tap()
        XCTAssertFalse(app.buttons["I was right"].exists)
        app.buttons["Continue"].tap()
        finishSession()
        XCTAssertTrue(app.staticTexts["5 of 5"].exists)
        XCTAssertFalse(app.staticTexts["go-back"].exists)

        // The answer is remembered, and can be taken back in Settings.
        app.buttons["Done"].tap()
        goBack()
        app.swipeDown()
        app.swipeDown()
        app.buttons["Settings"].tap()
        let added = app.descendants(matching: .any)["own-answers"].firstMatch
        XCTAssertTrue(appears(added))
        added.tap()
        XCTAssertTrue(appears(app.buttons["Remove zut"]))
        screenshot("71-own-answers")
        app.buttons["Remove zut"].tap()
        XCTAssertTrue(app.buttons["Remove zut"].waitForNonExistence(timeout: 5))
        goBack()
        XCTAssertFalse(added.exists)
    }

    func testFeedbackOnSentences() {
        app.launchArguments += ["-blockingOn", "NO", "-level", "2"]
        app.launch()
        XCTAssertTrue(appears(app.buttons["Settings"], within: 10))
        open("sentences")
        start("Into French")
        let feedback = app.descendants(matching: .any)["feedback"].firstMatch, others = app.descendants(matching: .any)["alternatives"].firstMatch

        // A doubled letter in a long word is a slip, not a mistake.
        var sawAlternatives = false
        answerCurrentWord { answer in
            guard let word = answer.split(whereSeparator: { !$0.isLetter }).max(by: { $0.count < $1.count }) else { return answer }
            return answer.replacing(word, with: word.prefix(2) + word.dropFirst(), maxReplacements: 1)
        }
        XCTAssertTrue(feedback.label.contains("Almost perfect"), feedback.label)
        sawAlternatives = others.exists
        screenshot("72-almost")
        app.buttons["Continue"].tap()

        // One word too many is a mistake, and the nearest right answer is shown.
        let exercise = answerCurrentWord { "zut " + $0 }
        XCTAssertTrue(feedback.label.contains("Not quite"), feedback.label)
        XCTAssertTrue(feedback.label.contains(exercise.accepted[0]), feedback.label)
        sawAlternatives = sawAlternatives || others.exists
        screenshot("73-marked")
        // The last word put first is right, but in another place.
        var sawMoved = false
        for _ in 0..<6 where !sawAlternatives || !sawMoved {
            app.buttons["Continue"].tap()
            guard appears(app.staticTexts["prompt"], within: 3) else { break }
            answerCurrentWord { answer in
                let words = answer.split(separator: " ")
                return (["zut", words.last!] + words.dropLast()).joined(separator: " ")
            }
            sawAlternatives = sawAlternatives || others.exists
            if !sawMoved, feedback.label.contains("belong in another place") {
                sawMoved = true
                screenshot("75-moved")
            }
        }
        XCTAssertTrue(sawMoved, "no word was marked as being in another place")
        XCTAssertTrue(sawAlternatives, "none of the sentences showed another way to say it")
        screenshot("74-alternatives")
    }

    func testSentByABlockedApp() {
        app.launchArguments += ["-sentByBlockedApp", "YES"]
        app.launch()
        finishSession()
        XCTAssertEqual(app.staticTexts["go-back"].label, "You can go back to Instagram or YouTube now.")
        screenshot("51-go-back")
    }

    func testBlockingSwitchInSettings() {
        app.launch()
        expectStatus("locked")
        for blocking in [false, true] {
            app.buttons["Settings"].tap()
            let toggle = app.switches["Block Instagram and YouTube"].firstMatch
            XCTAssertTrue(appears(toggle))
            // Taps are ignored while the page is still sliding in.
            Thread.sleep(forTimeInterval: 0.7)
            toggle.switches.firstMatch.tap()
            XCTAssertEqual(toggle.value as? String, blocking ? "1" : "0")
            goBack()
            XCTAssertTrue(appears(app.buttons["Level A1"]))
            // The home screen may still show its old state for a moment.
            XCTAssertTrue(blocking ? appears(status) : status.waitForNonExistence(timeout: 5))
            Thread.sleep(forTimeInterval: 0.5)
            XCTAssertEqual(status.exists, blocking, "and it stays that way")
        }
    }

    /// Runs with the moving pictures on.
    func testPracticeSessionDoesNotUnlock() {
        app.launchArguments = Array(app.launchArguments.prefix(4))
        app.launch()
        expectStatus("locked")
        app.descendants(matching: .any)["skills"].firstMatch.tap()
        XCTAssertTrue(appears(app.staticTexts["Your skills"]))
        screenshot("99-no-skills-yet")
        goBack()
        open("vocabulary")
        start("Practice")
        finishSession()
        Thread.sleep(forTimeInterval: 2.5)
        screenshot("95-dragon")
        app.buttons["Done"].tap()
        goBack()
        expectStatus("locked")
    }

    func testLevelAndTenseControls() {
        app.launch()
        XCTAssertTrue(appears(app.buttons["Level B1"], within: 10))
        app.buttons["Level B1"].tap()
        open("verbs")
        XCTAssertTrue(appears(app.staticTexts["Level B1"]))
        app.buttons["New exercise"].tap()
        let name = app.textFields["Name"]
        XCTAssertTrue(appears(name))
        name.tap()
        name.typeText("Imparfait")

        func toggle(_ element: XCUIElement) {
            for _ in 0..<8 where !(element.exists && element.isHittable) { app.swipeUp(velocity: .slow) }
            element.switches.firstMatch.tap()
        }
        for kind in ["er", "ir"] { toggle(app.switches["kind-\(kind)"].firstMatch) }
        screenshot("8-groups")
        toggle(app.switches["Match my level (B1)"].firstMatch)
        screenshot("8-tenses")
        for tense in Tense.allCases where tense.level <= .b1 && tense != .imperfect {
            toggle(app.switches["tense-\(tense.rawValue)"].firstMatch)
        }
        app.buttons["Save"].tap()

        start("Imparfait")
        for number in 1...3 {
            XCTAssertEqual(app.staticTexts["instruction"].label, "Imparfait")
            XCTAssertTrue(app.staticTexts["verb-group"].label.hasPrefix("group 3"), "only the group that was left on")
            if number == 1 { screenshot("9-question") }
            let exercise = answerCurrentWord(wrongly: number == 1)
            XCTAssertTrue(app.descendants(matching: .any)["present-reference"].firstMatch.exists, "after a miss and after a hit")
            if number < 3 { screenshot("9-conjugation-\(number)") }
            if number == 2 {
                let conditional = app.descendants(matching: .any)["every-\(Tense.conditional.rawValue)"].firstMatch
                // The buttons at the bottom cover whatever scrolls behind them.
                for _ in 0..<6 where conditional.frame.maxY > app.buttons["Continue"].frame.minY { app.swipeUp(velocity: .slow) }
                let short = conditional.label
                conditional.tap()
                Thread.sleep(forTimeInterval: 0.5)
                let hasOnePerson = exercise.id.contains("/pleuvoir/") || exercise.id.contains("/falloir/")
                XCTAssertTrue(hasOnePerson || conditional.label.count > short.count, "all persons are listed")
                screenshot("9-every-tense")
            }
            app.buttons["Continue"].tap()
        }
        app.buttons["Leave"].tap()
        screenshot("9-sessions")

        // The présent can be switched off.
        app.buttons["Edit Imparfait"].tap()
        let choice = app.descendants(matching: .any)["present-reference-choice"].firstMatch
        for _ in 0..<8 where !(choice.exists && choice.isHittable) { app.swipeUp(velocity: .slow) }
        choice.tap()
        app.buttons["Off"].tap()
        let strictness = app.descendants(matching: .any)["strictness"].firstMatch
        scroll(to: strictness)
        strictness.tap()
        screenshot("81-strictness")
        app.buttons["Strict"].tap()
        app.buttons["Save"].tap()
        start("Imparfait")
        answerCurrentWord()
        XCTAssertFalse(app.descendants(matching: .any)["present-reference"].firstMatch.exists)
        XCTAssertFalse(app.descendants(matching: .any)["every-tense"].firstMatch.exists)
        app.buttons["Continue"].tap()
        app.buttons["Leave"].tap()

        // The level and the new session are still there after a restart.
        app.terminate()
        app.launch()
        XCTAssertTrue(appears(app.buttons["Level B1"], within: 10))
        XCTAssertTrue(app.buttons["Level B1"].isSelected)
        open("verbs")
        XCTAssertTrue(appears(app.buttons["session-Imparfait"]))
    }

    func testWeakSpotsAreFoundAndPractised() {
        app.launch()
        XCTAssertTrue(appears(app.buttons["Level A1"], within: 10))
        open("nouns")
        start("Le or la?")
        // Miss six words, each once: a missed word keeps coming back until it is answered.
        var missed = Set<String>()
        while missed.count < 6 {
            if missed.insert(app.staticTexts["prompt"].label).inserted {
                app.buttons["I don't know"].tap()
                XCTAssertTrue(appears(app.buttons["Continue"]))
            } else {
                answerCurrentWord()
            }
            app.buttons["Continue"].tap()
            XCTAssertTrue(appears(app.staticTexts["prompt"]))
        }
        app.buttons["Leave"].tap()
        goBack()
        let row = app.descendants(matching: .any)["skills"].firstMatch
        XCTAssertTrue(appears(row))
        row.tap()
        XCTAssertTrue(appears(app.staticTexts["Needs work"]))
        XCTAssertTrue(app.descendants(matching: .any)["Nouns: Gender"].firstMatch.exists)
        screenshot("91-skills")
        app.buttons["Practise my weak spots"].tap()
        answerCurrentWord()
        screenshot("92-weak-session")
    }

    func testSpeakerButtonAndReadingAloud() {
        app.launchArguments = Array(app.launchArguments.prefix(2)) + ["-stillPictures", "YES", "-blockingOn", "NO"]
        app.launch()
        XCTAssertTrue(appears(app.buttons["Settings"], within: 10))
        app.buttons["Settings"].tap()
        let toggle = app.switches["Read French aloud"].firstMatch
        XCTAssertTrue(appears(toggle))
        XCTAssertEqual(toggle.value as? String, "1", "on from the start")
        toggle.switches.firstMatch.tap()
        XCTAssertEqual(toggle.value as? String, "0")
        toggle.switches.firstMatch.tap()
        XCTAssertEqual(toggle.value as? String, "1")
        screenshot("96-voice-setting")
        goBack()

        open("sentences")
        start("Into French")
        XCTAssertFalse(app.buttons["speak"].exists, "it would give the answer away")
        let exercise = answerCurrentWord()
        XCTAssertTrue(app.buttons["speak"].exists)
        XCTAssertEqual(app.buttons["speak"].value as? String, exercise.accepted[0])
        app.buttons["speak"].tap()
        screenshot("97-speaker")
        app.buttons["Continue"].tap()
        app.buttons["Leave"].tap()
        XCTAssertTrue(appears(app.buttons["session-Into English"]))
        start("Into English")
        XCTAssertTrue(app.buttons["speak"].exists, "the French is already on screen")
        screenshot("98-speaker-question")
    }

    func testSetupScreenLeadsToShortcuts() {
        app.launch()
        XCTAssertTrue(appears(app.buttons["setup"], within: 10))
        app.buttons["setup"].tap()
        XCTAssertTrue(appears(app.staticTexts["Set up blocking"]))
        screenshot("94-setup")
        app.buttons["Open Shortcuts"].tap()
        let shortcuts = XCUIApplication(bundleIdentifier: "com.apple.shortcuts")
        XCTAssertTrue(shortcuts.wait(for: .runningForeground, timeout: 20))
    }

    func testSentenceCreditIsShown() {
        app.launch()
        XCTAssertTrue(appears(app.buttons["Settings"], within: 10))
        app.buttons["Settings"].tap()
        XCTAssertTrue(appears(app.buttons["themes"]))
        let credit = app.descendants(matching: .any)["Tatoeba"].firstMatch
        // The end of the list is only there once it is scrolled to on a small iPhone.
        for _ in 0..<3 where !credit.exists { app.swipeUp() }
        XCTAssertTrue(appears(credit))
        screenshot("93-credit")
    }

    func testMixedSession() {
        app.launch()
        XCTAssertTrue(appears(app.buttons["Level A2"], within: 10))
        app.buttons["Level A2"].tap()
        open("mixed")
        start("A bit of everything")
        finishSession()
        XCTAssertTrue(app.staticTexts["10 of 10"].exists)
    }

    /// Taps a row of a menu that may still be opening. A long menu says its rows can't be tapped, so it goes by their place on the screen.
    private func choose(_ row: XCUIElement) {
        XCTAssertTrue(appears(row))
        // Its place is unknown while the menu moves, so wait until it is known and stays the same, and don't ask again.
        var place = CGRect.null
        for _ in 0..<30 {
            let now = row.frame
            if now == place, now.midX.isFinite, now.midY.isFinite { break }
            place = now
            Thread.sleep(forTimeInterval: 0.3)
        }
        guard place.midX.isFinite, place.midY.isFinite else { return XCTFail("the menu never opened") }
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: place.midX, dy: place.midY)).tap()
    }

    private func scroll(to element: XCUIElement) {
        for _ in 0..<6 where !(element.exists && element.isHittable) { app.swipeUp(velocity: .slow) }
    }

    func testSortingWords() {
        app.launch()
        XCTAssertTrue(appears(app.buttons["Level A1"], within: 10))
        let row = app.buttons["sort"]
        scroll(to: row)
        row.tap()
        let word = app.staticTexts["word"], tally = app.staticTexts["tally"]
        XCTAssertTrue(appears(word))
        let examples = app.descendants(matching: .any).matching(identifier: "example")
        XCTAssertEqual(examples.count, 1, "the word in a sentence, on its card")
        let firstExample = examples.firstMatch.label
        screenshot("sort-1")

        // One swipe each way, then the buttons.
        let first = word.label
        app.otherElements["sort-card"].firstMatch.swipeRight(velocity: .fast)
        XCTAssertTrue(appears(app.staticTexts["This time: 1 known, 0 to learn"]))
        XCTAssertNotEqual(word.label, first)
        XCTAssertEqual(examples.count, 1, "none for the word just sorted")
        XCTAssertNotEqual(examples.firstMatch.label, firstExample)
        screenshot("sort-11-next")
        let second = word.label
        app.otherElements["sort-card"].firstMatch.swipeLeft(velocity: .fast)
        XCTAssertTrue(appears(app.staticTexts["This time: 1 known, 1 to learn"]))
        app.buttons["Undo"].tap()
        XCTAssertTrue(appears(app.staticTexts["This time: 1 known, 0 to learn"]))
        XCTAssertEqual(word.label, second, "the last word comes back")

        for count in 2...8 {
            app.buttons["I know it"].tap()
            XCTAssertTrue(appears(app.staticTexts["This time: \(count) known, 0 to learn"]), tally.label)
        }
        XCTAssertEqual(app.staticTexts["sort-level"].label, "You know most of these, so here come A2 words too")
        screenshot("sort-2-harder")

        // The list shows them all, and any can be undone.
        app.buttons["known-words"].tap()
        XCTAssertTrue(appears(app.staticTexts["Words you know"]))
        screenshot("sort-3-list")
        // On a small screen it is further down.
        scroll(to: app.buttons["Undo \(second)"].firstMatch)
        app.buttons["Undo \(second)"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Undo \(second)"].waitForNonExistence(timeout: 5))
        goBack()
        XCTAssertTrue(appears(app.buttons["known-words"]))
        XCTAssertTrue(app.buttons["known-words"].label.contains("7 words"))

        // It is all still there after a restart.
        app.terminate()
        app.launch()
        scroll(to: row)
        XCTAssertTrue(row.label.contains("7 marked as known"), row.label)
        screenshot("sort-4-home")
    }

    func testSortingOneLevel() {
        app.launchArguments += ["-knownLevel", "5"]
        app.launch()
        XCTAssertTrue(appears(app.buttons["Level A1"], within: 20))
        scroll(to: app.buttons["sort"])
        app.buttons["sort"].tap()
        let note = app.staticTexts["sort-level"], b1 = app.buttons["Only B1 words"], c1 = app.buttons["Only C1 words"]
        XCTAssertTrue(appears(app.staticTexts["word"]))
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "selected == true")).firstMatch.exists, "none is chosen at first")
        XCTAssertEqual(note.label, "Level A1")
        b1.tap()
        XCTAssertTrue(b1.isSelected)
        XCTAssertEqual(note.label, "Only B1 words. Tap B1 again for all levels")
        screenshot("sort-level-b1")
        b1.tap()
        XCTAssertFalse(b1.isSelected)

        // The last word of a level, and then the level again.
        c1.tap()
        XCTAssertTrue(c1.isSelected)
        app.buttons["I know it"].tap()
        for again in [false, true] {
            if again { c1.tap() }
            XCTAssertTrue(appears(app.alerts["No more C1 words to sort"]))
            XCTAssertTrue(app.alerts.staticTexts["You already know all the words in our word bank that you should probably know at this level."].exists)
            if again { screenshot("sort-level-done") }
            app.alerts.buttons["OK"].tap()
            XCTAssertTrue(app.alerts.firstMatch.waitForNonExistence(timeout: 5))
            XCTAssertFalse(c1.isSelected)
            XCTAssertTrue(app.staticTexts["word"].exists, "words of other levels go on")
        }
    }

    func testWordsStillToLearn() {
        app.launchArguments += ["-knownLevel", "5"]
        app.launch()
        XCTAssertTrue(appears(app.buttons["Level A1"], within: 20))
        scroll(to: app.buttons["sort"])
        app.buttons["sort"].tap()
        XCTAssertTrue(appears(app.staticTexts["word"]))
        app.buttons["I don't"].tap()
        XCTAssertTrue(appears(app.staticTexts["This time: 0 known, 1 to learn"]))
        app.buttons["Only C1 words"].tap()
        let hard = app.staticTexts["word"].label
        app.buttons["I don't"].tap()
        XCTAssertTrue(appears(app.alerts["No more C1 words to sort"]))
        XCTAssertTrue(app.alerts.staticTexts["You've sorted all the C1 words in our word bank. You are still learning 1 of them."].exists)
        screenshot("learning-1-message")
        app.alerts.buttons["Show them"].tap()

        // Only that level's, then all of them.
        let practise = app.buttons["practise"], c1 = app.buttons["Only C1 words"]
        XCTAssertTrue(appears(practise))
        XCTAssertTrue(c1.isSelected)
        XCTAssertEqual(practise.label, "Practise this word")
        XCTAssertTrue(app.buttons["I know it now \(hard)"].exists)
        c1.tap()
        XCTAssertEqual(practise.label, "Practise these 2 words")
        screenshot("learning-2-list")
        practise.tap()
        for _ in 0..<2 {
            answerCurrentWord()
            app.buttons["Continue"].tap()
        }
        XCTAssertTrue(appears(app.staticTexts["2 of 2"]))
        XCTAssertTrue(app.staticTexts["what-happens-next"].label.contains("2 words you got right are now among the words you know"))
        app.buttons["Done"].tap()

        // Another one, known after all.
        scroll(to: app.buttons["sort"])
        app.buttons["sort"].tap()
        XCTAssertTrue(appears(app.staticTexts["word"]))
        XCTAssertTrue(app.buttons["learning-words"].label.contains("0 words"), app.buttons["learning-words"].label)
        let last = app.staticTexts["word"].label
        app.buttons["I don't"].tap()
        XCTAssertTrue(appears(app.staticTexts["This time: 0 known, 1 to learn"]))
        screenshot("learning-3-sort")
        app.buttons["learning-words"].tap()
        XCTAssertTrue(appears(app.buttons["I know it now \(last)"]))
        app.buttons["I know it now \(last)"].tap()
        XCTAssertTrue(app.buttons["practise"].waitForNonExistence(timeout: 5))
    }

    func testGoingThroughKnownWords() {
        app.launch()
        XCTAssertTrue(appears(app.buttons["Settings"], within: 10))
        scroll(to: app.buttons["sort"])
        app.buttons["sort"].tap()
        XCTAssertTrue(appears(app.staticTexts["word"]))
        for count in 1...3 {
            app.buttons["I know it"].tap()
            XCTAssertTrue(appears(app.staticTexts["This time: \(count) known, 0 to learn"]))
        }
        app.buttons["known-words"].tap()
        let start = app.buttons["recall"]
        XCTAssertTrue(appears(start))
        scroll(to: start)
        XCTAssertEqual(start.label, "Go through all 3 words")
        screenshot("recall-1-choose")
        start.tap()

        let word = app.staticTexts["word"], place = app.staticTexts["recall-place"], card = app.otherElements["sort-card"].firstMatch
        XCTAssertTrue(appears(app.staticTexts["Do you remember it?"]))
        XCTAssertEqual(place.label, "1 of 3")
        screenshot("recall-2-card")
        // The meaning waits for a tap.
        let meaning = app.staticTexts["meaning"], hint = app.buttons["Tap to see the meaning"]
        XCTAssertTrue(hint.exists)
        XCTAssertFalse(meaning.exists)
        XCTAssertFalse(app.descendants(matching: .any)["example"].exists)
        card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9)).tap()
        XCTAssertTrue(appears(meaning))
        XCTAssertFalse(hint.exists)
        screenshot("recall-2-shown")
        card.swipeRight(velocity: .fast)
        XCTAssertTrue(appears(app.staticTexts["This time: 1 remembered, 0 forgotten"]))
        XCTAssertEqual(place.label, "2 of 3")
        XCTAssertTrue(hint.exists, "hidden again for the next word")
        let forgotten = word.label
        card.swipeLeft(velocity: .fast)
        XCTAssertTrue(appears(app.staticTexts["This time: 1 remembered, 1 forgotten"]))
        app.buttons["Undo"].tap()
        XCTAssertTrue(appears(app.staticTexts["This time: 1 remembered, 0 forgotten"]))
        XCTAssertEqual(word.label, forgotten)
        app.buttons["I forgot"].tap()
        XCTAssertTrue(appears(app.staticTexts["This time: 1 remembered, 1 forgotten"]))
        app.buttons["I remember"].tap()
        XCTAssertTrue(appears(app.staticTexts["Those were all of them."]))
        screenshot("recall-3-done")
        goBack()
        XCTAssertTrue(appears(app.buttons["Go through all 2 words"]))
        XCTAssertFalse(app.buttons["Undo \(forgotten)"].exists)
    }

    func testKnownWordsTest() {
        app.launchArguments += ["-level", "1"]
        app.launch()
        XCTAssertTrue(appears(app.buttons["Settings"], within: 10))
        scroll(to: app.buttons["sort"])
        app.buttons["sort"].tap()
        XCTAssertTrue(appears(app.staticTexts["word"]))
        for count in 1...12 {
            app.buttons["I know it"].tap()
            XCTAssertTrue(appears(app.staticTexts["This time: \(count) known, 0 to learn"]))
        }
        app.buttons["known-words"].tap()
        let start = app.buttons["start-test"]
        XCTAssertTrue(appears(start))
        XCTAssertEqual(start.label, "Test me on 10 words")
        screenshot("test-1-choose")
        // Choosing a kind narrows down the test and the list.
        let kind = ["nouns", "verbs", "adjectives", "other"].map { app.buttons["kind-\($0)"] }.first { !$0.label.hasSuffix(" 0") }!
        kind.tap()
        XCTAssertTrue(kind.isSelected)
        let size = min(10, Int(kind.label.split(separator: " ").last!)!)
        XCTAssertEqual(start.label, "Test me on \(size) \(size == 1 ? "word" : "words")")
        screenshot("test-2-kind")
        app.buttons["All 12"].tap()
        // So does choosing a level. The words here are of A1 and harder ones, never of C1.
        let a1 = app.buttons["Level A1"], c1 = app.buttons["Level C1"]
        c1.tap()
        XCTAssertTrue(c1.isSelected)
        XCTAssertEqual(start.label, "No such words")
        a1.tap()
        XCTAssertTrue(start.label.hasPrefix("Test me on"), "more than one can be chosen")
        screenshot("test-2-level")
        a1.tap()
        c1.tap()
        XCTAssertEqual(start.label, "Test me on 10 words")
        // So does choosing a topic: the menu says how many words each one has.
        app.buttons["topic"].firstMatch.tap()
        let topic = app.buttons.matching(NSPredicate(format: "label MATCHES %@", ".+ \\([0-9]+\\)")).firstMatch
        XCTAssertTrue(appears(topic))
        let topicSize = min(10, Int(topic.label.split(separator: "(").last!.dropLast())!)
        screenshot("test-2-topics")
        choose(topic)
        XCTAssertTrue(appears(app.buttons["Test me on \(topicSize) \(topicSize == 1 ? "word" : "words")"]))
        app.buttons["topic"].firstMatch.tap()
        choose(app.buttons["Any topic"])

        // The list can be put in order and split up.
        app.buttons["order"].firstMatch.tap()
        choose(app.buttons["A to Z"])
        app.buttons["grouping"].firstMatch.tap()
        choose(app.buttons["By gender"])
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "identifier == 'group'")).firstMatch.exists)
        app.swipeUp()
        screenshot("test-2-by-gender")
        app.swipeDown()
        app.buttons["grouping"].firstMatch.tap()
        choose(app.buttons["By topic"])
        app.swipeUp()
        screenshot("test-2-by-topic")
        app.swipeDown()
        app.swipeDown()
        start.tap()

        // Two misses: the first is undone at once, the second at the end.
        answerCurrentWord(wrongly: true)
        XCTAssertTrue(app.staticTexts["changed-word"].label.contains("back in your practice"))
        screenshot("test-3-miss")
        app.buttons["keep-known"].tap()
        XCTAssertTrue(appears(app.staticTexts["It stays marked as known."]))
        app.buttons["Continue"].tap()
        for _ in 0..<2 {
            answerCurrentWord(wrongly: true)
            app.buttons["Continue"].tap()
        }
        for _ in 3..<10 {
            answerCurrentWord()
            app.buttons["Continue"].tap()
        }
        XCTAssertTrue(appears(app.staticTexts["7 of 10"]))
        XCTAssertTrue(app.staticTexts["Words you missed"].exists)
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label == 'Kept as known'")).count, 1)
        screenshot("test-4-finished")
        // Below longer words, the button can start out behind the bar with "Done".
        app.swipeUp()
        let keep = app.buttons["keep-known"].firstMatch
        keep.tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label == 'Kept as known'")).element(boundBy: 1).waitForExistence(timeout: 5))
        app.buttons["Done"].tap()

        // One of the twelve is gone.
        scroll(to: app.buttons["sort"])
        XCTAssertTrue(app.buttons["sort"].label.contains("11 marked as known"), app.buttons["sort"].label)
    }

    func testWordOpensFromTheWidget() {
        app.launch()
        XCTAssertTrue(appears(app.buttons["Level A1"], within: 10))
        let link = URL(string: "frenchgate://word?id=word/le%20tapis")!
        app.open(link)
        XCTAssertTrue(appears(app.buttons["Keep showing me"], within: 10))
        XCTAssertEqual(app.staticTexts["word"].label, "le tapis")
        screenshot("sheet")
        app.buttons["I know this"].tap()
        XCTAssertTrue(app.buttons["Keep showing me"].waitForNonExistence(timeout: 5))
        let row = app.buttons["sort"]
        scroll(to: row)
        XCTAssertTrue(row.label.contains("1 marked as known"), row.label)
    }

    /// With made-up ears that hear every trick only when they listen freely.
    func testSpeakingTest() {
        app.launchArguments += ["-madeUpEars", "YES"]
        app.launch()
        XCTAssertTrue(appears(app.buttons["Settings"], within: 10))
        app.buttons["Settings"].tap()
        let row = app.buttons["speaking-test"]
        scroll(to: row)
        row.tap()
        for (index, line) in Spoken.lines.enumerated() {
            XCTAssertTrue(appears(app.staticTexts["\(index + 1) of 20"]))
            XCTAssertEqual(app.staticTexts["say"].label, line.say)
            app.buttons["Speak"].tap()
            XCTAssertTrue(appears(app.buttons["Next"]))
            if line.isTrick {
                XCTAssertTrue(app.staticTexts["trick"].exists)
                screenshot("speaking-1-trick")
            }
            app.buttons["Next"].tap()
        }
        XCTAssertTrue(appears(app.staticTexts["Listening freely: 20 of 20"]))
        XCTAssertTrue(app.staticTexts["Knowing the answer: 16 of 20"].exists)
        screenshot("speaking-2-results")
        app.buttons["Copy the results"].tap()
    }

    /// The made-up ears always hear "zut 2 fois".
    func testAnsweringBySpeaking() {
        app.launchArguments += ["-madeUpEars", "YES", "-blockingOn", "NO"]
        app.launch()
        XCTAssertTrue(appears(app.buttons["Settings"], within: 10))
        let microphone = app.buttons["microphone"], field = app.descendants(matching: .any)["answer"].firstMatch
        open("sentences")
        start("Into French")
        XCTAssertFalse(microphone.exists, "off until it is turned on")
        app.buttons["Leave"].tap()
        XCTAssertTrue(appears(app.buttons["session-Into French"]))
        goBack()
        app.swipeDown()
        app.swipeDown()
        app.buttons["Settings"].tap()
        let toggle = app.switches["Answer by speaking"].firstMatch
        scroll(to: toggle)
        Thread.sleep(forTimeInterval: 0.7)
        XCTAssertEqual(toggle.value as? String, "0")
        toggle.switches.firstMatch.tap()
        XCTAssertEqual(toggle.value as? String, "1")
        screenshot("speaking-3-setting")
        goBack()

        open("sentences")
        start("Into French")
        XCTAssertTrue(appears(microphone))
        screenshot("speaking-4-button")
        microphone.tap()
        expectation(for: NSPredicate(format: "value == 'zut deux fois'"), evaluatedWith: field)
        waitForExpectations(timeout: 5)
        XCTAssertFalse(app.buttons["Continue"].exists, "nothing is checked until the user says so")
        screenshot("speaking-5-heard")
        app.buttons["Check"].tap()
        XCTAssertTrue(appears(app.buttons["Continue"]))
        XCTAssertFalse(microphone.exists)
        app.buttons["Continue"].tap()
        // Typing still works as before.
        answerCurrentWord()
        XCTAssertFalse(app.buttons["I was right"].exists)
        app.buttons["Continue"].tap()
        app.buttons["Leave"].tap()
        XCTAssertTrue(appears(app.buttons["session-Into English"]))
        start("Into English")
        XCTAssertFalse(microphone.exists, "the answer is in English")
    }

    func testAWordStandsUnderEachOfItsTopics() {
        app.launch()
        XCTAssertTrue(appears(app.buttons["Level A1"], within: 10))
        app.open(URL(string: "frenchgate://word?id=word/le%20poisson")!)
        XCTAssertTrue(appears(app.buttons["I know this"], within: 10))
        app.buttons["I know this"].tap()
        XCTAssertTrue(app.buttons["I know this"].waitForNonExistence(timeout: 5))
        scroll(to: app.buttons["sort"])
        app.buttons["sort"].tap()
        XCTAssertTrue(appears(app.buttons["known-words"]))
        app.buttons["known-words"].tap()
        XCTAssertTrue(appears(app.buttons["grouping"].firstMatch))
        app.buttons["grouping"].firstMatch.tap()
        choose(app.buttons["By topic"])
        app.swipeUp()
        XCTAssertTrue(appears(app.staticTexts["Animals (1)"]))
        XCTAssertTrue(app.staticTexts["Food and drink (1)"].exists)
        app.swipeUp()
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "label == 'Undo le poisson'")).count, 2)
        screenshot("test-two-topics")
        // It is one word, so taking it back once empties the list.
        app.buttons["Undo le poisson"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Animals (1)"].waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Food and drink (1)"].exists)
    }

    func testWhatsNew() {
        let news = app.buttons["close-news"]
        app.launchArguments += ["-sentByBlockedApp", "YES", "-seenVersion", "1.0.0"]
        app.launch()
        XCTAssertTrue(appears(app.staticTexts["prompt"], within: 10))
        XCTAssertFalse(news.exists, "never during an exercise")
        app.buttons["Leave"].tap()
        XCTAssertTrue(appears(news))
        XCTAssertTrue(app.staticTexts["Version \(WhatsNew.version)"].exists)
        Thread.sleep(forTimeInterval: 0.6)
        screenshot("whats-new")
        news.tap()
        XCTAssertTrue(news.waitForNonExistence(timeout: 5))

        // Only once, and never for a new user, whose version is the current one from the start.
        app.launchArguments.removeLast(4)
        app.launch()
        XCTAssertTrue(appears(app.buttons["Settings"], within: 10))
        XCTAssertFalse(news.waitForExistence(timeout: 1))
        app.buttons["Settings"].tap()
        let link = app.descendants(matching: .any)["whats-new-link"].firstMatch
        for _ in 0..<8 where !(link.exists && link.isHittable) { app.swipeUp() }
        link.tap()
        XCTAssertTrue(appears(app.staticTexts[WhatsNew.releases[0].changes[0].title]))
        screenshot("whats-new-again")
    }

    func testPracticeTime() {
        let practice = app.buttons["practice"], time = app.staticTexts["practice-time"]
        app.launchArguments += ["-blockingOn", "NO"]
        app.launch()
        XCTAssertTrue(appears(app.buttons["Settings"], within: 10))
        scroll(to: practice)
        practice.tap()
        XCTAssertTrue(appears(time))
        XCTAssertEqual(time.label, "0 min")
        screenshot("practice-empty")
        goBack()

        // One question, and the time it took.
        open("nouns")
        start("Le or la?")
        answerCurrentWord()
        app.buttons["Continue"].tap()
        XCTAssertTrue(appears(app.staticTexts["prompt"]))
        app.buttons["Leave"].tap()
        goBack()
        scroll(to: practice)
        practice.tap()
        XCTAssertTrue(appears(time))
        XCTAssertTrue(["under 1 min", "1 min"].contains(time.label), time.label)
        let today = app.buttons.matching(identifier: "day").element(boundBy: 6), details = app.staticTexts["day-details"]
        scroll(to: today)
        today.tap()
        XCTAssertTrue(details.label.contains("100% right first time. Nouns"), details.label)

        // Two months of it.
        app.launchArguments += ["-samplePractice", "YES", "-testRun", UUID().uuidString, "-level", "3"]
        app.launch()
        XCTAssertTrue(appears(app.buttons["Settings"], within: 10))
        scroll(to: practice)
        practice.tap()
        XCTAssertTrue(appears(time))
        let week = time.label
        screenshot("practice-1")
        app.buttons["30 days"].tap()
        XCTAssertNotEqual(time.label, week)
        XCTAssertEqual(app.buttons.matching(identifier: "day").count, 30)
        screenshot("practice-2-month")
        let verbs = app.descendants(matching: .any)["levels-verbs"].firstMatch
        scroll(to: verbs)
        verbs.tap()
        XCTAssertTrue(app.staticTexts["mix"].label.hasPrefix("Verbs: new questions are now "), app.staticTexts["mix"].label)
        app.swipeUp()
        screenshot("practice-3-levels")
        let all = app.descendants(matching: .any)["totals-all"].firstMatch
        scroll(to: all)
        XCTAssertTrue((all.value as? String ?? "").contains(" right of "), "\(all.value ?? "")")
        screenshot("practice-4-totals")
    }

    func testNextLevel() {
        app.launchArguments += ["-blockingOn", "NO", "-samplePractice", "YES", "-level", "1"]
        app.launch()
        let advice = app.descendants(matching: .any)["next-level"].firstMatch
        XCTAssertTrue(appears(advice, within: 10))
        XCTAssertTrue(advice.label.hasPrefix("You are ready for A2"), advice.label)
        screenshot("next-level-home")
        app.buttons["Not yet"].tap()
        XCTAssertTrue(advice.waitForNonExistence(timeout: 5))

        // The page with the progress still offers it.
        let practice = app.buttons["practice"]
        scroll(to: practice)
        practice.tap()
        let move = app.buttons["Move up to A2"]
        XCTAssertTrue(appears(app.staticTexts["practice-time"]))
        scroll(to: move)
        screenshot("next-level-page")
        move.tap()
        XCTAssertTrue(appears(advice))
        XCTAssertFalse(advice.label.contains("ready for A2"), advice.label)
        XCTAssertFalse(move.exists)
        goBack()
        for _ in 0..<4 where !app.buttons["Level A2"].isHittable { app.swipeDown() }
        XCTAssertTrue(app.buttons["Level A2"].isSelected)
    }

    func testEitherGenderIsRight() {
        app.launchArguments += ["-blockingOn", "NO", "-level", "1", "-startTopic", "Describing things"]
        app.launch()
        let feedback = app.descendants(matching: .any)["feedback"].firstMatch, others = app.descendants(matching: .any)["alternatives"].firstMatch
        var seen = 0
        for _ in 0..<10 where seen < 2 && !app.staticTexts["right first time"].exists {
            // The feminine whenever there is one, and then a mistake.
            let isMistake = seen == 1
            let exercise = answerCurrentWord(wrongly: isMistake) { self.feminine[$0] ?? $0 }
            if feminine[exercise.accepted[0]] != nil {
                XCTAssertTrue(feedback.label.contains(isMistake ? "Not quite" : "Correct"), feedback.label)
                XCTAssertTrue(appears(others))
                XCTAssertTrue(others.label.contains(isMistake ? "feminine" : "masculine"), others.label)
                screenshot(isMistake ? "gender-wrong" : "gender-right")
                seen += 1
            }
            app.buttons["Continue"].tap()
        }
        XCTAssertEqual(seen, 2)
    }
    private let feminine = ["grand": "grande", "petit": "petite", "bon": "bonne", "vieux": "vieille", "nouveau": "nouvelle", "beau": "belle", "froid": "froide", "heureux": "heureuse", "cher": "chère"]

    func testSwitchingThemes() {
        app.launch()
        XCTAssertTrue(appears(app.buttons["Settings"], within: 10))
        app.buttons["Settings"].tap()
        let themes = app.descendants(matching: .any)["themes"].firstMatch
        XCTAssertTrue(appears(themes))
        themes.tap()
        XCTAssertTrue(appears(app.buttons["theme-transhumans"]))
        XCTAssertTrue(app.buttons["theme-transhumans"].isSelected, "until another is chosen")
        // Ends on Cyberpunk, so that the restart has something to remember.
        for id in ["medieval", "olympus", "eclipse", "transhumans", "catKing", "cyberpunk"] {
            app.buttons["theme-\(id)"].tap()
            XCTAssertTrue(app.buttons["theme-\(id)"].isSelected)
            // The tap's own highlight fades first.
            Thread.sleep(forTimeInterval: 0.6)
            screenshot("theme-\(id)-1")
            app.swipeUp()
            screenshot("theme-\(id)-2")
            app.buttons["Open the gate"].tap()
            screenshot("theme-\(id)-open")
            app.swipeDown()
            app.swipeDown()
            goBack()
            XCTAssertTrue(appears(themes))
            screenshot("theme-\(id)-3")
            goBack()
            XCTAssertTrue(appears(status))
            screenshot("theme-\(id)-4")
            open("verbs")
            screenshot("theme-\(id)-5")
            start("Conjugations")
            app.buttons["I don't know"].tap()
            XCTAssertTrue(appears(app.buttons["Continue"]))
            screenshot("theme-\(id)-6")
            app.buttons["Continue"].tap()
            app.buttons["Leave"].tap()
            goBack()
            app.swipeDown()
            app.swipeDown()
            app.buttons["Settings"].tap()
            themes.tap()
            XCTAssertTrue(appears(app.buttons["theme-\(id)"]))
        }
        app.terminate()
        app.launch()
        app.buttons["Settings"].tap()
        XCTAssertTrue(appears(themes))
        themes.tap()
        XCTAssertTrue(appears(app.buttons["theme-cyberpunk"]))
        XCTAssertTrue(app.buttons["theme-cyberpunk"].isSelected)
    }

    /// Every theme must be readable: 4.5 to 1 is the accepted minimum for text.
    func testThemesAreReadable() {
        func brightness(_ color: Color) -> Double {
            var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0
            UIColor(color).getRed(&red, green: &green, blue: &blue, alpha: nil)
            let linear = [red, green, blue].map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
            return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]
        }
        for id in ThemeID.allCases {
            let look = Look.named(id)
            XCTAssertNotNil(UIFont(name: look.display, size: 20), "\(id): no font called \(look.display)")
            var pairs: [(String, Color, Color)] = []
            for (name, color) in [("text", look.text), ("muted", look.muted), ("action", look.action), ("good", look.good), ("bad", look.bad), ("accent", look.accent)] {
                for (place, back) in [("background", look.background), ("backgroundEnd", look.backgroundEnd), ("panel", look.panel)] { pairs.append(("\(name) on \(place)", color, back)) }
            }
            for (name, color) in [("action", look.action), ("good", look.good), ("bad", look.bad), ("accent", look.accent)] { pairs.append(("onAction on \(name)", look.onAction, color)) }
            for (name, a, b) in pairs {
                let (x, y) = (brightness(a), brightness(b)), ratio = (max(x, y) + 0.05) / (min(x, y) + 0.05)
                XCTAssertGreaterThanOrEqual(ratio, 4.5, "\(id): \(name)")
            }
        }
    }
}
