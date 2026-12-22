#!/usr/bin/env bash
# T82 (Toby (moln) 2026-12-22, D360 / Kelly 10f): the readable column on iPad 11" and 13", standing, lying and in a
# narrow window. AppTests/E2E/Screens/IPadWidthTests.swift. Output: apptest-out/t82/shots/*.png, t82-<device>.txt,
# summary.md. Demo scenes only, 0 ElevenLabs. Simulator only, never a device test.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
OUT="$ROOT/apptest-out/t82"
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
echo "## T82 iPad-bredden (simulator, inte enhet)" > "$SUMMARY"
for size in 11 13; do
  UDID="$(echo "$JSON" | jq -r --arg rt "$RUNTIME" --arg s "$size-inch" '[.devices[$rt][] | select(.name | test("^iPad (Air|Pro)") and test($s))][0].udid // empty')"
  DEVICE="$(echo "$JSON" | jq -r --arg u "$UDID" '.devices[][] | select(.udid == $u) | .name')"
  if [ -z "$UDID" ]; then echo "::warning::no iPad $size Simulator"; echo "no iPad $size-inch Simulator" >> "$SUMMARY"; STATUS=1; continue; fi
  echo "Device: $DEVICE ($UDID), $RUNTIME"
  xcrun simctl shutdown "$UDID" >/dev/null 2>&1 || true
  xcrun simctl erase "$UDID"
  xcrun simctl boot "$UDID"
  xcrun simctl bootstatus "$UDID" -b >/dev/null
  xcrun simctl ui "$UDID" appearance light
  xcrun simctl status_bar "$UDID" override --time "9:41" --batteryState charged --batteryLevel 100 --wifiBars 3 || true
  run_test() {
    rm -rf "$OUT/logs/t82-$size.xcresult"
    TEST_RUNNER_LUMEN_IPAD_OUT="$OUT" TEST_RUNNER_LUMEN_IPAD_DEVICE="ipad$size" TEST_RUNNER_LUMEN_IPAD_SCENES="${T82_SCENES:-}" \
    xcodebuild test-without-building -project LumenE2E.xcodeproj -scheme LumenScreenTour \
      -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath "$DD" -resultBundlePath "$OUT/logs/t82-$size.xcresult" \
      -only-testing:"LumenScreenTour/IPadWidthTests" CODE_SIGNING_ALLOWED=NO > "$OUT/logs/t82-$size-test.log" 2>&1
  }
  run_test
  RC=$?
  if [ $RC -ne 0 ] && grep -qE "Timed out while (launching application|acquiring background assertion|requesting launch progress)" "$OUT/logs/t82-$size-test.log"; then
    echo "note: the app did not launch the first time; the test runs once more"
    run_test
    RC=$?
  fi
  [ $RC -ne 0 ] && STATUS=1
  grep -E "error:|passed|failed" "$OUT/logs/t82-$size-test.log" | tail -n 6
  mkdir -p "$OUT/shots/ipad$size"
  xcrun xcresulttool export attachments --path "$OUT/logs/t82-$size.xcresult" --output-path "$OUT/shots/ipad$size" || echo "::warning::attachment export failed"
  python3 -I "$ROOT/scripts/apptest/screens_index.py" rename "$OUT/shots/ipad$size" || true
  for f in "$OUT/shots/ipad$size"/*.png; do [ -e "$f" ] && mv "$f" "$OUT/shots/ipad$size-$(basename "$f")"; done
  {
    echo
    echo "### $DEVICE: $([ "$RC" = 0 ] && echo grön || echo röd)"
    echo '```'
    cat "$OUT/t82-ipad$size.txt" 2>/dev/null || echo "no log"
    echo '```'
  } >> "$SUMMARY"
  xcrun simctl shutdown "$UDID" >/dev/null 2>&1 || true
done
cat "$SUMMARY"
exit $STATUS
