# French Gate: plan

Our shared reference. I tick things off here as they are built **and** tested.
Status: `[x]` done, `[~]` started, `[ ]` not started.

## What you asked for

1. **Vocabulary section.** Today's exercises (Standard, Quick 5, Hard 20, Practice) all move into it.
2. **New sections:** verbs, nouns, prepositions, cognates and faux amis (with English), adverbs, and as many of the basic grammar topics as possible.
3. **Careful control in Verbs.** Choose infinitives, participles or conjugations. For conjugations, choose exactly which tenses.
4. **Composite sections,** such as translating full sentences.
5. **A level switch for the whole app** (A1, A2, B1 and so on). Every question and exercise scales with it.

Still true from the original brief: Instagram and YouTube unlock together after an exercise, the app also works purely for learning, everything stays on the phone, and it is free.

## How it will work

### Levels
- One switch on Home sets your level. It applies everywhere at once.
- Every word, verb, tense and question has its own level. You see your level and below, never above.
- New material comes from your own level first. Easier material returns when it is due for review.
- Changing level never deletes progress.
- If you pick tenses yourself, your choice wins, even if a tense is above your level.
- Your own word lists have no level, so they are always available.

### Sections and exercises
- Home shows the level switch and the sections. Opening a section shows its saved exercises.
- Any exercise can be edited: length, topics, direction, checking rules, unlock time.
- Any exercise can be the one that unlocks Instagram and YouTube.

### Verbs

| Control | Choices |
|---|---|
| What to practise | Infinitives (meaning), past participles, present participles, conjugations. Any mix. |
| Tenses | "Match my level", or tick each one |
| After each answer | All persons: the whole tense next to the présent, then every other tense (tap one to see everyone). Same person: every tense for the person asked. Or off |
| Verb types | Regular -er, -ir, -re, irregular, reflexive |

| Level | Tenses added when matching your level |
|---|---|
| A1 | présent, futur proche, impératif |
| A2 | passé composé, imparfait, futur simple, passé récent |
| B1 | conditionnel présent, subjonctif présent, plus-que-parfait |
| B2 | futur antérieur, conditionnel passé, subjonctif passé |
| C1 | passé simple |

Verb answers are checked more strictly than vocabulary: `parle` is never accepted for `parlé`, even with missing accents allowed, because it is a different form.

### Exercises that adapt to you
- Every first try is remembered, and each skill (such as "Imparfait" or "Nouns: Gender") gets a score where recent answers count more. It is judged after five answers.
- **Your skills** on Home shows what needs work, what is getting there and what is strong, with a "Practise my weak spots" button.
- Skills are shared: missing the imparfait in Verbs also brings up sentences that use it.
- "Lean towards" in the exercise editor sets the mix:

| Choice | Due reviews | Weak skills | New |
|---|---|---|---|
| Balanced | half | about a third | the rest |
| Weak spots | a fifth | most | only to fill gaps |
| New material | a fifth | a tenth | most |
| Reviews | all | none | only to fill gaps |

### Other sections

