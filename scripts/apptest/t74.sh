#!/usr/bin/env bash
# T74 (Toby (moln) 2026-12-12, D319): Angela Fable's D313 review (dark mode, Reduce Motion) through the Säg flow.
# The T36 test (SayFlowTests) in dark mode with Reduce Motion on. Output: apptest-out/t74/. Simulator only.
exec env T36_VARIANT=t74 bash "$(dirname "$0")/t36.sh" "$@"
