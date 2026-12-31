#!/bin/bash
# Runs every check at once: logic tests, app tests on three background simulators, and an iPhone build.
# Usage: tools/test.sh OUTPUT_FOLDER SIMULATOR SIMULATOR SIMULATOR   (simulators by id; see `xcrun simctl list devices`)
#    or: LANE=0 tools/test.sh OUTPUT_FOLDER SIMULATOR   for the app tests of one lane (0, 1 or 2) and nothing else, as GitHub does
cd "$(dirname "$0")/.." || exit 1
O=$1; shift; SIMS=("$@"); mkdir -p "$O"; R=$(mktemp -d "$O/run.XXXX"); START=$SECONDS
# Slowest tests first, spread so that the three simulators finish together.
LANES=("testLevelAndTenseControls testLeavingEarnsNothingAndFinishingUnlocksAcrossRestart testSpeakerButtonAndReadingAloud testSpeakingTest testAWordStandsUnderEachOfItsTopics testThemesAreReadable testEitherGenderIsRight"
       "testSwitchingThemes testWhatsNew testPracticeSessionDoesNotUnlock testSortingWords testSortingOneLevel testKnownWordsTest testWhatFollowsAVerb testNextLevel"
       "testMixedSession testSentByABlockedApp testAnsweringBySpeaking testWordsStillToLearn testLearningWithBlockingOff testFeedbackOnSentences testWeakSpotsAreFoundAndPractised testBlockingSwitchInSettings testGoingThroughKnownWords testWordOpensFromTheWidget testSetupScreenLeadsToShortcuts testDeOrDu testPracticeTime testSentenceCreditIsShown")
WANT=$(grep -c "func test" FrenchGateUITests/SessionFlowTests.swift)
[ "$(wc -w <<< "${LANES[*]}" | tr -d ' ')" = "$WANT" ] || { echo "Every app test must be in exactly one lane in tools/test.sh."; exit 1; }
[ -z "${LANE:-}" ] || { LANES=("${LANES[$LANE]}"); WANT=$(wc -w <<< "${LANES[0]}" | tr -d ' '); }
for s in "${SIMS[@]}"; do xcrun simctl bootstatus "$s" -b >/dev/null 2>&1 & done
[ -n "${LANE:-}" ] || (cd FrenchGateCore && swift test > "$R/logic.log" 2>&1; echo $? > "$R/logic.exit") &
xcodebuild -project FrenchGate.xcodeproj -scheme FrenchGate -destination "id=${SIMS[0]}" -derivedDataPath "$O/dd" build-for-testing > "$R/build.log" 2>&1 \
  || { grep -E "error" "$R/build.log" | sort -u | head; wait; echo "BUILD FAILED"; exit 1; }
echo "built after $((SECONDS - START)) s"
[ -n "${LANE:-}" ] || xcodebuild build -project FrenchGate.xcodeproj -scheme FrenchGate -destination 'generic/platform=iOS' -derivedDataPath "$O/ddphone" CODE_SIGNING_ALLOWED=NO > "$R/phone.log" 2>&1 &
RUN=$(ls -t "$O"/dd/Build/Products/*.xctestrun | head -1)
for i in "${!LANES[@]}"; do
  only=(); for t in ${LANES[$i]}; do only+=("-only-testing:FrenchGateUITests/SessionFlowTests/$t"); done
  xcodebuild test-without-building -xctestrun "$RUN" -destination "id=${SIMS[$i]}" "${only[@]}" -resultBundlePath "$R/$i.xcresult" > "$R/app$i.log" 2>&1 &
done
wait
grep -hoE "Test Case.*(passed|failed) \([0-9.]+ seconds\)" "$R"/app?.log | sed -E 's/Test Case .*SessionFlowTests (test[A-Za-z]+)\]?.*(passed|failed)/\1 \2/'
grep -hE "error: " "$R"/app?.log | sort -u | head
GOT=$(grep -hE "Test Case.* passed \(" "$R"/app?.log | wc -l | tr -d ' ')
[ -n "${LANE:-}" ] || { grep -E "Executed [0-9]+ tests" "$R/logic.log" | tail -1; grep -oE "BUILD (SUCCEEDED|FAILED)" "$R/phone.log" | sed 's/^/iPhone /'; }
echo "app tests passed: $GOT of $WANT; took $((SECONDS - START)) s; results in $R"
[ "$GOT" = "$WANT" ] || exit 1
[ -n "${LANE:-}" ] || { [ "$(cat "$R/logic.exit")" = 0 ] && grep -q "BUILD SUCCEEDED" "$R/phone.log"; }
