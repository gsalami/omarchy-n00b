#!/bin/bash
# Installiert den n00b Modus für den aktuellen Benutzer (kein sudo nötig).
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
mkdir -p ~/.local/bin ~/.local/share/applications
ln -sf "$here/omarchy-n00b" ~/.local/bin/omarchy-n00b
ln -sf "$here/n00b-app" ~/.local/bin/n00b-app
for f in "$here"/applications/*.desktop; do
  install -m 644 "$f" ~/.local/share/applications/"$(basename "$f")"
done
update-desktop-database ~/.local/share/applications 2>/dev/null || true
python3 "$here/menu-entry.py" add
# Dreimal «a» öffnet den Assistenten (Hyprland-Lua, geladen aus bindings.lua).
ln -sf "$here/hypr/n00b-triple-a.lua" ~/.config/hypr/n00b-triple-a.lua
grep -qF 'hypr.n00b-triple-a' ~/.config/hypr/bindings.lua ||
  printf '\n-- n00b Modus: dreimal «a» öffnet den Assistenten\npcall(require, "hypr.n00b-triple-a")\n' >>~/.config/hypr/bindings.lua
hyprctl reload >/dev/null 2>&1 || true
echo "Installiert. Ein/aus: Omarchy-Menü › n00b Modus, App-Starter «n00b Modus» oder 'omarchy-n00b toggle'."
# The shell reads new launchers only when it starts; restart it so the dock finds them.
if omarchy-shell shell ping >/dev/null 2>&1; then omarchy restart shell >/dev/null 2>&1 || true; fi
