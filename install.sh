#!/bin/bash

# Install Interval Timer for this user, or update it. Needs no sudo.

set -euo pipefail

HERE=$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")
DATA=${XDG_DATA_HOME:-$HOME/.local/share}
APP=$DATA/interval-timer
BIN=$HOME/.local/bin/interval-timer
ICONS=$DATA/icons/hicolor/scalable/apps

missing=()
for need in quickshell hyprctl pw-play omarchy-notification-send; do
  command -v "$need" >/dev/null || missing+=("$need")
done
[[ -d /usr/share/omarchy/shell/Ui ]] || missing+=("the Omarchy shell (Omarchy 4)")
if (( ${#missing[@]} > 0 )); then
  printf 'Interval Timer needs: %s\n' "${missing[@]}" >&2
  exit 1
fi

# An app that is open keeps its old files until it starts again.
[[ ! -x $BIN ]] || "$BIN" quit

mkdir -p "$APP" "$HOME/.local/bin" "$DATA/applications" "$ICONS"
cp -r --remove-destination "$HERE/app" "$HERE/bin" "$HERE/uninstall.sh" "$APP/"
ln -sfn "$APP/bin/interval-timer" "$BIN"

cp "$HERE/share/interval-timer.svg" "$ICONS/interval-timer.svg"
"$BIN" icon
sed "s|@BIN@|$BIN|" "$HERE/share/interval-timer.desktop" >"$DATA/applications/interval-timer.desktop"
command -v update-desktop-database >/dev/null && update-desktop-database -q "$DATA/applications" || true

echo "Installed. Open “Interval Timer” from the launcher, or run: interval-timer"
echo "To remove it, run: $APP/uninstall.sh"
