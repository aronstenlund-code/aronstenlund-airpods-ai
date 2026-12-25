#!/usr/bin/env bash
# T80 (Toby (moln), Deangelo 2026-12-18, D353/D355/D351 (3)): "Spela i EarMind" in the share sheet on the branch next,
# in one Simulator (AppTests/E2E/Screens/ShareFlowTests.swift). Shared from Safari (example.com, example.org) with
# EarMind closed and in the background; a written, unplayed text replaced by a share and the app killed; old shares in
# the app group's inbox (the runner writes them with dates in the past) removed when the app looks.
# Nothing is played: 0 ElevenLabs (D180), no model call (D323). Never a device test.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
OUT="$ROOT/apptest-out/t80"
DD="$ROOT/DerivedData-e2e"
mkdir -p "$OUT/logs"
cleanup() {
  [ -n "${WATCHER:-}" ] && kill "$WATCHER" 2>/dev/null
  [ -n "${LOGPID:-}" ] && kill "$LOGPID" 2>/dev/null
}
trap cleanup EXIT

echo "::group::Generate and build"
cp AppTests/E2E/project-e2e.yml ./project-e2e.yml
xcodegen generate --spec project-e2e.yml || exit 1
# Run 50401074443: unsigned, the Simulator gives the app no app group folder, so nothing can be shared.
# Sign to run locally ("-") so the entitlements (app group) are embedded; fall back to unsigned if that fails.
xcodebuild build-for-testing -project LumenE2E.xcodeproj -scheme LumenScreenTour -configuration Debug \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath "$DD" \
  CODE_SIGNING_ALLOWED=YES CODE_SIGNING_REQUIRED=NO CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- \
  DEVELOPMENT_TEAM= PROVISIONING_PROFILE_SPECIFIER= \
  > "$OUT/logs/build-for-testing.log" 2>&1
BUILD=$?
if [ $BUILD -ne 0 ]; then
  echo "ad-hoc signed build failed, building unsigned:"; grep -E "error:" "$OUT/logs/build-for-testing.log" | head -n 10
  xcodebuild build-for-testing -project LumenE2E.xcodeproj -scheme LumenScreenTour -configuration Debug \
    -destination 'generic/platform=iOS Simulator' -derivedDataPath "$DD" CODE_SIGNING_ALLOWED=NO \
    > "$OUT/logs/build-for-testing.log" 2>&1
  BUILD=$?
fi
tail -n 20 "$OUT/logs/build-for-testing.log"
echo "::endgroup::"
if [ $BUILD -ne 0 ]; then
  grep -E "error:" "$OUT/logs/build-for-testing.log" | head -n 40
  echo "::error::build-for-testing failed"
  exit 1
fi
APPEX="$(find "$DD/Build/Products" -name 'LumenShare.appex' -maxdepth 6 | head -n 1)"
echo "share extension: ${APPEX:-not built}"
[ -n "$APPEX" ] && { codesign -d --entitlements - "$APPEX" 2>&1 | head -n 20 || true; }
APPDIR="$(find "$DD/Build/Products" -name 'Lumen.app' -maxdepth 3 | head -n 1)"
[ -n "$APPDIR" ] && { echo "app: $APPDIR"; codesign -d --entitlements - "$APPDIR" 2>&1 | head -n 20 || true; }

echo "::group::Simulator"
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
xcrun simctl spawn "$UDID" log stream --style compact --level info \
  --predicate 'subsystem == "se.earmind.app" OR process == "LumenShare"' > "$OUT/logs/app.log" 2>&1 &
LOGPID=$!
echo "::endgroup::"

