#!/bin/bash
# A180 (D292): the archive the signed build is exported from, and the checks on what was signed.
#
#   store-archive.sh setup                              Xcode 26 and the generated project
#   store-archive.sh archive <Beta|Release> <team id>   build/Lumen-store.xcarchive, ad hoc signed with the entitlements
#   store-archive.sh dry <Lumen.app> <Beta|Release>     what each bundle would be signed with; signs nothing
#   store-archive.sh check <Lumen.app> <Beta|Release> <team id> [store]
#
# Why the archive is not signed by Xcode: on a new CI machine "xcodebuild archive" with automatic signing asks Apple
# for a new development certificate every run (its private key stays on the machine that is thrown away), until the
# account has no certificates left. An App Store Connect key is meant for the export. So the archive is built unsigned
# and then signed ad hoc, only to put each target's entitlements where the export reads them (an unsigned archive
# carries none, and the app group and App Attest would be lost). The export signs for real, with the certificate
# Apple keeps (cloud signing). Nothing here talks to Apple and no secret is read.
set -euo pipefail

ARCHIVE="build/Lumen-store.xcarchive"
GROUP="group.se.earmind.app"

fail() { echo "::error::$1" >&2; exit 1; }
plist() { /usr/libexec/PlistBuddy -c "Print :$2" "$1" 2>/dev/null || true; }

# The entitlements file a target is signed with in a configuration, from the project itself.
entitlements_file() {
  # -target, without a scheme and without -derivedDataPath (xcodebuild refuses that pair, run 44594095250).
  xcodebuild -project Lumen.xcodeproj -target "$1" -configuration "$2" -showBuildSettings 2>/dev/null \
    | awk '$1 == "CODE_SIGN_ENTITLEMENTS" { print $3 }'
}