| Section | Topics |
|---|---|
| Vocabulary | Themed word lists for each level, plus your own lists |
| Nouns | Gender (le or la; un or une when l' would hide it), plurals, meanings |
| Prepositions | Place, time, countries and cities, à and de contractions, verbs with à or de |
| Adverbs | Common adverbs, forming adverbs with -ment, placement |
| Cognates and faux amis | True cognates, false friends with a note on the trap |
| Grammar | Articles, de or du, à or au, adjectives, possessives, demonstratives, negation, questions, pronouns, y and en, relative pronouns, comparisons, si clauses, subjunctive or indicative, passé composé or imparfait, connectors |
| Sentences | Full sentence translation in either direction |
| Mixed | Any sections you choose, combined in one exercise |

### Checking full sentences
- Any correct wording counts. The app works out question forms (*Tu aimes… ?*, *Est-ce que tu aimes… ?*, *Aimes-tu… ?*), tu or vous, nous or on, ça or cela, masculine or feminine, and *je vais faire* or *je ferai*. Synonyms are written by hand, sentence by sentence.
- When only "tu" or only "vous" is accepted, the question says so.
- After the answer, wrong words are marked, and up to four other ways to say it are shown.
- No list can hold every correct translation, so sentences get an "I was right" button. That answer is accepted from then on, and Settings lists them all.

| Checking | Any correct wording | Small typo in a sentence | Missing accent | Casual French (*J'aime pas*) |
|---|---|---|---|---|
| Relaxed | yes | forgiven | forgiven | accepted |
| Normal (default) | yes | forgiven, pointed out | forgiven, pointed out | shown the written form |
| Strict | yes | wrong | wrong | shown the written form |

For single words, only Relaxed forgives a typo. Verb and grammar forms must always be exact.

## Steps

### Step 1: foundations
- [x] Levels, sections and one common format for every kind of question
- [x] Choose questions by level, review date and a fair mix of topics
- [x] Home screen with level switch and sections; a screen for each section
- [x] Existing exercises moved into Vocabulary

### Step 2: verbs
- [x] Conjugation rules, checked against about 100 forms written out by hand
- [x] Infinitives, participles, conjugations, and the tense and verb-type controls

### Step 3: content for the single-topic sections
- [x] First version of Vocabulary, Nouns, Prepositions, Adverbs, Cognates and faux amis
- [x] First version of Grammar (17 topics)
- [ ] More content, mainly at B1 and above, where some topics have only a few questions

### Step 4: composite sections
- [x] Sentences, with "I was right"
- [x] Mixed
- [x] About 2,000 sentences from Tatoeba (free licence, credited in Settings), each main version read through
- [x] C1 sentences written for the app

### Step 4b: exercises that adapt
- [x] Skill scores, weak spots exercise, "Your skills" screen, "Lean towards" control
- [ ] Suggest moving up a level when most of it is strong

- [x] Progress shows from the first answer: practised, to retry, on the way, learned (right three times over at least four days), and what is ready to review

### Step 5: make it yours
- [x] Exercise editor (create, change, delete)
- [ ] Your own word lists, with paste-in
- [ ] Multiple choice as an answer style
- [ ] Backup: export and import

### Step 5b: pronunciation
- [x] Speaker button in every question, using the iPhone's own French voice
- [x] "Read French aloud" setting, on by default: French questions, answers and sorted words. It respects silent mode

### Step 5c: speaking
Only whether the right words were said, not the accent. Typing stays the main way to answer.
- [x] Speaking test in Settings: 20 things to say, each understood twice, freely and with the answer as a hint. Four are tricks that should be noticed
- [x] Words that sound alike count as the same (`Spoken.swift`)
- [x] Tried on the iPhone (simulators can't recognise speech): 19 of 20 freely, 18 of 20 with the hint, which turned "la livre" into "le livre". So answers are understood without a hint
- [x] "Answer by speaking", off by default: a microphone button wherever the answer is in French (`SpokenAnswer.swift`). It fills in the answer box and never checks by itself, so being misheard never counts against you
- [x] Stops listening once it is quiet, not only when no new words appear: "hier soir" was cut off in the test
- [ ] Try the button on the iPhone
- [ ] Try the speaking test on the Pixel, then decide about the button in the Android app
- [ ] Only if the button gets used: "Listen and repeat", with the sentences already in the app

### Step 6: blocking
- [x] Two Shortcuts actions: "Are My Apps Unlocked?" and "Start French Exercise"
- [x] "Set up blocking" screen, which shows whether Shortcuts is connected
- [x] Optional "time is up" notification
- [x] After an exercise, a line says you can go back to Instagram or YouTube, only if opening one of them led to it. Shortcuts doesn't tell which one

### Step 6b: word widget
- [x] Lock Screen widget, plus small and medium Home Screen versions: shows the word and its meaning, new word every ten minutes. On the Home Screen a tap shows the next word
- [x] Shows 40 words at your level, a mix of shaky and unseen ones; words you have learned are left out. The list is refreshed when you open the app
- [x] Seeing or turning words never changes your progress
- [x] Checked on the iPhone (single Lock Screen widget)
- [x] Lock Screen: a blurred plate behind the words, a shaded dragon, and a wide version made of two widgets side by side (Apple allows one widget half a row at most, without colour)
- [ ] Check the wide version on the iPhone

### Step 6c: livelier drawings
- [x] A dragon that flies past the castle, leads the progress bar, wakes when you finish practice, and sleeps on "Your skills" until there is something to show
- [x] Twinkling stars, and a burst of stars for a right answer. All movement stops if Reduce Motion is on
- [x] The widget has its own dragon, awake for one word and napping for the next
- [x] `tools/test.sh` runs every check at once, in about 90 seconds

### Step 6d: characters
- [x] Every section has a host: wizard (Vocabulary), knight (Verbs), queen (Nouns), ghost (Prepositions), werewolf (Adverbs), Dracula (Cognates and faux amis), witch (Grammar), bard (Sentences), dragon (Mixed)
- [x] The host greets you in French, watches while you think, cheers or sympathises after each answer, and joins the result. Mixed exercises bring the host of each question
- [x] A knight guards the castle gate while your apps are locked, and bats sometimes fly past

### Step 6e: words you already know
- [x] 602 new general words: 100 at A2, 201 at B1, 201 at B2, 100 at C1. They are in Vocabulary practice too
- [x] **Sort words** on Home: swipe right if you know a word, left if you don't. It starts at your level, and every second word comes from the easier levels, basic verbs included. Once you know at least 6 of the last 8 words, it moves up a level; at 2 or fewer it comes back down, but never below your own level
- [x] **Choose a level** while sorting to see only its words. None is chosen at first, and tapping the chosen one again goes back to all levels. When a level has no words left to sort, it is no longer chosen and a message says so: that you know them all, or how many you are still learning. The choice is remembered and changes nothing else in the app
- [x] **Words you're learning**: those you said you don't know, and those met in an exercise but not known yet. All levels or one, with "Practise these" (up to 10 words, in both directions, no app time) and "I know it now". The message after the last word of a level leads there too
- [x] Words you said you don't know come sooner in normal exercises: they get up to half of the places that reviews and weak skills leave, those waiting longest first
- [x] Tapping the Lock Screen widget opens its word, with "I know this" and "Keep showing me". The Home Screen widget has a tick button
- [x] Known words leave the widget and your exercises, and count as "Learned" if you have practised them. Each may return as a check question after 14 days, then every 60, at most one per exercise. A miss puts the word back in normal practice
- [x] **Right first time means known.** A single word (vocabulary, nouns, and what a verb means) that you get right on the first try in any exercise joins the words you know. "Keep practising" undoes it. Gender, conjugations and sentences are practised as before. These words don't make the word sort harder
- [x] "Words you know" lists them all, and any can be undone
- [x] The list can go from newest to oldest or from A to Z, where articles, accents and "se" don't count. It can be grouped by gender or by topic. A plural has the gender of its singular and stands right after it if both are there
- [x] Every word has one to three of 21 topics, and the test can ask about just one. A second topic is only for a word one would be surprised not to find there. Grouped by topic, a word stands under each of its topics, but it is counted and asked once. Topics and genders are in `words.tsv`
- [x] **Test of known words**, in "Words you know": choose nouns, verbs, adjectives or other words, one or more levels, how many, and the direction. Each word is asked once, those not asked for longest first. A miss takes the word off the list, unless you tap "Keep as known" right away or at the end. It earns no app time
- [x] **Go through the known words**, next to the test: the same cards as in the word sort, but asking "Do you remember it?". The meaning and the example show after a tap. The chosen kinds, levels and topic count here too, and the words not asked for longest come first. A word you remember stays known, and its next check is 60 days away. One you forgot goes back to practice and to the widget. "Undo" takes back any answer
- [x] **Example sentences** with translations for each of the 1,193 single words: two after an answer in an exercise or test, one on the card while you sort a word, and one for each of the words you know. About 1,900 come from Tatoeba, matched by meaning, and about 480 are written for the app. All were read through. To change one, edit `examples.tsv` in both apps
- [x] The widget uses the same level as the word sort, so it can go above yours. Exercises stay at the level you chose
- [ ] Check all of this on the iPhone

### Step 6f: themes
- [x] Settings has a **Theme** screen: tap one to use it, with a preview of its scene, characters, moods, buttons and text
- [x] **Medieval** (as before) and **Cyberpunk** (neon city with a cast of its own: hacker, robot, pop star, drone, biker, android, engineer, DJ)
- [x] The widgets follow the theme. The Lock Screen allows no colour, so only the lettering changes there
- [x] A test checks that text is readable in every theme
- [x] Each theme has a mascot. Cyberpunk swaps the dragon for a chat-bot: a robot cat ("chat" is French for cat) on a hoverboard, which projects a hologram fish instead of breathing fire
- [x] Parchment, the castle by day, was removed in December 2026. Phones that used it go back to the standard theme, icon included
- [x] Transhumans is the standard theme: everyone who never chose one gets it. Its icon is the main one in Assets.xcassets
- [x] An app icon for each theme. It changes when you leave the Theme screen, because iOS shows a message each time

How to add a theme: a name in `Theme.swift`, its colours, lettering and shapes in `Looks.swift`, and its scene, cast and greetings in `ThemePacks.swift`. Anything left out of the cast is borrowed from the storybook. The build fails until a theme has all its required parts.

### Step 6h: Greek Myths, a theme from bought pictures
- [x] Light Aegean theme: the Parthenon under Mount Olympus as the gate, guarded by Ares. Socrates, Hercules, Aphrodite, Poseidon, Hermes, Perseus with Medusa, Hephaestus and Apollo host the sections; Pegasus is the mascot, and Athena's owl sleeps in its place. Zeus is on the app icon
- [x] Pictures have one face, so moods show in how they stand: they hop and lean when happy, and droop and pale when sad
- [x] Only the pictures in use are in the project, shrunk. The bought folder stays out of git
- [ ] Check the seller's licence before the project or app is ever shared with others
- [ ] Check it on the iPhone, widgets included

To add pictures from another pack: `swift tools/add_pictures.swift FOLDER CATALOG "file name=name in app=size"`. Those for the widget go in `Mascots.xcassets`, the rest in `Myths.xcassets`.

### Step 6i: friend or false friend
- [x] In Cognates and faux amis, a good host brings cognates and an evil one brings false friends: a fairy and Dracula (Medieval), Perseus and Medusa (Greek Myths). In Cyberpunk, the android's human or machine side lights up
- [x] Exercises with both kinds, Mixed ones included, show the host only after the answer, so it gives nothing away
- [x] New starter exercise: Cognates only. It is added once to apps already in use
- [ ] Check it on the iPhone

### Step 6j: verb groups
- [x] The exercise editor has **Verb groups** near the top: group 1 (-er), group 2 (-ir), group 3 (irregular, and regular -re) and reflexive. Reflexive verbs follow the chosen groups, unless nothing else is chosen
- [x] Verb questions show the group on a small tag, with the verb's ending in the same colour. When the French infinitive is the answer, the tag waits until it is in
- [ ] Check it on the iPhone

### Step 6k: Eclipse, an alien theme
- [x] Dark and sleek: a black gate with a line of green light, under a black sun. Drawn in code, so nothing was bought
- [x] Eight species, each from a planet with its own colour: the Archivist (Vocabulary), the Sentinel of cracked lava rock (Verbs, and guard of the gate), the Sovereign (Nouns), the Drifter (Prepositions), the Runner (Adverbs), the Mimic (Cognates), the Architect (Grammar) and the Voice (Sentences). A silent ray is the mascot
- [x] They don't smile or hop. A right answer makes their light flare: new stars in the Archivist's skull, the Architect's crystals snap together. A wrong one drains it
- [x] The Mimic's ice half lights up for cognates, its red half for false friends
- [x] The shading is one tool, `Lit` in `Ray.swift`: a dark body with light along the inside of its edge
- [ ] Check it on the iPhone, widgets included

### Step 6l: Transhumans, a theme in ink
- [x] Light theme in black ink on paper: a passage with a roller shutter, under a red sun. The scene is drawn in code with a wavering brush (`InkBrush.swift`, `Passage.swift`)
- [x] The characters are free drawings by Pablo Stanley (CC0). Each got one flat colour, so that they stand apart: the reader (Vocabulary), the courier (Verbs), the shopper (Nouns), the gardener (Prepositions), the sprinter (Adverbs), the tinkerers (Grammar), the caller (Sentences) and the lookout, who guards the gate
- [x] A girl with a puppy brings cognates, someone in a cat mask brings false friends
- [x] The mascot is a leaping robot. While it is away, someone reads in an armchair
- [ ] Check it on the iPhone, widgets included

`tools/ink_pictures.swift` makes the pictures and icons for both apps from the original drawings, which are not in the project.

### Step 6m: Cat King, a theme with Josef Sparrow's characters
- [x] Dark wine red: a castle gate nailed shut, under an amber moon. The nails come out as it opens. Drawn in code (`Nails.swift`)
- [x] The cast: Astronomer (Vocabulary), Rook Knight (Verbs), walking stone (Nouns), Abstract Devil (Prepositions), Rocket Vampire (Adverbs), Cat Shaman (Grammar), Dreaming Businessman (Sentences). The Lord of Nails guards the gate
- [x] The Cat King brings cognates, the Violent Hare brings false friends
- [x] The mascot is the plain cat, which stands by the gate. While it is away, the cat mummy stands in
- [x] App icon: the nailed gate, with the Lord of Nails faintly glowing in the dark behind it
- [x] Josef Sparrow gave permission to use his characters, so the theme is there for everyone
- [ ] Check it on the iPhone, widgets included

### Step 6g: better sentence answers
- [x] Rules for the other correct forms of a sentence, checked by reading through what they produce
- [x] About 1,650 sentences given more accepted answers by hand, and mistakes in the originals removed
- [x] Wrong words marked, "Almost perfect" for a slip, "Other ways to say it"
- [x] "I was right" is remembered, with a list in Settings
- [x] Relaxed, Normal and Strict in the exercise editor
- [x] Every tense shown after a conjugation
- [x] Slang words marked as slang, in the answers and in the other ways to say it (list in `Slang.swift`)
- [x] English answers: phrases of time and place may stand first or last, "during" and "in" are both right for *pendant* where both are natural, and 420 more answers from Tatoeba, read through one by one
- [x] Common English pairs are both right when the French allows it: "I finished" and "I've finished", "I eat" and "I'm eating", "must" and "have to", "his" and "her". The rules are in `EnglishPairs.swift`, the verb forms in `english_verbs.tsv`
- [x] In a correction, right words in another place get a softer colour. Only wrong words are crossed out
- [ ] Check all of this on the iPhone

To correct a sentence or add answers, edit `more_answers.tsv`; the first lines explain the format.

### Step 6h: what follows a verb
- [x] "À, de or nothing?" in Verbs: 158 questions, and 119 verbs explained, answered with a tap. The older ones in Prepositions use the same buttons
- [x] A panel after the answer shows what the verb takes and what it then means. It always comes for a verb whose meaning changes or that takes two linking words, in sentences too if the linking word is there
- [x] Settings, off by default: "Show à and de after verbs" puts them in brackets after a verb, in exercises, on the sort cards and in the word lists. It never shows before a question that asks for them
- [ ] Check it on the iPhone

To add a verb or a question, edit `verb_links.tsv`; the first lines explain the format. *Le*, *les* and vowels after the gap are avoided, because the answer would be "au", "du" or "d'".

### Step 6i: de or du, à or au?
- [x] Two topics in Grammar, "De, du or des?" and "À, au or aux?": 130 questions, answered with a tap. Before a vowel the buttons are d', de l' and des, so that they give nothing away
- [x] Each question belongs to one of 18 rules. The rule is shown after the answer, with an example and one to compare it with
- [x] A guide with all the rules, at the top of Grammar
- [x] 122 of the questions are real sentences from Tatoeba, written by native speakers; the number of each is at the end of its line. The other 8 are written for the app, because no short one was found
- [x] The rules were checked against [Tex's French Grammar](https://www.laits.utexas.edu/tex/gr/det4.html), the [Académie française](https://www.dictionnaire-academie.fr/article/QDL064), the [OQLF](https://vitrinelinguistique.oqlf.gouv.qc.ca/23514/la-grammaire/les-determinants/determinants-indefinis/de-dans-une-phrase-negative) and [French Today](https://www.frenchtoday.com/?p=646). The explanations are in our own words
- [ ] Check it on the iPhone

To add a rule or a question, edit `article_rules.tsv`; the first lines explain the format.

### Step 7: your iPhone
- [x] Installed on the iPhone (free account: press ▶ in Xcode again every 7 days)
- [ ] Set up the automation and test the full loop on the phone

### Step 8: sharing with friends through TestFlight
- [x] Paid Apple developer account
- [x] Privacy manifest: no data collected, no tracking. It names the one thing Apple wants explained, the app's own saved settings
- [x] Encryption question answered and category set (Education) in the project
- [x] Texts for testers and for Apple's reviewers, in `docs/testflight.md`
- [ ] Create the app in App Store Connect, upload it, and invite friends
- [ ] Hear back about the rights to the Greek Myths pictures. All six themes are in the shared version

## How much content there is

Questions available at each level (each level includes the ones below it).

| Section | A1 | A2 | B1 | B2 | C1 |
|---|---|---|---|---|---|
| Vocabulary | 142 | 318 | 555 | 780 | 892 |
| Verbs | 898 | 3,944 | 7,759 | 11,798 | 13,351 |
| Nouns | 78 | 141 | 186 | 222 | 240 |
| Prepositions | 25 | 47 | 64 | 72 | 75 |
| Adverbs | 12 | 33 | 52 | 61 | 66 |
| Cognates and faux amis | 16 | 37 | 54 | 66 | 72 |
| Grammar | 65 | 186 | 272 | 299 | 305 |
| Sentences | 543 | 1,136 | 1,676 | 2,116 | 2,145 |

### Later
- [ ] C2, which is not in the level switch yet because it has no content
- [ ] Listening questions (hear it, type it), using the iPhone's built-in French voice
- [ ] Real blocking with the paid Apple developer account, only if you ask

## Decisions to confirm
- The built-in words can't be edited in the app, so that I can add and correct content without touching your progress. Your own lists can be.
- Most sentences come from Tatoeba, and so do most questions in "De or du, à or au?". To change them, add numbers to `tools/sentences_rejected.txt` and rerun `tools/build_sentences.py`. All other French content is written by me, not taken from a textbook. The levels follow common CEFR practice but are my judgement. If something looks wrong, tell me.
