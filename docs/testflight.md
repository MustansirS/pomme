# Sharing French Gate through TestFlight

## Texts to paste into App Store Connect

**Beta app description** (testers see this)

> Practise French, and make your most distracting apps wait until you have. French Gate has exercises for vocabulary, verbs, grammar and whole sentences, from A1 to C1. If you like, it can also ask for a short exercise before Instagram or YouTube opens. Everything works offline. There is no account, no advertising and no tracking.

**What to test**

> Choose your level on the home screen and do a few exercises.
>
> - Was a right answer ever marked wrong, or a wrong one right? A screenshot helps most.
> - Is the French or the English ever unnatural?
> - If you try "Set up blocking", where did you get stuck? It is optional and takes about five minutes.
>
> To send feedback, take a screenshot in the app, tap it, and choose to share it as beta feedback.

**Review notes** (only Apple sees this)

> French Gate is an app for practising French. It needs no account, and everything is available from the start.
>
> To try it: choose a level on the home screen, open a section such as Vocabulary, and start an exercise.
>
> Blocking is optional and is set up by the user. The app does not block other apps itself. The user makes a personal automation in Apple's Shortcuts app, which runs when an app they chose is opened. It uses two actions from French Gate: "Are My Apps Unlocked?" and "Start French Exercise". The steps are in the app under "Set up blocking". Until this is done, the home screen may say "Locked", but no other app is affected.
>
> The microphone and speech recognition are used only if the user turns on "Answer by speaking" or opens the speaking test. Recognition happens on the device. The app collects no data and makes no network requests.

**Sign-in required:** no. **Feedback email** and **contact details:** your own.

## Making a new version

1. Check that `whats_new.md` and the version number are up to date: see "Versions" in the [README](../README.md).
2. In Xcode, choose **Any iOS Device** at the top, then **Product › Archive**.
3. In the window that opens, choose **Distribute App**, then the option for TestFlight and the App Store. Keep the suggested settings: Xcode raises the build number by itself.
4. When Apple emails that it has been processed, open **TestFlight** in App Store Connect and add the new build to your group.

A version stops working 90 days after its upload. Updating keeps everyone's progress.