# Every extension in the app, one per line, as "<target> <bundle>". (LumenShare was missed when they were named here one
# by one: added 13 Dec, it would have been exported without its app group.) A target has its product's name.
extensions() {
  local one
  for one in "$1"/PlugIns/*.appex; do
    [ -d "$one" ] || continue
    echo "$(basename "$one" .appex) $one"
  done
}

# The two extensions the app has; without this an empty PlugIns folder would pass the loops.
need_extensions() {
  local name
  for name in LumenControls LumenShare; do
    [ -d "$1/PlugIns/$name.appex" ] || fail "$name.appex is missing from the app"
  done
}

# The entitlements file of a target, or a stop: it must be there and carry the app group.
checked_entitlements() {
  local file
  file="$(entitlements_file "$1" "$2")"
  [ -n "$file" ] && plutil -lint "$file" >/dev/null || fail "No readable entitlements file for $1 ($2)"
  [ "$(plist "$file" com.apple.security.application-groups:0)" = "$GROUP" ] || fail "$file ($1) has not the app group $GROUP"
  echo "$file"
}

# The dry run (D377): the same bundles and files as the signing takes, on an unsigned app. No codesign, no team, no upload.
dry() {
  local app="$1" config="$2" target bundle file id
  need_extensions "$app"
  echo "== What would be ad hoc signed ($config), from the inside out; nothing is signed"
  while read -r target bundle; do
    file="$(checked_entitlements "$target" "$config")"
    id="$(plist "$bundle/Info.plist" CFBundleIdentifier)"
    [[ "$id" = se.earmind.app.* ]] || fail "$(basename "$bundle") has the bundle identifier '$id', not one under se.earmind.app"
    echo "  $(basename "$bundle") ($id) with $file"
  done < <(extensions "$app")
  file="$(checked_entitlements Lumen "$config")"
  echo "  $(basename "$app") ($(plist "$app/Info.plist" CFBundleIdentifier)) with $file"
}

# Ad hoc: no certificate, no team's key. The two identifiers are the ones Xcode adds when it signs.
sign_ad_hoc() {
  local bundle="$1" file="$2" team="$3" id tmp
  id="$(plist "$bundle/Info.plist" CFBundleIdentifier)"
  [ -n "$id" ] || fail "$(basename "$bundle") has no bundle identifier"
  [ -n "$file" ] && plutil -lint "$file" >/dev/null || fail "No readable entitlements file for $(basename "$bundle")"
  tmp="$(mktemp -d)/entitlements.plist"
  cp "$file" "$tmp"
  /usr/libexec/PlistBuddy -c "Add :application-identifier string $team.$id" \
    -c "Add :com.apple.developer.team-identifier string $team" "$tmp"
  codesign --force --sign - --timestamp=none --generate-entitlement-der --entitlements "$tmp" "$bundle"
  echo "  ad hoc signed: $(basename "$bundle") ($id) with $file"
}

# What a bundle is signed with, as a plist file.
signed_entitlements() {
  local out
  out="$(mktemp -d)/signed.plist"
  codesign -d --entitlements - --xml "$1" > "$out" 2>/dev/null || true
  [ -s "$out" ] || fail "$(basename "$1") is signed with no entitlements"
  plutil -convert xml1 "$out"
  echo "$out"
}

setup() {
  # As ios-build.yml: the newest Xcode 26.x on the image, and the project from project.yml (D14).
  local xcode
  xcode="$(ls -d /Applications/Xcode_26*.app | sort -V | tail -n 1)"
  echo "Selecting: $xcode"
  sudo xcode-select -s "$xcode"
  xcodebuild -version
  brew install xcodegen
  xcodegen generate
}

archive() {
  local config="$1" team="$2"
  mkdir -p build-logs
  xcodebuild archive \
    -project Lumen.xcodeproj \
    -scheme Lumen \
    -configuration "$config" \
    -destination 'generic/platform=iOS' \
    -archivePath "$ARCHIVE" \
    -derivedDataPath DerivedData-store \
    CODE_SIGNING_ALLOWED=NO \
    CODE_SIGNING_REQUIRED=NO \
    CODE_SIGN_IDENTITY="" \
    SPOTIFY_CLIENT_ID="${SPOTIFY_CLIENT_ID:-}" \
    CURRENT_PROJECT_VERSION="${GITHUB_RUN_ID}" \
    LUMEN_GIT_SHA="${GITHUB_SHA::7}" \
    2>&1 | tee build-logs/xcodebuild-store.log | xcbeautify --renderer github-actions

  local app="$ARCHIVE/Products/Applications/Lumen.app"
  test -d "$app" && test -d "$app/PlugIns/LumenControls.appex"
  echo "== Ad hoc signing, from the inside out"
  if [ -d "$app/Frameworks" ]; then
    find "$app/Frameworks" -maxdepth 1 \( -name '*.framework' -o -name '*.dylib' \) -print0 \
      | while IFS= read -r -d '' one; do
          codesign --force --sign - --timestamp=none "$one"
          echo "  ad hoc signed: $(basename "$one")"
        done
  fi
  need_extensions "$app"
  local target bundle file
  while read -r target bundle; do
    file="$(checked_entitlements "$target" "$config")"
    sign_ad_hoc "$bundle" "$file" "$team"
  done < <(extensions "$app")
  sign_ad_hoc "$app" "$(entitlements_file Lumen "$config")" "$team"
  codesign --verify --deep --strict "$app"
  check "$app" "$config" "$team"
}

check() {
  local app="$1" config="$2" team="$3" store="${4:-}"
  local appex="$app/PlugIns/LumenControls.appex" bundle file id
  test -d "$app" && test -d "$appex"
  need_extensions "$app"
  local bundles=("$app") target
  while read -r target bundle; do bundles+=("$bundle"); done < <(extensions "$app")

  echo "== Version and build number"
  local wanted
  wanted="$(sed -nE 's/^ *MARKETING_VERSION: "([^"]+)".*/\1/p' project.yml | sort -u)" # D374: one number, for all three
  [ "$(echo "$wanted" | wc -w)" -eq 1 ] || fail "project.yml has not one MARKETING_VERSION: $wanted"
  for bundle in "${bundles[@]}"; do
    local version build
    version="$(plist "$bundle/Info.plist" CFBundleShortVersionString)"; build="$(plist "$bundle/Info.plist" CFBundleVersion)"
    echo "  $(basename "$bundle"): version $version, build $build"
    [ "$version" = "$wanted" ] || fail "$(basename "$bundle") has version '$version', not $wanted"
    [ "$build" = "${GITHUB_RUN_ID}" ] || fail "$(basename "$bundle") has build '$build', not this run's id ${GITHUB_RUN_ID}"
  done
  [ "$(plist "$app/Info.plist" CFBundleIdentifier)" = "se.earmind.app" ] || fail "Unexpected bundle identifier of the app"
  [ "$(plist "$appex/Info.plist" CFBundleIdentifier)" = "se.earmind.app.controls" ] || fail "Unexpected bundle identifier of the widget"
  [ "$(plist "$app/PlugIns/LumenShare.appex/Info.plist" CFBundleIdentifier)" = "se.earmind.app.share" ] || fail "Unexpected bundle identifier of the share extension"
  [ "$(plist "$app/Info.plist" ITSAppUsesNonExemptEncryption)" = "false" ] || fail "ITSAppUsesNonExemptEncryption must be false"

  echo "== What each bundle is signed with"
  for bundle in "${bundles[@]}"; do
    id="$(plist "$bundle/Info.plist" CFBundleIdentifier)"
    file="$(signed_entitlements "$bundle")"
    echo "  $(basename "$bundle"): $(/usr/libexec/PlistBuddy -c 'Print' "$file" | tr -s ' \n' ' ')"
    [ "$(plist "$file" application-identifier)" = "$team.$id" ] || fail "$(basename "$bundle") is not signed as $id of the team"
    [ "$(plist "$file" com.apple.developer.team-identifier)" = "$team" ] || fail "$(basename "$bundle") is signed for another team"
    [ "$(plist "$file" com.apple.security.application-groups:0)" = "$GROUP" ] || fail "$(basename "$bundle") lost the app group the extensions share with the app"
    [ "$(plist "$file" get-task-allow)" != "true" ] || fail "$(basename "$bundle") can be debugged (get-task-allow): not a store build"
    if [ -n "$store" ]; then
      test -f "$bundle/embedded.mobileprovision" || fail "$(basename "$bundle") has no provisioning profile"
      codesign -dvv "$bundle" 2>&1 | grep -q "^TeamIdentifier=$team\$" || fail "$(basename "$bundle") is not signed by the team's certificate"
    fi
  done
  local attest
  attest="$(plist "$(signed_entitlements "$app")" com.apple.developer.devicecheck.appattest-environment)"
  if [ "$config" = "Release" ]; then
    [ "$attest" = "production" ] || fail "The Release app must be signed with App Attest set to production (D243)"
  fi
  echo "  App Attest in the signature: ${attest:-not set (TestFlight and the App Store use production whatever is set)}"

  # A142 (D227): the test mode sends the microphone's audio to us. It is in Beta and never in Release.
  echo "== The test mode"
  if LC_ALL=C grep -rlaE 'functions/v1/debug-audio' "$app" >/dev/null; then
    [ "$config" = "Beta" ] || fail "The test mode (D140) is in the Release app. It may only be in Debug and Beta (A142, D227)"
    echo "  in the app (Beta: testers only, never the App Store)"
  else
    [ "$config" = "Release" ] || fail "The test mode is missing from the Beta app (A142, D227)"
    echo "  not in the app (Release)"
  fi
}

case "${1:-}" in
  setup) setup ;;
  archive) [ $# -eq 3 ] || fail "usage: store-archive.sh archive <Beta|Release> <team id>"; archive "$2" "$3" ;;
  dry) [ $# -eq 3 ] || fail "usage: store-archive.sh dry <Lumen.app> <Beta|Release>"; dry "$2" "$3" ;;
  check) [ $# -ge 4 ] || fail "usage: store-archive.sh check <Lumen.app> <Beta|Release> <team id> [store]"; check "$2" "$3" "$4" "${5:-}" ;;
  *) fail "usage: store-archive.sh setup|archive|dry|check ..." ;;
esac
