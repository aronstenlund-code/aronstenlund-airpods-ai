#!/usr/bin/env bash
# T75 (Toby (moln) 2026-12-12, D319/A188): what the App Store build shows. AppTests/E2E/Screens/A188Tests.swift through
# t62.sh (the screenshot scenes settingsAdvanced and canDo: no Diagnostik, no "Kommer snart", no Spotify), then the
# built app: nothing for Spotify in Info.plist, and the voice's lines say EarMind ("Säg Lumen" is not in the binary).
# Output: apptest-out/t62/t75-log.txt, summary.md. Simulator only, never a device test.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
OUT="$ROOT/apptest-out/t62"
mkdir -p "$OUT"
rm -f "$OUT/t75-log.txt"
TEST=A188Tests LABEL=t75 bash "$ROOT/scripts/apptest/t62.sh"
STATUS=$?
FAILS=()
grep -E "error: .*T75" "$OUT/logs/t62-t75.log" 2>/dev/null | sed 's/.*failed - //' | sort -u | while read -r line; do echo "FEL $line" >> "$OUT/t75-log.txt"; done

echo "::group::The built app (Info.plist, the voice's lines)"
APP="$(ls -d "$ROOT"/DerivedData-e2e/Build/Products/Debug-iphonesimulator/*.app 2>/dev/null | grep -v Runner | head -n 1)"
if [ -z "$APP" ]; then
  FAILS+=("no built app to check")
else
  echo "app: $APP"
  SPOTIFY="$(plutil -p "$APP/Info.plist" | grep -iE '"(lumen-)?spotify"|\.spotify"' || true)"
  QUERIES="$(plutil -extract LSApplicationQueriesSchemes json -o - "$APP/Info.plist" 2>/dev/null || true)"
  echo "Spotify in Info.plist: ${SPOTIFY:-none}; LSApplicationQueriesSchemes: ${QUERIES:-none}"
  [ -n "$SPOTIFY" ] && FAILS+=("Info.plist declares something for Spotify: $SPOTIFY")
  echo "$QUERIES" | grep -qi spotify && FAILS+=("Info.plist asks for the spotify scheme")
  BIN="$APP/$(plutil -extract CFBundleExecutable raw -o - "$APP/Info.plist")"
  OLD="$(LC_ALL=C grep -aoE "S(äg|ay) Lumen[^.\"]{0,30}" "$BIN" 2>/dev/null | sort -u || true)"
  echo "'Säg/Say Lumen' in the binary: ${OLD:-none}"
  [ -n "$OLD" ] && FAILS+=("the voice's lines still say Lumen: $(echo "$OLD" | paste -sd '|' -)")
fi
echo "::endgroup::"
for f in ${FAILS[@]+"${FAILS[@]}"}; do echo "FEL $f" | tee -a "$OUT/t75-log.txt"; done
[ ${#FAILS[@]} -gt 0 ] && STATUS=1
{
  echo "## T75 A188: App Store-bygget (simulator, inte enhet): $([ "$STATUS" = 0 ] && echo grön || echo röd)"
  echo
  echo '```'
  cat "$OUT/t75-log.txt" 2>/dev/null || echo "no log"
  echo '```'
} > "$OUT/summary.md"
cat "$OUT/summary.md"
exit $STATUS
