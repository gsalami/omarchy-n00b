#!/usr/bin/env python3
"""Adds or removes the «n00b Modus» submenu in ~/.config/omarchy/extensions/omarchy-menu.jsonc."""
import sys
from pathlib import Path

path = Path.home() / ".config/omarchy/extensions/omarchy-menu.jsonc"
local_bin = Path.home() / ".local/bin"
MARK = "// omarchy-n00b"
toggle = local_bin / "omarchy-n00b"
app = local_bin / "n00b-app"
rows = [
    ('"n00b"', '{"icon":"󰍽","label":"n00b Modus","description":"Maus statt Tastatur"}'),
    ('"n00b.toggle"', f'{{"icon":"󰍽","label":"Ein / Aus","action":"{toggle} toggle","checked":"{toggle} status","description":"Freie Fenster, Titelleisten, Dock"}}'),
    ('"n00b.assistant"', f'{{"icon":"󰭹","label":"Assistent","action":"{app} assistant","description":"Einfach fragen, er erledigt es"}}'),
    ('"n00b.settings"', f'{{"icon":"","label":"Einstellungen","action":"{app} settings","description":"WLAN, Bluetooth, Ton, Drucker"}}'),
    ('"n00b.store"', f'{{"icon":"󰏓","label":"App-Store","action":"{app} store","description":"Programme installieren"}}'),
    ('"n00b.screenshot"', '{"icon":"\uf030","label":"Bildschirmfoto","action":"omarchy-capture-screenshot smart","description":"Bereich, Fenster oder alles"}'),
    ('"n00b.stream"', '{"icon":"\uf26c","label":"Bildschirm senden","action":"n00b-ndi toggle","checked":"n00b-ndi status","description":"Per NDI ins Netz senden"}'),
    ('"n00b.teilen"', '{"icon":"󰥦","label":"Teilen","description":"Wie AirDrop: an Geräte in der Nähe"}'),
    ('"n00b.teilen.oeffnen"', '{"icon":"󰥦","label":"Öffnen / Empfangen","action":"uwsm-app -- localsend","description":"LocalSend öffnen, Dateien empfangen"}'),
    ('"n00b.teilen.dateien"', '{"icon":"\uf15b","label":"Dateien senden …","action":"omarchy-menu-share file","description":"Dateien auswählen und senden"}'),
    ('"n00b.teilen.ordner"', '{"icon":"\uf07b","label":"Ordner senden …","action":"omarchy-menu-share folder","description":"Einen Ordner auswählen und senden"}'),
    ('"n00b.teilen.text"', '{"icon":"\uf0ea","label":"Kopierten Text senden","action":"omarchy-menu-share clipboard","description":"Den Inhalt der Zwischenablage senden"}'),
    ('"n00b.ablage"', '{"icon":"\uf01c","label":"Ablage","description":"Fenster beiseitelegen und hervorholen"}'),
    ('"n00b.ablage.zeigen"', '{"icon":"\uf06e","label":"Zeigen / verstecken","action":"n00b-ablage zeigen","description":"Die Ablage ein- oder ausblenden"}'),
    ('"n00b.ablage.ablegen"', '{"icon":"\uf063","label":"Aktuelles Fenster ablegen","action":"n00b-ablage ablegen","description":"Das vorderste Fenster kommt in die Ablage"}'),
    ('"n00b.ablage.zurueck"', '{"icon":"\uf062","label":"Fenster zurückholen","action":"n00b-ablage zurueck","description":"Das vorderste Ablage-Fenster auf die Arbeitsfläche"}'),
    ('"n00b.ablage.alle"', '{"icon":"\uf062","label":"Alle zurückholen","action":"n00b-ablage alle","description":"Alles aus der Ablage auf die Arbeitsfläche"}'),
]

BEGIN, END = "  // omarchy-n00b begin\n", "  // omarchy-n00b end\n"
text = path.read_text() if path.exists() else "{\n}\n"
lines, skipping = [], False
for line in text.splitlines(keepends=True):
    if line.strip() == BEGIN.strip():
        skipping = True
    elif line.strip() == END.strip():
        skipping = False
    elif not skipping and MARK not in line:  # MARK: rows written inline by older versions
        lines.append(line)
if sys.argv[1:] == ["add"]:
    # Only whole-line comments are allowed; trailing commas are fine for Omarchy's parser.
    opening = next(i for i, l in enumerate(lines) if l.strip().startswith("{"))
    block = [BEGIN] + [f"  {key}: {value},\n" for key, value in rows] + [END]
    lines[opening + 1:opening + 1] = block
path.parent.mkdir(parents=True, exist_ok=True)
backup = path.with_suffix(".jsonc.bak-n00b")
if not backup.exists() and path.exists():
    backup.write_text(text)
path.write_text("".join(lines))
