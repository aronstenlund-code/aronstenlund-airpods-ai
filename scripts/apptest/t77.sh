#!/usr/bin/env bash
# T77 (Toby (moln) 2026-12-12, D319, Angela Fable's D313 part 2 / D324): the keyboard on Start (a screen recording,
# measured frame by frame: no dark lower half while the keys come up) and the help chat (the last answer above the
# keyboard after five questions). AppTests/E2E/Screens/D313KeyboardTests.swift, the mock flow of the screenshot scenes
# (no server, no model, 0 ElevenLabs). Output: apptest-out/t77/. Simulator only, light mode, never a device test.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
OUT="$ROOT/apptest-out/t77"
DD="$ROOT/DerivedData-e2e"
mkdir -p "$OUT/logs" "$OUT/shots"
echo "::group::Generate and build"
cp AppTests/E2E/project-e2e.yml ./project-e2e.yml
xcodegen generate --spec project-e2e.yml || exit 1
xcodebuild build-for-testing -project LumenE2E.xcodeproj -scheme LumenScreenTour -configuration Debug \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath "$DD" CODE_SIGNING_ALLOWED=NO \
  > "$OUT/logs/build.log" 2>&1 || { grep -E "error:" "$OUT/logs/build.log" | head -n 30; echo "::error::build failed"; exit 1; }
echo "::endgroup::"
brew install ffmpeg >/dev/null 2>&1 || echo "::warning::ffmpeg not installed"
JSON="$(xcrun simctl list devices available -j)"
RUNTIME="$(echo "$JSON" | jq -r '.devices | keys[] | select(test("iOS-26"))' | sort -V | tail -n 1)"
UDID="$(echo "$JSON" | jq -r --arg rt "$RUNTIME" '.devices[$rt][] | select(.name == "iPhone 17 Pro") | .udid' | head -n 1)"
test -n "$UDID" || { echo "::error::no Simulator"; exit 1; }
defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool false || true
xcrun simctl shutdown "$UDID" >/dev/null 2>&1 || true
xcrun simctl erase "$UDID"
xcrun simctl boot "$UDID"
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcrun simctl ui "$UDID" appearance light
xcrun simctl status_bar "$UDID" override --time "9:41" --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3 || true

run_one() { # test name, log name
  rm -rf "$OUT/logs/$2.xcresult"
  TEST_RUNNER_LUMEN_T77_OUT="$OUT" \
  xcodebuild test-without-building -project LumenE2E.xcodeproj -scheme LumenScreenTour \
    -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath "$DD" -resultBundlePath "$OUT/logs/$2.xcresult" \
    -only-testing:"LumenScreenTour/D313KeyboardTests/$1" CODE_SIGNING_ALLOWED=NO > "$OUT/logs/$2.log" 2>&1
  local s=$?
  if [ $s -ne 0 ] && grep -qE "Timed out while (launching application|acquiring background assertion|requesting launch progress)" "$OUT/logs/$2.log"; then
    echo "note: the app did not launch the first time ($1); once more"
    mv "$OUT/logs/$2.log" "$OUT/logs/$2-first.log"
    rm -rf "$OUT/logs/$2.xcresult"
    TEST_RUNNER_LUMEN_T77_OUT="$OUT" \
    xcodebuild test-without-building -project LumenE2E.xcodeproj -scheme LumenScreenTour \
      -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath "$DD" -resultBundlePath "$OUT/logs/$2.xcresult" \
      -only-testing:"LumenScreenTour/D313KeyboardTests/$1" CODE_SIGNING_ALLOWED=NO > "$OUT/logs/$2.log" 2>&1
    s=$?
  fi
  grep -E "error:|passed|failed" "$OUT/logs/$2.log" | tail -n 6
  xcrun xcresulttool export attachments --path "$OUT/logs/$2.xcresult" --output-path "$OUT/shots" >/dev/null 2>&1 || true
  python3 -I "$ROOT/scripts/apptest/screens_index.py" rename "$OUT/shots" >/dev/null 2>&1 || true
  return $s
}