# The app group's inbox (Shared/ShareInbox.swift: group.se.earmind.app/ShareInbox), once the test has installed the app.
group_dir() {
  local g
  # Run 50423096449: the runner never answered "plant"; simctl can hang, so each call gets 20 s (perl's alarm).
  g="$(perl -e 'alarm 20; exec @ARGV' xcrun simctl get_app_container "$UDID" se.earmind.app group.se.earmind.app 2>/dev/null)"
  [ -n "$g" ] && [ -d "$g" ] && { echo "$g"; return; }
  g="$(perl -e 'alarm 20; exec @ARGV' xcrun simctl get_app_container "$UDID" se.earmind.app groups 2>/dev/null | awk '/group.se.earmind.app/ {print $2}' | head -n 1)"
  [ -n "$g" ] && [ -d "$g" ] && { echo "$g"; return; }
  # Last way: the folder of the app group on the device, found by its metadata.
  find "$HOME/Library/Developer/CoreSimulator/Devices/$UDID/data/Containers/Shared/AppGroup" -maxdepth 2 -name .com.apple.mobile_container_manager.metadata.plist 2>/dev/null \
    | while read -r m; do plutil -extract MCMMetadataIdentifier raw "$m" 2>/dev/null | grep -qx group.se.earmind.app && dirname "$m"; done | head -n 1
}
rm -f "$OUT"/t80-*.request "$OUT"/t80-*.done
(
  while true; do
    if [ -f "$OUT/t80-plant.request" ]; then
      rm -f "$OUT/t80-plant.request"
      G="$(group_dir)"
      if [ -z "$G" ] || [ ! -d "$G" ]; then
        echo "no group container ($(xcrun simctl get_app_container "$UDID" se.earmind.app groups 2>&1 | head -n 3 | tr '\n' ' '))" > "$OUT/t80-plant.done"
      else
        INBOX="$G/ShareInbox"; mkdir -p "$INBOX"
        OLD="$(uuidgen)"; HALF="$(uuidgen)"; NEW="$(uuidgen)"
        REF=$(( $(date +%s) - 978307200 - 2 * 86400 ))
        mkdir -p "$INBOX/$OLD" "$INBOX/$HALF" "$INBOX/$NEW"
        printf '{"id":"%s","date":%s,"text":"Gammal delning T80, två dygn gammal.","files":[],"pages":[]}' "$OLD" "$REF" > "$INBOX/$OLD/item.json"
        touch -t "$(date -v-2H +%Y%m%d%H%M)" "$INBOX/$HALF"
        printf 'old-finished %s\nold-half %s\nnew-half %s\n' "$OLD" "$HALF" "$NEW" > "$OUT/t80-names.txt"
        ls -la "$INBOX" > "$OUT/logs/inbox-before.txt"
        echo "$G" > "$OUT/t80-group.txt"
        echo "ok $INBOX" > "$OUT/t80-plant.done"
      fi
    fi
    if [ -f "$OUT/t80-check.request" ]; then
      rm -f "$OUT/t80-check.request"
      # Run 51816422661: looking the folder up again took over 60 s; use the one found at 'plant'.
      G="$(cat "$OUT/t80-group.txt" 2>/dev/null)"; [ -d "$G" ] || G="$(group_dir)"; LEFT=""
      for name in $(ls "$G/ShareInbox" 2>/dev/null); do
        LEFT="$LEFT $(awk -v id="$name" '$2 == id {print $1}' "$OUT/t80-names.txt" 2>/dev/null || true)"
      done
      ls -la "$G/ShareInbox" > "$OUT/logs/inbox-after.txt" 2>&1
      echo "left:${LEFT:- (nothing)}" > "$OUT/t80-check.done"
    fi
    # Where did the extension put the share? Every ShareInbox on the device (the app's group or another), with item.json.
    for req in "$OUT"/t80-where-*.request; do
      [ -f "$req" ] || continue
      tag="$(basename "$req" .request)"; rm -f "$req"
      DEV="$HOME/Library/Developer/CoreSimulator/Devices/$UDID/data"
      {
        echo "app group: $(group_dir)"
        find "$DEV/Containers" -type d -name ShareInbox 2>/dev/null | while read -r d; do
          echo "inbox $d: $(ls "$d" | wc -l | tr -d ' ') folders, $(find "$d" -name item.json | wc -l | tr -d ' ') item.json"
        done
      } > "$OUT/logs/$tag.txt" 2>&1
      echo "$(grep -c '^inbox' "$OUT/logs/$tag.txt") inboxes; $(grep '^inbox' "$OUT/logs/$tag.txt" | sed 's#.*/Containers/##' | tr '\n' ';')" > "$OUT/$tag.done"
    done
    sleep 1
  done
) &
WATCHER=$!

run_test() {
  rm -rf "$RESULT"
  TEST_RUNNER_LUMEN_T80_OUT="$OUT" \
  xcodebuild test-without-building -project LumenE2E.xcodeproj -scheme LumenScreenTour \
    -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath "$DD" -resultBundlePath "$RESULT" \
    -only-testing:"LumenScreenTour/ShareFlowTests" CODE_SIGNING_ALLOWED=NO \
    > "$OUT/logs/t80-test.log" 2>&1
}
echo "::group::T80"
RESULT="$OUT/logs/t80.xcresult"
run_test
STATUS=$?
if [ $STATUS -ne 0 ] && grep -qE "Timed out while launching application|Timed out while acquiring background assertion|Timed out while requesting launch progress" "$OUT/logs/t80-test.log"; then
  echo "note: the app did not launch the first time; the test runs once more"
  mv "$OUT/logs/t80-test.log" "$OUT/logs/t80-test-first.log"
  run_test
  STATUS=$?
fi
grep -E "error:|failed|passed|skipped" "$OUT/logs/t80-test.log" | tail -n 15
kill "$LOGPID" 2>/dev/null; LOGPID=""
mkdir -p "$OUT/screens"
xcrun xcresulttool export attachments --path "$RESULT" --output-path "$OUT/screens" || echo "::warning::attachment export failed"
python3 -I "$ROOT/scripts/apptest/screens_index.py" rename "$OUT/screens"
echo "::endgroup::"

{
  echo "## T80 delning till EarMind på next (D353), simulator, inte enhet: $([ "$STATUS" = 0 ] && echo grön || echo röd)"
  echo
  echo '```'
  sed -n '1,/^Log:/p' "$OUT/t80-log.txt" 2>/dev/null || echo "no log"
  echo '```'
  echo
  echo "Detaljer:"
  echo '```'
  grep -E "MISS|UNCLEAR|T80 |TAP |SCREEN" "$OUT/t80-log.txt" 2>/dev/null | cut -c1-600
  echo '```'
  echo
  echo "Inkorgen före och efter:"
  echo '```'
  cat "$OUT/logs/inbox-before.txt" "$OUT/logs/inbox-after.txt" 2>/dev/null || echo "(no inbox)"
  echo '```'
  echo
  echo "Appens och tilläggets logg (delning):"
  echo '```'
  grep -iE "share|inbox|unplayed|LumenShare" "$OUT/logs/app.log" 2>/dev/null | cut -c1-260 | head -n 120
  echo '```'
} > "$OUT/summary.md"
cat "$OUT/summary.md" | head -n 150
exit $STATUS
