#!/usr/bin/env bash
# T73 (Toby, Angela Schrute 2026-12-09 23:55, for Kelly's text review): Inställningar from top to bottom on the small
# iPhone at the largest text size (AX5), in Swedish and in English. Runs SettingsScrollTests (the app's screenshot
# scenes `settings` and `settingsAdvanced`, scrolled page by page) once per language on a fresh simulator.
#
#   scripts/apptest/settings_scroll.sh [sv] [en]     (default: both)
#
# Output: apptest-out/settings-scroll/se-ax5-<lang>/*.png, index.html, summary.md
# Simulator only: nothing here is a verification on a device. No network calls, no ElevenLabs (D180).
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
OUT="$ROOT/apptest-out/settings-scroll"
DD="$ROOT/DerivedData-e2e"
mkdir -p "$OUT/logs"
LANGS=("$@")
[ "${#LANGS[@]}" -eq 0 ] && LANGS=(sv en)

echo "::group::Generate LumenE2E project"
cp AppTests/E2E/project-e2e.yml ./project-e2e.yml
xcodegen generate --spec project-e2e.yml || exit 1
echo "::endgroup::"

echo "::group::Build for testing"
xcodebuild build-for-testing \
  -project LumenE2E.xcodeproj \
  -scheme LumenScreenTour \
  -configuration Debug \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath "$DD" \
  CODE_SIGNING_ALLOWED=NO \
  > "$OUT/logs/build-for-testing.log" 2>&1
BUILD=$?
tail -n 40 "$OUT/logs/build-for-testing.log"
echo "::endgroup::"
if [ $BUILD -ne 0 ]; then
  grep -E "error:" "$OUT/logs/build-for-testing.log" | head -n 40
  echo "::error::build-for-testing failed"
  exit 1
fi

RUNTIME="$(xcrun simctl list -j | jq -r '.runtimes[] | select(.isAvailable and (.identifier | test("iOS-26"))) | .identifier' | sort -V | tail -n 1)"
echo "Runtime: $RUNTIME"
UDID=""; DEVICE=""
for name in "iPhone SE (3rd generation)" "iPhone 13 mini" "iPhone 12 mini" "iPhone 16e"; do
  UDID="$(xcrun simctl list devices -j | jq -r --arg rt "$RUNTIME" --arg n "Lumen $name" '.devices[$rt][]? | select(.name == $n) | .udid' | head -n 1)"
  [ -z "$UDID" ] && UDID="$(xcrun simctl create "Lumen $name" "$name" "$RUNTIME" 2>/dev/null)" || true
  if [ -n "$UDID" ]; then DEVICE="$name"; break; fi
done
[ -z "$UDID" ] && { echo "::error::no small simulator"; exit 1; }
echo "Device: $DEVICE ($UDID)"

FAILED=0
{
  echo "## Inställningar rullade, största texten (T73, simulator)"
  echo
  echo "Simulator only, never a verification on a device. \`$DEVICE\`, text size AX5, runtime \`$RUNTIME\`."
  echo
  echo "| Language | Screenshots | Test |"
  echo "|---|---|---|"
} > "$OUT/summary.md"

for LANG_CODE in "${LANGS[@]}"; do
  NAME="se-ax5-$LANG_CODE"
  echo "::group::$NAME"
  xcrun simctl shutdown "$UDID" >/dev/null 2>&1 || true
  xcrun simctl erase "$UDID"
  xcrun simctl boot "$UDID"
  xcrun simctl bootstatus "$UDID" -b >/dev/null
  xcrun simctl ui "$UDID" appearance light
  xcrun simctl ui "$UDID" content_size accessibility-extra-extra-extra-large || echo "::warning::content_size not set"
  xcrun simctl status_bar "$UDID" override --time "9:41" --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3 || true

  RESULT="$OUT/logs/$NAME.xcresult"
  rm -rf "$RESULT"
  TEST_RUNNER_LUMEN_SETTINGS_LANG="$LANG_CODE" \
  TEST_RUNNER_LUMEN_SHOT_PREFIX="$NAME" \
  xcodebuild test-without-building \
    -project LumenE2E.xcodeproj \
    -scheme LumenScreenTour \
    -destination "platform=iOS Simulator,id=$UDID" \
    -derivedDataPath "$DD" \
    -resultBundlePath "$RESULT" \
    -only-testing:LumenScreenTour/SettingsScrollTests/testSettingsScrolled \
    CODE_SIGNING_ALLOWED=NO \
    > "$OUT/logs/$NAME-test.log" 2>&1
  STATUS=$?
  grep -E "^T73 |error:|failed|passed" "$OUT/logs/$NAME-test.log" | cut -c1-200 | tail -n 80

  mkdir -p "$OUT/$NAME"
  xcrun xcresulttool export attachments --path "$RESULT" --output-path "$OUT/$NAME" || echo "::warning::attachment export failed for $NAME"
  python3 -I "$ROOT/scripts/apptest/screens_index.py" rename "$OUT/$NAME"
  SHOTS="$(ls "$OUT/$NAME"/*.png 2>/dev/null | wc -l | tr -d ' ')"
  echo "| $LANG_CODE | $SHOTS | $([ $STATUS -eq 0 ] && echo 'grön' || echo 'röd') |" >> "$OUT/summary.md"
  [ $STATUS -ne 0 ] && FAILED=1
  echo "::endgroup::"
done
xcrun simctl shutdown "$UDID" >/dev/null 2>&1 || true

python3 -I "$ROOT/scripts/apptest/screens_index.py" index "$OUT"
cat "$OUT/summary.md"
exit $FAILED
