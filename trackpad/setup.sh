#!/bin/bash
# Installiert die Handballen-Erkennung fürs MacBook-Trackpad nach /etc/libinput/.
# Braucht einmal das Passwort (sudo im Terminal, sonst pkexec). Wirkt nach dem nächsten Anmelden.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
src="$here/local-overrides.quirks"
dst=/etc/libinput/local-overrides.quirks

# Nur auf Macs mit eingebautem Apple-Trackpad (Asahi) nötig.
grep -q 'Name="Apple MTP multi-touch"' /proc/bus/input/devices || exit 0

if [[ -f $dst ]] && cmp -s "$src" "$dst"; then exit 0; fi
if [[ -f $dst ]] && ! grep -q 'omarchy-n00b' "$dst"; then
  echo "Trackpad: $dst existiert schon mit eigenen Einträgen, lasse sie unverändert." >&2
  exit 1
fi
if [[ -t 0 ]]; then
  sudo install -D -m 644 "$src" "$dst"
else
  pkexec install -D -m 644 "$src" "$dst"
fi
echo "Trackpad: Handballen-Erkennung installiert, wirkt nach dem nächsten Anmelden."
