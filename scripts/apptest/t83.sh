#!/usr/bin/env bash
# T83 (Toby (moln)): 1.1 nästa 78, 84 and 75 (D377) in the Simulator, AppTests/E2E/Screens/P78ScanTests.swift.
# The scanned PDFs and the long text go into "På min iPhone"; the app's log is searched for "exam read", which must
# never be there. Simulator only.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
OUT="$ROOT/apptest-out/t83"
DD="$ROOT/DerivedData-e2e"
mkdir -p "$OUT/logs"
echo "::group::Generate and build"
cp AppTests/E2E/project-e2e.yml ./project-e2e.yml
xcodegen generate --spec project-e2e.yml || exit 1
xcodebuild build-for-testing -project LumenE2E.xcodeproj -scheme LumenScreenTour -configuration Debug \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath "$DD" CODE_SIGNING_ALLOWED=NO \
  > "$OUT/logs/build.log" 2>&1 || { grep -E "error:" "$OUT/logs/build.log" | head -n 30; echo "::error::build failed"; exit 1; }
echo "::endgroup::"
JSON="$(xcrun simctl list devices available -j)"
RUNTIME="$(echo "$JSON" | jq -r '.devices | keys[] | select(test("iOS-26"))' | sort -V | tail -n 1)"
UDID="$(echo "$JSON" | jq -r --arg rt "$RUNTIME" '.devices[$rt][] | select(.name == "iPhone 17 Pro") | .udid' | head -n 1)"
test -n "$UDID" || { echo "::error::no Simulator"; exit 1; }
xcrun simctl shutdown "$UDID" >/dev/null 2>&1 || true
xcrun simctl erase "$UDID"
xcrun simctl boot "$UDID"
xcrun simctl bootstatus "$UDID" -b >/dev/null
DEV="$HOME/Library/Developer/CoreSimulator/Devices/$UDID/data/Containers/Shared/AppGroup"
fps() { find "$DEV" -maxdepth 2 -type d -name "File Provider Storage" 2>/dev/null | head -n 1; }
STORE="$(fps)"
if [ -z "$STORE" ]; then
  xcrun simctl launch "$UDID" com.apple.DocumentsApp >/dev/null 2>&1 || true
  sleep 10
  xcrun simctl terminate "$UDID" com.apple.DocumentsApp >/dev/null 2>&1 || true
  STORE="$(fps)"
fi
test -n "$STORE" || { echo "::error::no File Provider Storage"; exit 1; }
cp AppTests/E2E/Notes/t83-* "$STORE/"
# The app's own Documents folder shows in the picker as "På min iPhone › EarMind" (UIFileSharingEnabled).
APP="$(find "$DD/Build/Products/Debug-iphonesimulator" -maxdepth 1 -name '*.app' ! -name '*Runner*' | head -n 1)"
echo "app: $APP"
xcrun simctl install "$UDID" "$APP" || echo "::warning::install failed"
DATA="$(xcrun simctl get_app_container "$UDID" se.earmind.app data)"
mkdir -p "$DATA/Documents" && cp AppTests/E2E/Notes/t83-* "$DATA/Documents/"
ls "$STORE" "$DATA/Documents"
xcrun simctl spawn "$UDID" log stream --style compact --level info \
  --predicate 'subsystem == "se.earmind.app"' > "$OUT/logs/app.log" 2>&1 &
LOGPID=$!
trap 'kill "$LOGPID" "${WATCHER:-}" 2>/dev/null' EXIT
# The test asks for the files after the app has started (installing for the test can empty the containers).
rm -f "$OUT"/t83-plant.*
(
  while true; do
    if [ -f "$OUT/t83-plant.request" ]; then
      rm -f "$OUT/t83-plant.request"
      {
        DATA="$(perl -e 'alarm 20; exec @ARGV' xcrun simctl get_app_container "$UDID" se.earmind.app data)"
        [ -n "$DATA" ] && mkdir -p "$DATA/Documents" && cp AppTests/E2E/Notes/t83-* "$DATA/Documents/" && echo "planted $DATA/Documents"
        find "$HOME/Library/Developer/CoreSimulator/Devices/$UDID/data/Containers" -maxdepth 4 -type d -name "File Provider Storage" 2>/dev/null \
          | while read -r d; do cp AppTests/E2E/Notes/t83-* "$d/" && echo "planted $d"; done
      } >> "$OUT/logs/plant.log" 2>&1
      touch "$OUT/t83-plant.done"
    fi
    sleep 1
  done
) &
WATCHER=$!
TEST_RUNNER_LUMEN_T83_OUT="$OUT" \
xcodebuild test-without-building -project LumenE2E.xcodeproj -scheme LumenScreenTour \
  -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath "$DD" -resultBundlePath "$OUT/logs/t83.xcresult" \
  -only-testing:"LumenScreenTour/P78ScanTests/testFortyPagesInSay" -only-testing:"LumenScreenTour/P78ScanTests/testNyttProv" CODE_SIGNING_ALLOWED=NO > "$OUT/logs/test.log" 2>&1
STATUS=$?
sleep 2
grep -E "DIAG" "$OUT/logs/test.log"; echo "--- APPLOG"; cut -c1-300 "$OUT/logs/app.log"
grep -E "T83 |picker:|error:|passed|failed" "$OUT/logs/test.log" | tail -n 60
cat "$OUT/logs/plant.log" | tail -n 8
echo "--- app log: exam calls"
grep -E "exam [a-z_]+:" "$OUT/logs/app.log" | cut -c1-220 | tail -n 30
echo "app log lines: $(wc -l < "$OUT/logs/app.log")"
if grep -qE "exam read:" "$OUT/logs/app.log"; then echo "::error::/exam read was called"; STATUS=5; else echo "OK  no 'exam read' in the app log"; fi
exit $STATUS