echo "::group::(1) The keyboard on Start, recorded"
rm -f "$OUT/kb-taps.txt" "$OUT/kb.mov"
xcrun simctl io "$UDID" recordVideo --codec h264 --force "$OUT/kb.mov" > "$OUT/logs/record.log" 2>&1 &
REC=$!
# The video's first frame: when recordVideo says it started (polled every 0.1 s), else 2 s after the command.
VSTART=""
for _ in $(seq 1 50); do
  if grep -q "Recording started" "$OUT/logs/record.log" 2>/dev/null; then VSTART="$(python3 -c 'import time; print(f"{time.time():.3f}")')"; break; fi
  sleep 0.1
done
[ -n "$VSTART" ] || { sleep 2; VSTART="$(python3 -c 'import time; print(f"{time.time():.3f}")')"; echo "note: no 'Recording started' line; the start is a guess"; }
run_one testKeyboardOnStart t77-start
S1=$?
kill -INT "$REC" 2>/dev/null; wait "$REC" 2>/dev/null
# recordVideo writes its first frame when it starts; its own log has the start, which is more exact than ours.
cat "$OUT/logs/record.log" | tail -n 3
S1V=0
if [ -s "$OUT/kb.mov" ] && [ -s "$OUT/kb-taps.txt" ] && command -v ffmpeg >/dev/null; then
  # The recording's own frames and times (variable rate, about 2–6 per second in Actions; run 49019238822).
  W=270; H=585
  ffmpeg -loglevel error -y -i "$OUT/kb.mov" -vf "scale=$W:$H" -fps_mode passthrough -pix_fmt gray -f rawvideo "$OUT/logs/kb-gray.raw"
  ffprobe -v error -select_streams v -show_entries frame=pts_time -of csv=p=0 "$OUT/kb.mov" > "$OUT/logs/kb-pts.txt"
  python3 -I "$ROOT/scripts/apptest/t77_frames.py" "$OUT/logs/kb-gray.raw" $W $H "$OUT/logs/kb-pts.txt" "$OUT/t77-frames.txt"
  S1V=$?
  ffmpeg -loglevel error -y -i "$OUT/kb.mov" -vf "scale=392:-2" -c:v libx264 -crf 30 -pix_fmt yuv420p -an "$OUT/kb.mp4" || true
  # One picture per tap: 12 frames from 0.3 s before the tap, every 0.1 s (to see what the dark share was).
  mkdir -p "$OUT/shots"
  N=0
  while read -r T; do
    [ -n "$T" ] || continue
    N=$((N+1))
    AT="$(python3 -c "print(max(0.0, $T - $VSTART - 0.3))")"
    ffmpeg -loglevel error -y -ss "$AT" -t 1.3 -i "$OUT/kb.mov" -vf "fps=10,scale=180:-2,tile=6x2" -frames:v 1 "$OUT/shots/kb-tap$N.png" || true
  done < <(grep -oE '[0-9]{9,}\.[0-9]+' "$OUT/kb-taps.txt")
  rm -f "$OUT/logs/kb-gray.raw" "$OUT/kb.mov"
else
  echo "FEL no recording or no taps to measure" | tee "$OUT/t77-frames.txt"
  S1V=1
fi
echo "::endgroup::"

echo "::group::(2) The help chat, the last answer above the keyboard"
run_one testHelpLastAnswerAboveKeyboard t77-help
S2=$?
echo "::endgroup::"

STATUS=0
[ $S1 -ne 0 ] || [ $S1V -ne 0 ] || [ $S2 -ne 0 ] && STATUS=1
{
  echo "## T77 tangentbordet på Start och i hjälpchatten (simulator, inte enhet, ljust läge): $([ "$STATUS" = 0 ] && echo grön || echo röd)"
  echo
  echo '```'
  cat "$OUT/t77-frames.txt" 2>/dev/null
  echo
  cat "$OUT/t77-start-log.txt" 2>/dev/null
  echo
  cat "$OUT/t77-help-log.txt" 2>/dev/null
  echo '```'
} > "$OUT/summary.md"
cat "$OUT/summary.md"
# The nightly's status line reads FEL lines from *log*.txt.
grep -h "^FEL" "$OUT/t77-frames.txt" "$OUT/t77-help-log.txt" "$OUT/t77-start-log.txt" 2>/dev/null > "$OUT/t77-fel-log.txt" || true
exit $STATUS
