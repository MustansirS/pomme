# Pomme: French Gate for iPhone

**Instagram and YouTube stay closed until you finish a short French exercise.** Finish one and both open for 15 minutes. You can also turn the blocking off and use the app just to learn French.

Everything works offline and stays on the phone: no account, no server, no tracking, no third-party code. It is a personal app, installed from Xcode or shared through TestFlight.

The Android version is [androide](https://github.com/MustansirS/androide).

| Locked | A right answer | Whole sentences | Every tense |
|:-:|:-:|:-:|:-:|
| <img src="docs/home.jpg" width="200" alt="The home screen, with the castle gate closed"> | <img src="docs/answer.jpg" width="200" alt="A right answer, with the wizard cheering"> | <img src="docs/sentence.jpg" width="200" alt="A sentence with the wrong word struck out and other ways to say it"> | <img src="docs/tenses.jpg" width="200" alt="The same person of a verb in every tense"> |

**Contents:** [What it does](#what-it-does) · [Install it](#install-it) · [Set up blocking](#set-up-blocking) · [How it decides what to ask](#how-it-decides-what-to-ask) · [How answers are checked](#how-answers-are-checked) · [Project layout](#project-layout) · [Change things](#change-things) · [Tests](#tests) · [Limits](#limits) · [Ideas for later](#ideas-for-later) · [Credits and licences](#credits-and-licences)

## What it does

### Nine sections, five levels

One switch on the home screen sets the level for the whole app, from A1 to C1. Questions are a mix around it that adapts to your answers: about half at your level at first, most of the rest from the levels below, and now and then one from the level above. This is how many there are at each level, counting the easier ones:

| Section | What you practise | A1 | A2 | B1 | B2 | C1 |
|---|---|--:|--:|--:|--:|--:|
| Vocabulary | Words by theme | 142 | 318 | 555 | 780 | 892 |
| Verbs | Infinitives, participles, 14 tenses, and whether *à*, *de* or nothing follows | 898 | 3,944 | 7,759 | 11,798 | 13,351 |
| Nouns | Gender, plurals, meanings | 78 | 141 | 186 | 222 | 240 |
| Prepositions | Place, time, countries, *à* and *de* | 25 | 47 | 64 | 72 | 75 |
| Adverbs | Meaning, forming, placing | 12 | 33 | 52 | 61 | 66 |
| Cognates and faux amis | Friends and false friends | 16 | 37 | 54 | 66 | 72 |
| Grammar | 19 topics, from articles to the subjunctive | 65 | 186 | 272 | 299 | 305 |
| Sentences | Whole sentences, both ways | 543 | 1,136 | 1,676 | 2,116 | 2,145 |
| Mixed | Any of the above in one exercise | | | | | |

### Exercises you can shape

Each section comes with ready-made exercises, and you can change, delete or add your own. An exercise has:

- 1 to 50 questions, in either direction or both
- its own topics, and for verbs its own tenses and verb groups
- relaxed, normal or strict checking
- 5 to 120 minutes of unlocked time, or none if it is only for practice

### The rest

- **Your progress** (tap your day streak) shows how long you practised in the last 7 or 30 days, per day and per section, and how much was right first time. It also shows how each level is going, and which mix of levels that gives you. A table counts how many questions you have answered and got right, for every section and level. Time stops counting when you leave the app or do nothing for a minute.
- **Your next level**: once you are ready for it, the home screen offers it. "Not yet" puts it off for two weeks. *Your progress* always shows how close you are.
- **Your skills** shows what is weak and what is strong, with an exercise made from your weak spots.
- **Sort words** lets you swipe away words you already know, from all levels or from one you choose. Words you get right on the first try in practice join them. They come back only as an occasional check, or when you test yourself on them.
- **Answer by speaking** (off until you turn it on in Settings) adds a microphone button wherever the answer is in French. It fills in the answer box and you check it yourself, so being misheard never counts against you. It goes by sound, so it can't tell "parle" from "parlent": what sounds right is written right.
- **Speaking test** (in Settings): say 20 things, four of them deliberately wrong, and see how well your phone understands you. Both use the iPhone's own speech recognition, and only the part that works without sending anything to Apple.
- **Words you're learning** lists what you said you don't know or haven't got right yet, and lets you practise just those. They also come sooner in your normal exercises.
- **Words you know** can be sorted from A to Z, grouped by gender or by 21 topics, and tested by kind, level or topic. You can also go through them like when sorting, and swipe away those you forgot.
- **Example sentences** with translations show every word in use, after you answer, on the card while you sort it, and in the list of words you know.
- **De or du, à or au?** (in Grammar) practises when *de* and *à* stand alone and when they take an article. The rule and a contrasting example follow every answer, and a guide has all the rules on one page.
- **What follows a verb** is explained whenever its meaning depends on it: *penser à* is to have in mind, *penser de* to have an opinion. A switch in Settings, off at first, also shows it in brackets after every verb, as in *penser (– / à / de)*.
- **Conjugation tables** appear after a verb answer, so you see the form among the others.
- **French read aloud** in the iPhone's own voice. It respects silent mode. For a better voice, download a French one in the iPhone's settings, under Accessibility.
- **Widgets** for the Lock Screen and Home Screen show a new word every ten minutes.
- **Six themes**, each with its own scene, characters, lettering and app icon: Transhumans (the one you start with), Medieval, Cyberpunk, Greek Myths, Eclipse and Cat King.

| Medieval | Cyberpunk | Greek Myths | Eclipse | Transhumans | Cat King |
|:-:|:-:|:-:|:-:|:-:|:-:|
| <img src="docs/medieval.jpg" width="160" alt="The Medieval theme"> | <img src="docs/cyberpunk.jpg" width="160" alt="The Cyberpunk theme"> | <img src="docs/greek-myths.jpg" width="160" alt="The Greek Myths theme"> | <img src="docs/eclipse.jpg" width="160" alt="The Eclipse theme"> | <img src="docs/transhumans.jpg" width="160" alt="The Transhumans theme"> | <img src="docs/cat-king.jpg" width="160" alt="The Cat King theme"> |

## Install it

You need a Mac with Xcode, an iPhone with iOS 17 or later, and a cable. A free Apple account is enough.

1. Open `FrenchGate.xcodeproj` in Xcode.
2. In the left column, click the blue **FrenchGate** at the top. Open **Signing & Capabilities**.
3. For the targets **FrenchGate** and **FrenchGateWidget**, tick **Automatically manage signing** and set **Team** to your name.
4. Connect the iPhone, unlock it, and trust the Mac if asked. On the iPhone, turn on **Settings › Privacy & Security › Developer Mode**.
5. At the top of the Xcode window, choose your iPhone from the list of devices, then press **▶**.
6. If the iPhone refuses to open the app, go to **Settings › General › VPN & Device Management** and trust your account.

With a free account **the app stops opening after 7 days**. Connect the iPhone and press ▶ again. Your progress is kept, as long as you don't delete the app.

With a paid developer account it lasts a year, and you can share the app with friends through TestFlight: see [docs/testflight.md](docs/testflight.md).

If Xcode says the app's identifier is taken, change `com.frenchgate.personal` to something of your own. It appears in the targets' settings, and as `group.com.frenchgate.personal` in the App Group that the app and the widget share.

## Set up blocking

Apple reserves real app blocking for paid developer accounts, so French Gate uses the Shortcuts app instead. You build this once, in about five minutes. The app shows the same steps under **Set up blocking**, and tells you when it is connected.

1. In Shortcuts, go to **Automation** and make a new one.
2. Pick **App** and choose Instagram and YouTube. Tick **Is Opened**, untick **Is Closed**, and choose **Run Immediately**.
3. Start from blank, and add French Gate's action **Are My Apps Unlocked?**
4. Below it, add an **If**. Leave it as "If Are My Apps Unlocked? is Yes".
5. Add French Gate's action **Start French Exercise**, and drag it between **Otherwise** and **End If**.
6. Tap **Done** and open Instagram. You should land in a French exercise.

```mermaid
flowchart LR
    A[You open Instagram] --> B{Are My Apps<br>Unlocked?}
    B -- Yes --> C[Instagram stays open]
    B -- No --> D[French Gate starts an exercise]
    D -- Finished --> E[Both apps open<br>for the time you earned]
    D -- Left early --> F[Still locked. You can carry on<br>within 10 minutes]
```

To stop blocking for a while, use the switch in the app's settings. The automation can stay.

## How it decides what to ask

- **New material** is a mix of levels that follows your answers, in each section separately. At first, about half comes from your own level, 45% from the levels below (mostly the nearest one) and 5% from the level above. When the easier questions go well, they shrink to about 15% (30% for verbs) and harder ones grow to at most 15% for vocabulary and 4% for grammar and sentences. When they go badly, they grow to 60% or more, and harder ones stop. Only your first answer to a question counts, and only the last 20 questions of each level. About one new conjugation in seven is of *être*, *avoir*, *aller* or *faire*.
- **Ready for the next level** means at least 40 different questions at your level, 85% of them right, and no section below 70%. It looks at the last 20 questions of each section, and at your latest answer to each, so what you have learned since the first time counts. A section only counts against you after 10 questions.
- **Reviews** come back after a day, then less and less often. Something counts as *learned* once you have got it right three times over at least four days, or for a single word, as soon as you get it right on the first try.
- **Skills** such as "Imparfait" or "Nouns: Gender" get a score in which recent answers count more. They are shared: missing the imparfait in Verbs also brings up sentences that use it.
- **Lean towards**, in the exercise editor, sets the mix: balanced, weak spots, new material or reviews.
- Only the **first try** counts. Unless you turn it off, a missed question returns later in the same exercise until it is right.

## How answers are checked

| Checking | Small typo | Missing accent | Casual French (*J'aime pas*) |
|---|---|---|---|
| Relaxed | forgiven | forgiven | accepted |
| Normal | forgiven in sentences, and pointed out | forgiven, and pointed out | shown the written form |
| Strict | wrong | wrong | shown the written form |

Verb and grammar forms must always be exact: *parle* is never accepted for *parlé*.

**Masculine or feminine**: either is right for adjectives (*grand*, *grande*) and for words for people (*le voisin*, *la voisine*), because the English doesn't say which one is meant. The other form is shown after the answer, also for sentences (*je suis fatigué*, *je suis fatiguée*) and verb forms (*je suis allé*, *je suis allée*).

For sentences, any correct wording should count. The app works out question forms, *tu* or *vous*, *nous* or *on*, and *je vais faire* or *je ferai*, and about 1,650 sentences have more answers added by hand. Slang words are marked as slang. When the app still misses a correct answer, **I was right** makes it count from then on.

## Project layout

```
FrenchGateCore/       The rules and all French content. No screens, so it can be tested on the Mac in seconds.
  Sources/FrenchGateCore/   Exercises, conjugation, answer checking, reviews, skills, unlocking
  Sources/WordDeck/         The small part the widget needs
FrenchGate/           The app: screens, drawings, themes, storage, Shortcuts actions
FrenchGateWidget/     The widgets
FrenchGateUITests/    Tests that use the app like a person would
tools/                Scripts for tests, sentences and pictures
docs/                 Pictures for this page, and notes on sharing through TestFlight
```

It is written in Swift 6 with SwiftUI and SwiftData.

## Change things

| To | Do this |
|---|---|
| Add words | Add `french = english` lines in `VocabularyContent.swift` or `MoreVocabulary.swift`. Separate several right answers with ` / ` |
| Correct a sentence, or accept more answers | Edit `Resources/more_answers.tsv`. Its first lines explain the format |
| Correct a word's topics or gender | Edit `Resources/words.tsv`: `French\|topic;topic\|gender\|singular of a plural`. Every new word needs a line, and the tests name any that is missing |
| Remove a sentence | Add its Tatoeba number to `tools/sentences_rejected.txt` and rerun `tools/build_sentences.py` |
| Change what follows a verb (*à*, *de* or nothing) | Edit `Resources/verb_links.tsv`. Its first lines explain the format |
| Change the rules or questions of "De or du, à or au?" | Edit `Resources/article_rules.tsv`. Its first lines explain the format |
| Change an example sentence | Edit `Resources/examples.tsv` |
| Add an adjective or a word for a person | Add its forms for both genders to `Resources/genders.tsv` too, unless they are the same |
| Mark a word as slang | Add it in `Slang.swift` |
| Add a theme | A name in `Theme.swift`, colours and lettering in `Looks.swift`, scene and cast in `ThemePacks.swift`. It won't build until everything required is there |
| Add pictures | `swift tools/add_pictures.swift FOLDER CATALOG "file name=name in app=size"` |
| Recolour the Transhumans | Edit `tools/ink_pictures.swift`, then `swift tools/ink_pictures.swift FOLDER_WITH_PNGS ../androide/app/src/main/res`, for both apps |

A change to the content or rules has to be made in [androide](https://github.com/MustansirS/androide) too.

## Tests

```
swift test --package-path FrenchGateCore                 # the rules, on the Mac
bash tools/test.sh OUTPUT_FOLDER SIMULATOR SIMULATOR SIMULATOR   # everything
```

The second also uses the app in three simulators at once and builds it for the iPhone. `xcrun simctl list devices` lists the simulators' ids. Screenshots of most screens are saved with the results.

GitHub can run all of them too, but for now only when started by hand (**Actions > Tests > Run workflow**), because it is short of Macs. So run them here before each pull request. A new app test has to be added to one of the three lists in `tools/test.sh`, or the run stops and says so.

## Versions

The number says how much changed: **1.1.1** only repairs something, **1.2.0** adds something, and **2.0.0** is a very big change. The two apps are numbered separately.

To make a new version:

1. Add it at the top of `FrenchGateCore/Sources/FrenchGateCore/Resources/whats_new.md`, with a few lines on what changed, written for the people who use the app.
2. Give **MARKETING_VERSION** the same number in Xcode: the **Version** of both targets, under **General**. A test fails if you forget.
3. Merge it. GitHub then makes a release with the same notes.

After an update, the app shows these notes once, with those of any version that was skipped. They can be read again in Settings.

## Limits

- The gate checks when an app **opens**. If time runs out while you are already in Instagram, it closes the next time you open it.
- Websites are not blocked, and anyone can switch the automation off. It is a nudge, not a lock.
- Progress lives only on the phone. Deleting the app deletes it, and there is no export yet.
- B1 and above have few questions in some topics.
- There is no C2.

## Ideas for later

- Your own word lists, and multiple choice as a way to answer
- Export and import of your progress
- Listening exercises, and "listen and repeat"
- More questions at B1 and above, and C2

## Credits and licences

- Most sentences, and most questions in "De or du, à or au?", come from [Tatoeba](https://tatoeba.org), written and translated by its volunteers, under [CC BY 2.0 FR](https://creativecommons.org/licenses/by/2.0/fr/). Some were given extra accepted answers.
- The pictures in Greek Myths are by the Etsy seller terrafique, bought and used with permission. They are not free to take from here: please buy your own copy from the seller.
- The characters in Transhumans are drawn by [Pablo Stanley](https://www.transhumans.xyz), who gave them away under [CC0](https://creativecommons.org/publicdomain/zero/1.0/). The colours were added for this app.
- The characters in Cat King are by Josef Sparrow ([facesfilledwithflies](https://www.deviantart.com/facesfilledwithflies)), used with his permission. They remain his, all rights reserved, so ask him before using them in anything else.
- The rules in "De or du, à or au?" were checked against [Tex's French Grammar](https://www.laits.utexas.edu/tex/gr/det4.html), the [Académie française](https://www.dictionnaire-academie.fr/article/QDL064), the [OQLF](https://vitrinelinguistique.oqlf.gouv.qc.ca/23514/la-grammaire/les-determinants/determinants-indefinis/de-dans-une-phrase-negative) and [French Today](https://www.frenchtoday.com/?p=646). The explanations are our own.
- The other drawings are drawn in code, and the remaining content was written for this app. Levels follow common CEFR practice but are a judgement.

**The code has no open licence.** You are welcome to read it and learn from it, but please ask before you copy it or publish an app made from it. The material listed above keeps its own terms.
