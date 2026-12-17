#!/usr/bin/env bash
# T78 (Toby (moln), Deangelo 2026-12-13, D334/D335/D338): Angela Schrute's reading in the ear on the branch next, in
# one Simulator: write, paste, photo (-NoteScanMock 1), file (T78-fil.txt in "På min iPhone"), link (example.com),
# Spela and the time to the first sound, pause, Fortsätt from the right sentence, a long text, without network.
# Fake audio only (x-earmind-test, D180: 0 ElevenLabs), no style, no "Skriv åt mig" (D323: no model call).
# The network is switched by the runner as in t36.sh. Never a device test.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
OUT="$ROOT/apptest-out/t78"
DD="$ROOT/DerivedData-e2e"
mkdir -p "$OUT/logs"

SERVICES=()
while IFS= read -r line; do
  case "$line" in ""|"An asterisk"*|"*"*) continue ;; esac
  SERVICES+=("$line")
done < <(networksetup -listallnetworkservices 2>/dev/null)
echo "network services: ${SERVICES[*]:-(none)}"
net_on() {
  for S in "${SERVICES[@]}"; do sudo networksetup -setnetworkserviceenabled "$S" on 2>/dev/null || true; done
  for _ in $(seq 1 30); do curl -sS -m 3 -o /dev/null https://api.github.com && return 0; sleep 2; done
  echo "::warning::network not back after 60 s"
}
net_off() {
  for S in "${SERVICES[@]}"; do sudo networksetup -setnetworkserviceenabled "$S" off 2>/dev/null || true; done
  sleep 3
  if curl -sS -m 3 -o /dev/null https://api.github.com 2>/dev/null; then echo "note: api.github.com still answers"; fi
}
cleanup() {
  [ -n "${WATCHER:-}" ] && kill "$WATCHER" 2>/dev/null
  [ -n "${LOGPID:-}" ] && kill "$LOGPID" 2>/dev/null
  net_on >/dev/null 2>&1
}
trap cleanup EXIT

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

echo "::group::Simulator, photo and file"
xcrun swift "$ROOT/scripts/apptest/material_png.swift" "$OUT/material.png" "Fotosyntes. Växter tillverkar socker av koldioxid och vatten med hjälp av solljus." || echo "::warning::no material picture"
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
[ -f "$OUT/material.png" ] && { xcrun simctl addmedia "$UDID" "$OUT/material.png" || echo "::warning::addmedia failed"; }
# The file for "Lägg till fil": "På min iPhone" is the File Provider Storage of the Files app's group.
DEV="$HOME/Library/Developer/CoreSimulator/Devices/$UDID/data/Containers/Shared/AppGroup"
fps() { find "$DEV" -maxdepth 2 -type d -name "File Provider Storage" 2>/dev/null | head -n 1; }
STORE="$(fps)"
if [ -z "$STORE" ]; then
  xcrun simctl launch "$UDID" com.apple.DocumentsApp >/dev/null 2>&1 || true
  sleep 10
  xcrun simctl terminate "$UDID" com.apple.DocumentsApp >/dev/null 2>&1 || true
  STORE="$(fps)"
fi
if [ -n "$STORE" ]; then
  printf 'Filtext från T78. Den här filen ligger i På min iPhone.\n\nAndra stycket i filen. Det läses i örat med låtsasljud.\n' > "$STORE/T78-fil.txt"
  echo "file: $STORE/T78-fil.txt"
else
  echo "::warning::no File Provider Storage; the file part will be a phone row"
fi
xcrun simctl spawn "$UDID" log config --mode "private_data:on" >/dev/null 2>&1 || echo "note: private_data not allowed"
xcrun simctl spawn "$UDID" log stream --style compact --level info \
  --predicate 'subsystem == "se.earmind.app"' > "$OUT/logs/app.log" 2>&1 &
LOGPID=$!
echo "::endgroup::"

rm -f "$OUT"/t78-net-*
(
  while true; do
    if [ -f "$OUT/t78-net-off.request" ]; then
      rm -f "$OUT/t78-net-off.request"
      echo "$(date -u +%H:%M:%S) network off" >> "$OUT/logs/net.log"
      net_off >> "$OUT/logs/net.log" 2>&1
      touch "$OUT/t78-net-off.done"
      ( sleep 300; echo "$(date -u +%H:%M:%S) watchdog: network on" >> "$OUT/logs/net.log"; net_on ) &
      DOG=$!
    fi
    if [ -f "$OUT/t78-net-on.request" ]; then
      rm -f "$OUT/t78-net-on.request"
      [ -n "${DOG:-}" ] && kill "$DOG" 2>/dev/null; DOG=""
      echo "$(date -u +%H:%M:%S) network on" >> "$OUT/logs/net.log"
      net_on >> "$OUT/logs/net.log" 2>&1
      touch "$OUT/t78-net-on.done"
    fi
    sleep 1
  done
) &
WATCHER=$!

run_test() {
  rm -rf "$RESULT"
  TEST_RUNNER_LUMEN_T78_OUT="$OUT" \
  TEST_RUNNER_LUMEN_T78_ONLY="${T78_ONLY:-}" \
  xcodebuild test-without-building -project LumenE2E.xcodeproj -scheme LumenScreenTour \
    -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath "$DD" -resultBundlePath "$RESULT" \
    -only-testing:"LumenScreenTour/D338ReadAloudTests" CODE_SIGNING_ALLOWED=NO \
    > "$OUT/logs/t78-test.log" 2>&1
}
echo "::group::T78"
RESULT="$OUT/logs/t78.xcresult"
run_test
STATUS=$?
if [ $STATUS -ne 0 ] && grep -qE "Timed out while launching application|Timed out while acquiring background assertion|Timed out while requesting launch progress" "$OUT/logs/t78-test.log"; then
  echo "note: the app did not launch the first time; the test runs once more"
  mv "$OUT/logs/t78-test.log" "$OUT/logs/t78-test-first.log"
  run_test
  STATUS=$?
fi
grep -E "error:|failed|passed|skipped" "$OUT/logs/t78-test.log" | tail -n 15
kill "$LOGPID" 2>/dev/null; LOGPID=""
mkdir -p "$OUT/screens"
xcrun xcresulttool export attachments --path "$RESULT" --output-path "$OUT/screens" || echo "::warning::attachment export failed"
python3 -I "$ROOT/scripts/apptest/screens_index.py" rename "$OUT/screens"
echo "::endgroup::"

{
  echo "## T78 uppläsningen i örat på next (D338), simulator, inte enhet: $([ "$STATUS" = 0 ] && echo grön || echo röd)"
  echo
  echo '```'
  sed -n '1,/^Log:/p' "$OUT/t78-log.txt" 2>/dev/null || echo "no log"
  echo '```'
  echo
  echo "Detaljer:"
  echo '```'
  grep -E "MISS|UNCLEAR|T78 |MARK|SYSTEM ALERT|TAP " "$OUT/t78-log.txt" 2>/dev/null | cut -c1-600
  echo '```'
  echo
  echo "Appens logg (Say:, Reading:, ljudet):"
  echo '```'
  grep -E "Say: |Reading: |Drill audio|drill.*status|Test press|offline|Offline" "$OUT/logs/app.log" 2>/dev/null | cut -c1-260 | head -n 200
  echo '```'
  echo
  echo "Nätet (runner):"
  echo '```'
  cat "$OUT/logs/net.log" 2>/dev/null || echo "(no network switch)"
  echo '```'
} > "$OUT/summary.md"
cat "$OUT/summary.md" | head -n 150
exit $STATUS
