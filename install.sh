#!/bin/bash
# Installiert den n00b Modus für den aktuellen Benutzer (sudo nur für die Trackpad-Handballen-Erkennung).
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"

# Omarchy bringt alles mit; nur zur Sicherheit prüfen.
if ! command -v omarchy >/dev/null; then echo "Der n00b Modus braucht Omarchy (4.5 oder neuer)." >&2; exit 1; fi
missing=()
python3 -c 'import gi; gi.require_version("Adw", "1")' 2>/dev/null || missing+=(python-gobject libadwaita)
command -v localsend >/dev/null || missing+=(localsend)   # «Teilen» (wie AirDrop)
command -v wf-recorder >/dev/null || missing+=(wf-recorder) # «Bildschirm senden»
if ((${#missing[@]})); then omarchy pkg add "${missing[@]}"; fi
mkdir -p ~/.local/bin ~/.local/share/applications
ln -sf "$here/omarchy-n00b" ~/.local/bin/omarchy-n00b
ln -sf "$here/n00b-app" ~/.local/bin/n00b-app
ln -sf "$here/n00b-ablage" ~/.local/bin/n00b-ablage
ln -sf "$here/n00b-sitzung" ~/.local/bin/n00b-sitzung
ln -sf "$here/ndi/n00b-ndi" ~/.local/bin/n00b-ndi
for f in "$here"/applications/*.desktop; do
  install -m 644 "$f" ~/.local/share/applications/"$(basename "$f")"
done
icons=~/.local/share/icons/hicolor/scalable/apps
mkdir -p "$icons"
install -m 644 "$here"/icons/*.svg "$icons"/
gtk-update-icon-cache -f -t ~/.local/share/icons/hicolor >/dev/null 2>&1 || true
update-desktop-database ~/.local/share/applications 2>/dev/null || true
python3 "$here/menu-entry.py" add
# «Bildschirm senden» per NDI: SDK holen und Sender bauen. Ohne NDI läuft der Rest trotzdem.
"$here/ndi/setup.sh" || echo "Hinweis: NDI nicht eingerichtet; «Bildschirm senden» geht erst nach ./ndi/setup.sh." >&2
# Dreimal «a» öffnet den Assistenten (Hyprland-Lua, geladen aus bindings.lua).
ln -sf "$here/hypr/n00b-triple-a.lua" ~/.config/hypr/n00b-triple-a.lua
grep -qF 'hypr.n00b-triple-a' ~/.config/hypr/bindings.lua ||
  printf '\n-- n00b Modus: dreimal «a» öffnet den Assistenten\npcall(require, "hypr.n00b-triple-a")\n' >>~/.config/hypr/bindings.lua
# Ablage (Scratchpad): Fenster schweben dort frei, Knopf ⤓ in der Titelleiste.
ln -sf "$here/hypr/n00b-scratchpad.lua" ~/.config/hypr/n00b-scratchpad.lua
grep -qF 'hypr.n00b-scratchpad' ~/.config/hypr/bindings.lua ||
  printf '\n-- n00b Modus: Fenster im Scratchpad schweben frei\npcall(require, "hypr.n00b-scratchpad")\n' >>~/.config/hypr/bindings.lua
# Mac-Tastenkürzel: Register vor Omarchys Belegungen, Mac-Tasten ganz am Schluss von hyprland.lua.
ln -sf "$here/hypr/n00b-keys-registry.lua" ~/.config/hypr/n00b-keys-registry.lua
ln -sf "$here/hypr/n00b-mac-keys.lua" ~/.config/hypr/n00b-mac-keys.lua
python3 - <<'PY'
from pathlib import Path
p = Path.home() / ".config/hypr/hyprland.lua"
s = p.read_text()
if "n00b-keys-registry" not in s and 'require("default.hypr.omarchy")' in s:
    s = s.replace('require("default.hypr.omarchy")', '-- n00b Modus: Tastenbelegungen merken (für die Mac-Tasten)\npcall(require, "hypr.n00b-keys-registry")\nrequire("default.hypr.omarchy")', 1)
if "n00b-mac-keys" not in s:
    s = s.rstrip("\n") + '\n\n-- n00b Modus: Tastenkürzel wie am Mac (nur wenn der Modus an ist)\npcall(require, "hypr.n00b-mac-keys")\n'
p.write_text(s)
PY
# Nach dem Neustart die offenen Fenster wieder öffnen (wie am Mac).
ln -sf "$here/hypr/n00b-sitzung.lua" ~/.config/hypr/n00b-sitzung.lua
grep -qF 'hypr.n00b-sitzung' ~/.config/hypr/hyprland.lua ||
  printf '\n-- n00b Modus: offene Fenster nach dem Neustart wieder öffnen\npcall(require, "hypr.n00b-sitzung")\n' >>~/.config/hypr/hyprland.lua
# Trackpad: Zeiger etwas träger, Handballen früher erkennen (MacBook mit Asahi).
ln -sf "$here/hypr/n00b-trackpad.lua" ~/.config/hypr/n00b-trackpad.lua
grep -qF 'hypr.n00b-trackpad' ~/.config/hypr/hyprland.lua ||
  printf '\n-- n00b Modus: Trackpad ruhiger beim Tippen\npcall(require, "hypr.n00b-trackpad")\n' >>~/.config/hypr/hyprland.lua
"$here/trackpad/setup.sh" || echo "Hinweis: Handballen-Erkennung nicht installiert; später mit ./trackpad/setup.sh." >&2
# Nach Omarchy-Updates das angepasste Dock neu erzeugen.
mkdir -p ~/.config/omarchy/hooks/post-update.d
ln -sf "$here/dock/post-update-hook" ~/.config/omarchy/hooks/post-update.d/n00b-dock
if [[ -f "${XDG_STATE_HOME:-$HOME/.local/state}/omarchy-n00b/on" ]]; then "$here/dock/n00b-dock" an >/dev/null 2>&1 || true; fi
hyprctl reload >/dev/null 2>&1 || true
if [[ -f "${XDG_STATE_HOME:-$HOME/.local/state}/omarchy-n00b/on" ]]; then setsid -f ~/.local/bin/n00b-sitzung merken >/dev/null 2>&1 </dev/null || true; fi
echo "Installiert. Ein/aus: Omarchy-Menü › n00b Modus, App-Starter «n00b Modus» oder 'omarchy-n00b toggle'."
# The shell reads new launchers only when it starts; restart it so the dock finds them.
if omarchy-shell shell ping >/dev/null 2>&1; then omarchy restart shell >/dev/null 2>&1 || true; fi

# ./install.sh --on schaltet den n00b Modus gleich ein.
if [[ ${1:-} == --on ]]; then ~/.local/bin/omarchy-n00b on; fi
