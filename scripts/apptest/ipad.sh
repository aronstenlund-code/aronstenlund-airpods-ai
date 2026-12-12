#!/usr/bin/env bash
# T76 (Toby (moln) 2026-12-12): Angela Fable's screens on an iPad (A16), standing and lying, light mode.
# AppTests/E2E/Screens/IPadLandscapeTests.swift. Output: apptest-out/ipad/shots/*.png, t76-log.txt, summary.md.
# Simulator only, never a device test.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
OUT="$ROOT/apptest-out/ipad"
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
UDID="$(echo "$JSON" | jq -r --arg rt "$RUNTIME" '.devices[$rt][] | select(.name | test("^iPad \\(A16\\)$|^iPad \\(")) | .udid' | head -n 1)"
DEVICE="$(echo "$JSON" | jq -r --arg u "$UDID" '.devices[][] | select(.udid == $u) | .name')"
test -n "$UDID" || { echo "::error::no iPad Simulator"; echo "$JSON" | jq -r '.devices[][] | .name' | sort -u | grep -i ipad; exit 1; }
echo "Device: $DEVICE ($UDID), $RUNTIME"
defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool false || true
xcrun simctl shutdown "$UDID" >/dev/null 2>&1 || true
xcrun simctl erase "$UDID"
xcrun simctl boot "$UDID"
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcrun simctl ui "$UDID" appearance light
xcrun simctl status_bar "$UDID" override --time "9:41" --batteryState charged --batteryLevel 100 --wifiBars 3 || true
run_test() {
  rm -rf "$OUT/logs/t76.xcresult"
  TEST_RUNNER_LUMEN_IPAD_OUT="$OUT" \
  xcodebuild test-without-building -project LumenE2E.xcodeproj -scheme LumenScreenTour \
    -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath "$DD" -resultBundlePath "$OUT/logs/t76.xcresult" \
    -only-testing:"LumenScreenTour/IPadLandscapeTests" CODE_SIGNING_ALLOWED=NO > "$OUT/logs/t76-test.log" 2>&1
}
run_test
STATUS=$?
if [ $STATUS -ne 0 ] && grep -qE "Timed out while (launching application|acquiring background assertion|requesting launch progress)" "$OUT/logs/t76-test.log"; then
  echo "note: the app did not launch the first time; the test runs once more"
  mv "$OUT/logs/t76-test.log" "$OUT/logs/t76-test-first.log"
  run_test
  STATUS=$?
fi
grep -E "error:|passed|failed" "$OUT/logs/t76-test.log" | tail -n 10
xcrun xcresulttool export attachments --path "$OUT/logs/t76.xcresult" --output-path "$OUT/shots" || echo "::warning::attachment export failed"
python3 -I "$ROOT/scripts/apptest/screens_index.py" rename "$OUT/shots" || true
{
  echo "## T76 iPad liggande ($DEVICE, simulator, inte enhet): $([ "$STATUS" = 0 ] && echo grön || echo röd)"
  echo
  echo '```'
  cat "$OUT/t76-log.txt" 2>/dev/null || echo "no log"
  echo '```'
} > "$OUT/summary.md"
cat "$OUT/summary.md"
exit $STATUS
