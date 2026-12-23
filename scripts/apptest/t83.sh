#!/usr/bin/env bash
# T83 (Toby (moln) 2026-12-23, D362/N6): the flashcards' flow on an iPhone and an iPad 13".
# AppTests/E2E/Screens/FlashcardsFlowTests.swift. Output: apptest-out/t83/shots/*.png, t83-<device>.txt, summary.md.
# Demo scene only, 0 ElevenLabs. Simulator only, never a device test.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
OUT="$ROOT/apptest-out/t83"
DD="$ROOT/DerivedData-e2e"
mkdir -p "$OUT/logs" "$OUT/shots"
echo "::group::Generate and build"
cp AppTests/E2E/project-e2e.yml ./project-e2e.yml
xcodegen generate --spec project-e2e.yml || exit 1
xcodebuild build-for-testing -project LumenE2E.xcodeproj -scheme LumenScreenTour -configuration Debug \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath "$DD" CODE_SIGNING_ALLOWED=NO \
  > "$OUT/logs/build.log" 2>&1 || { grep -E "error:" "$OUT/logs/build.log" | head -n 30; echo "::error::build failed"; exit 1; }
echo "::endgroup::"
JSON="$(xcrun simctl list devices available -j)"
RUNTIME="$(echo "$JSON" | jq -r '.devices | keys[] | select(test("iOS-26"))' | sort -V | tail -n 1)"
defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool false || true
STATUS=0
SUMMARY="$OUT/summary.md"
echo "## T83 vändkorten (simulator, inte enhet)" > "$SUMMARY"
for size in iphone ipad; do
  if [ "$size" = iphone ]; then PATTERN='^iPhone 17 Pro$'; else PATTERN='^iPad (Air|Pro).*13-inch'; fi
  UDID="$(echo "$JSON" | jq -r --arg rt "$RUNTIME" --arg p "$PATTERN" '[.devices[$rt][] | select(.name | test($p))][0].udid // empty')"
  DEVICE="$(echo "$JSON" | jq -r --arg u "$UDID" '.devices[][] | select(.udid == $u) | .name')"
  if [ -z "$UDID" ]; then echo "::warning::no $size Simulator"; echo "no $size Simulator" >> "$SUMMARY"; STATUS=1; continue; fi
  echo "Device: $DEVICE ($UDID), $RUNTIME"
  xcrun simctl shutdown "$UDID" >/dev/null 2>&1 || true
  xcrun simctl erase "$UDID"
  xcrun simctl boot "$UDID"
  xcrun simctl bootstatus "$UDID" -b >/dev/null
  xcrun simctl ui "$UDID" appearance light
  xcrun simctl status_bar "$UDID" override --time "9:41" --batteryState charged --batteryLevel 100 --wifiBars 3 || true
  run_test() {
    rm -rf "$OUT/logs/t83-$size.xcresult"
    TEST_RUNNER_LUMEN_T83_OUT="$OUT" TEST_RUNNER_LUMEN_T83_DEVICE="$size" \
    xcodebuild test-without-building -project LumenE2E.xcodeproj -scheme LumenScreenTour \
      -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath "$DD" -resultBundlePath "$OUT/logs/t83-$size.xcresult" \
      -only-testing:"LumenScreenTour/FlashcardsFlowTests" CODE_SIGNING_ALLOWED=NO > "$OUT/logs/t83-$size-test.log" 2>&1
  }
  run_test
  RC=$?
  if [ $RC -ne 0 ] && grep -qE "Timed out while (launching application|acquiring background assertion|requesting launch progress)" "$OUT/logs/t83-$size-test.log"; then
    echo "note: the app did not launch the first time; the test runs once more"
    run_test
    RC=$?
  fi
  [ $RC -ne 0 ] && STATUS=1
  grep -E "error:|passed|failed" "$OUT/logs/t83-$size-test.log" | tail -n 6
  mkdir -p "$OUT/shots/$size"
  xcrun xcresulttool export attachments --path "$OUT/logs/t83-$size.xcresult" --output-path "$OUT/shots/$size" || echo "::warning::attachment export failed"
  python3 -I "$ROOT/scripts/apptest/screens_index.py" rename "$OUT/shots/$size" || true
  for f in "$OUT/shots/$size"/*.png; do [ -e "$f" ] && mv "$f" "$OUT/shots/$size-$(basename "$f")"; done
  {
    echo
    echo "### $DEVICE: $([ "$RC" = 0 ] && echo grön || echo röd)"
    echo '```'
    cat "$OUT/t83-$size.txt" 2>/dev/null || echo "no log"
    echo '```'
  } >> "$SUMMARY"
  xcrun simctl shutdown "$UDID" >/dev/null 2>&1 || true
done
cat "$SUMMARY"
exit $STATUS
