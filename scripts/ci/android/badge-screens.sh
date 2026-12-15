#!/bin/bash

# Opens Settings, Support SimpleX, Choose your badge, How long and Check order in the app that smoke-test.sh left at
# the chat list, saves each screen at the top and scrolled down, and lists the web purchase and investment texts found
# in each screen's accessibility tree.
# Usage: UI_OUT=<dir> scripts/ci/android/badge-screens.sh

set -euo pipefail

: "${UI_OUT:?UI_OUT must be the output directory of smoke-test.sh}"
ui=$(dirname "$0")/ui
checks=$UI_OUT/badge-checks.txt
forbidden=("Wefunder" "Invest" "Own a part of SimpleX" "Buy in browser" "badges.simplex.chat")
: > "$checks"

check_screen() {
  local name=$1 txt word
  txt=$(find "$UI_OUT" -maxdepth 1 -name "[0-9][0-9]-$name.txt" | sort | tail -n 1)
  for word in "${forbidden[@]}"; do
    if grep -qiF "$word" "$txt"; then
      echo "FOUND $name: \"$word\": $(grep -iF "$word" "$txt" | paste -sd '|')" | tee -a "$checks"
    else
      echo "ABSENT $name: \"$word\"" | tee -a "$checks"
    fi
  done
}

screen() {
  "$ui" shot "$1"
  check_screen "$1"
  "$ui" scroll 540 1800 down 2
  sleep 1
  "$ui" shot "$1-scrolled"
  check_screen "$1-scrolled"
  "$ui" scroll 540 600 up 2
}

open_until() {
  local button=$1 shown=$2
  for _ in 1 2 3 4 5 6; do
    if ! "$ui" find "$button" > /dev/null 2>&1; then
      "$ui" scroll 540 1800 down 2
    fi
    "$ui" click-text "$button" 10 || true
    "$ui" wait "$shown" 10 && return 0
  done
  return 1
}

"$ui" click-text "profile image placeholder" 20
"$ui" click-text "Settings" 20
"$ui" wait "Support SimpleX" 20
screen settings

open_until "Support SimpleX" "Restore purchases"
screen support-simplex

open_until "Choose your badge" "Larger files that stay available longer"
screen choose-badge

open_until "Continue" "How long"
screen how-long

open_until "Continue" "Check your order"
screen check-order

if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  {
    echo "### Badge screens"
    echo
    sed 's/^/- /' "$checks"
  } >> "$GITHUB_STEP_SUMMARY"
fi
echo "badge screens: $(grep -c '^FOUND' "$checks" || true) texts found"
