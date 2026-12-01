#!/bin/bash
# Installiert den n00b Modus für den aktuellen Benutzer (kein sudo nötig).
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
mkdir -p ~/.local/bin ~/.local/share/applications
ln -sf "$here/omarchy-n00b" ~/.local/bin/omarchy-n00b
ln -sf "$here/omarchy-n00b.desktop" ~/.local/share/applications/omarchy-n00b.desktop
python3 "$here/menu-entry.py" add
echo "Installiert. Ein/aus: Omarchy-Menü › n00b Modus, App-Starter «n00b Modus» oder 'omarchy-n00b toggle'."
