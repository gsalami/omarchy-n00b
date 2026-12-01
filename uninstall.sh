#!/bin/bash
# Entfernt den n00b Modus wieder vollständig (kein sudo nötig).
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"

# Zuerst ausschalten, damit Layouts, Dock und angepinnte Apps zurückkommen.
[[ -x ~/.local/bin/omarchy-n00b ]] && ~/.local/bin/omarchy-n00b off >/dev/null 2>&1

"$here/n00b-sitzung" stopp >/dev/null 2>&1 || true
"$here/ndi/n00b-ndi" stop >/dev/null 2>&1 || true
python3 "$here/menu-entry.py" remove
"$here/dock/n00b-dock" aus >/dev/null 2>&1 || true
rm -f ~/.config/omarchy/hooks/post-update.d/n00b-dock
rm -f ~/.local/bin/omarchy-n00b ~/.local/bin/n00b-app ~/.local/bin/n00b-ablage ~/.local/bin/n00b-sitzung ~/.config/hypr/n00b-sitzung.lua ~/.local/bin/n00b-ndi ~/.local/bin/n00b-ndi-send ~/.config/hypr/n00b-triple-a.lua ~/.config/hypr/n00b-scratchpad.lua ~/.config/hypr/n00b-keys-registry.lua ~/.config/hypr/n00b-mac-keys.lua ~/.config/hypr/n00b-trackpad.lua
for f in "$here"/applications/*.desktop; do rm -f ~/.local/share/applications/"$(basename "$f")"; done
for f in "$here"/icons/*.svg; do rm -f ~/.local/share/icons/hicolor/scalable/apps/"$(basename "$f")"; done
update-desktop-database ~/.local/share/applications 2>/dev/null || true

# Die Zeilen für dreimal «a» aus bindings.lua entfernen.
if [[ -f ~/.config/hypr/bindings.lua ]]; then
  sed -i '/^-- n00b Modus: dreimal «a» öffnet den Assistenten$/d; /^pcall(require, "hypr.n00b-triple-a")$/d; /^-- n00b Modus: Fenster im Scratchpad schweben frei$/d; /^pcall(require, "hypr.n00b-scratchpad")$/d' ~/.config/hypr/bindings.lua
fi
if [[ -f ~/.config/hypr/hyprland.lua ]]; then
  sed -i '/^-- n00b Modus: Tastenbelegungen merken (für die Mac-Tasten)$/d; /^pcall(require, "hypr.n00b-keys-registry")$/d; /^-- n00b Modus: Tastenkürzel wie am Mac (nur wenn der Modus an ist)$/d; /^pcall(require, "hypr.n00b-mac-keys")$/d; /^-- n00b Modus: offene Fenster nach dem Neustart wieder öffnen$/d; /^pcall(require, "hypr.n00b-sitzung")$/d; /^-- n00b Modus: Trackpad ruhiger beim Tippen$/d; /^pcall(require, "hypr.n00b-trackpad")$/d' ~/.config/hypr/hyprland.lua
fi
hyprctl reload >/dev/null 2>&1 || true
rm -rf "${XDG_STATE_HOME:-$HOME/.local/state}/omarchy-n00b" ~/.config/omarchy-n00b
if omarchy-shell shell ping >/dev/null 2>&1; then omarchy restart shell >/dev/null 2>&1 || true; fi
echo "n00b Modus entfernt. Dieser Ordner kann jetzt gelöscht werden: $here"
# Die Handballen-Erkennung fürs Trackpad liegt in /etc und braucht root zum Entfernen.
if [[ -f /etc/libinput/local-overrides.quirks ]] && grep -q omarchy-n00b /etc/libinput/local-overrides.quirks; then
  echo "Hinweis: Trackpad-Einstellung bleibt; entfernen mit: sudo rm /etc/libinput/local-overrides.quirks"
fi
