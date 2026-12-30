#!/bin/bash

# Remove Interval Timer. Your timers stay, unless you add --with-timers.

set -euo pipefail

DATA=${XDG_DATA_HOME:-$HOME/.local/share}
CONFIG=${XDG_CONFIG_HOME:-$HOME/.config}/interval-timer
STATE=${XDG_STATE_HOME:-$HOME/.local/state}/interval-timer
BIN=$HOME/.local/bin/interval-timer

[[ ! -x $BIN ]] || "$BIN" quit
rm -f "$BIN" "$DATA/applications/interval-timer.desktop" "$DATA/icons/hicolor/scalable/apps/interval-timer.svg"
rm -rf "$DATA/interval-timer" "$STATE"
command -v update-desktop-database >/dev/null && update-desktop-database -q "$DATA/applications" || true

if [[ ${1:-} == "--with-timers" ]]; then
  rm -rf "$CONFIG"
  echo "Removed, with your timers."
else
  echo "Removed. Your timers are still in $CONFIG/timers.json"
fi
