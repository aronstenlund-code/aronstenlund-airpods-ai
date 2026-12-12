#!/usr/bin/env bash
# D319/D313 (Toby (moln) 2026-12-12): turn Reduce Motion (Minska rörelse) on in a booted Simulator for Angela Fable's
# D313 review. Sourced by screens.sh (config `...:reduce`) and t36.sh (T74). The setting is read at boot, so the
# Simulator is restarted; the tests then check `UIAccessibility.isReduceMotionEnabled` in their own runner process.
#
#   source scripts/apptest/reduce_motion.sh; reduce_motion_on "$UDID"
reduce_motion_on() {
  local udid="$1"
  xcrun simctl spawn "$udid" defaults write com.apple.Accessibility ReduceMotionEnabled -bool true
  xcrun simctl shutdown "$udid" >/dev/null 2>&1 || true
  xcrun simctl boot "$udid"
  xcrun simctl bootstatus "$udid" -b >/dev/null
  echo "Reduce Motion (com.apple.Accessibility ReduceMotionEnabled): $(xcrun simctl spawn "$udid" defaults read com.apple.Accessibility ReduceMotionEnabled 2>&1)"
}
