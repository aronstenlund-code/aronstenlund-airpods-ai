#!/usr/bin/env bash
# T81 (Toby (moln), queue row 375, D358): Sov without the listening consent shows the consent sheet and starts
# no night; Avbryt leaves it so; Sov again › Jag förstår starts the night ("Sov gott"). Start › Fler lägen › Byt › Sov.
# Silent WAV files instead of the microphone (LUMEN_AUDIO_FILES), the test header on
# (D180: 0 ElevenLabs; nothing is said, so no question and no model call). Simulator only.
#
#   scripts/apptest/t81.sh
#
# Output: apptest-out/t81/t81-log.txt, screens/, logs/, summary.md.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
OUT="$ROOT/apptest-out/t81"
DD="$ROOT/DerivedData-e2e"
mkdir -p "$OUT/logs" "$OUT/screens" "$OUT/audio"
LOGPID=""
trap '[ -n "$LOGPID" ] && kill "$LOGPID" 2>/dev/null' EXIT

# Ten seconds of silence, 16 kHz mono Int16 (what FileCaptureService reads); looped by the app.
SILENCE="$OUT/audio/silence.wav"
python3 -I - "$SILENCE" <<'PY'
import sys, wave
with wave.open(sys.argv[1], "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(16000)
    w.writeframes(b"\x00\x00" * 16000 * 10)
PY

echo "::group::Generate and build"
cp AppTests/E2E/project-e2e.yml ./project-e2e.yml
xcodegen generate --spec project-e2e.yml || exit 1
xcodebuild build-for-testing -project LumenE2E.xcodeproj -scheme LumenScreenTour -configuration Debug \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath "$DD" CODE_SIGNING_ALLOWED=NO \
  > "$OUT/logs/build-for-testing.log" 2>&1
BUILD=$?
tail -n 20 "$OUT/logs/build-for-testing.log"
echo "::endgroup::"
if [ $BUILD -ne 0 ]; then
  grep -E "error:" "$OUT/logs/build-for-testing.log" | head -n 40
  echo "::error::build-for-testing failed"
  exit 1
fi

JSON="$(xcrun simctl list devices available -j)"
RUNTIME="$(echo "$JSON" | jq -r '.devices | keys[] | select(test("iOS-26"))' | sort -V | tail -n 1)"
UDID="$(echo "$JSON" | jq -r --arg rt "$RUNTIME" '.devices[$rt][] | select(.name == "iPhone 17 Pro") | .udid' | head -n 1)"
test -n "$UDID" || { echo "::error::no Simulator"; exit 1; }
defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool false || true

run_test() {
  TEST_RUNNER_LUMEN_T81_OUT="$OUT" \
  TEST_RUNNER_LUMEN_T81_AUDIO="$SILENCE" \
  xcodebuild test-without-building -project LumenE2E.xcodeproj -scheme LumenScreenTour \
    -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath "$DD" -resultBundlePath "$RESULT" \
    -only-testing:"LumenScreenTour/SayEasyFlowTests/testSleepNeedsConsent" CODE_SIGNING_ALLOWED=NO \
    > "$OUT/logs/t81-test.log" 2>&1
}

echo "::group::T81 Sov kräver lyssnarsamtycket (D358)"
xcrun simctl shutdown "$UDID" >/dev/null 2>&1 || true
xcrun simctl erase "$UDID"
xcrun simctl boot "$UDID"
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcrun simctl ui "$UDID" appearance light
# The app's subsystem before and after A187 (D312).
xcrun simctl spawn "$UDID" log stream --style compact --level info \
  --predicate 'subsystem == "se.earmind.app" OR subsystem == "com.rsolutions.lumen"' > "$OUT/logs/app.log" 2>&1 &
LOGPID=$!
RESULT="$OUT/logs/t81.xcresult"
rm -rf "$RESULT"
date "+simulator clock at the start: %H:%M:%S %Z"
run_test
STATUS=$?
# Like T71: the first launch in a just-erased Simulator can time out before the test does anything.
if [ $STATUS -ne 0 ] && grep -qE "Timed out while launching application|Timed out while acquiring background assertion|Timed out while requesting launch progress" "$OUT/logs/t81-test.log"; then
  echo "note: the app did not launch the first time; the test runs once more"
  mv "$OUT/logs/t81-test.log" "$OUT/logs/t81-test-first.log"
  rm -rf "$RESULT"
  run_test
  STATUS=$?
fi
sleep 2
grep -E "error:|failed|passed|skipped" "$OUT/logs/t81-test.log" | tail -n 15
kill "$LOGPID" 2>/dev/null; LOGPID=""
xcrun xcresulttool export attachments --path "$RESULT" --output-path "$OUT/screens" || echo "::warning::attachment export failed"
echo "::endgroup::"
python3 -I "$ROOT/scripts/apptest/screens_index.py" rename "$OUT/screens" || true

REFUSED="$(grep -c "Sleep refused: no consent" "$OUT/logs/app.log" 2>/dev/null || echo 0)"
STARTED="$(grep -c "Sleep mode started" "$OUT/logs/app.log" 2>/dev/null || echo 0)"
echo "app log: 'Sleep refused: no consent' $REFUSED time(s), 'Sleep mode started' $STARTED time(s) (D358: 2 and 1 expected)"
{
  echo "## T81 Sov kräver lyssnarsamtycket (D358) (simulator, inte enhet): $([ "$STATUS" = 0 ] && echo grön || echo röd)"
  echo
  echo '```'
  cut -c1-600 "$OUT/t81-log.txt" 2>/dev/null || echo "no log"
  echo '```'
  echo
  echo "Appens logg: 'Sleep refused: no consent' $REFUSED gång(er), 'Sleep mode started' $STARTED gång(er) (D358: 2 och 1 väntas)."
  echo
  echo "Appens rader om lyssnandet och anropen (ElevenLabs ska vara 0, D180):"
  echo '```'
  grep -hE "[Ss]ession|[Ll]isten|[Cc]apture|stt|tts|answer|[Ss]leep|[Cc]onsent" "$OUT"/logs/app.log 2>/dev/null | cut -c1-220 | tail -n 60
  echo '```'
} > "$OUT/summary.md"
cat "$OUT/summary.md"
exit $STATUS
