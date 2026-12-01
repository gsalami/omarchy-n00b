# n00b Modus für Omarchy

Omarchy mit der Maus statt mit der Tastatur. Ein Schalter, jederzeit umkehrbar.
Alles Agentische bleibt, nur die Bedienung wird mausfreundlich.

## Was der Modus macht

**Fenster**
- Alle Arbeitsflächen mit freien Fenstern statt Kacheln
- Titelleiste an jedem Fenster: − (ins Dock), □ (maximieren), × (schliessen)
- Fenster an der Titelleiste verschieben, an den Rändern grösser/kleiner ziehen

**Dock** (unten, immer sichtbar)
- Vorne: **Assistent**, **Einstellungen**, **App-Store**, danach die bisherigen Apps
- Offene und minimierte Fenster zurückholen, ⋮⋮⋮ zeigt alle Apps

**Drei Apps** (`n00b-app`)
- **Einstellungen**: grosse Kacheln für WLAN, Bluetooth, Ton, Bildschirm, Drucker, Scanner,
  Design, Hintergrund, Apps, Updates, Energie. Öffnet Omarchys eigene Panels und Menüs.
- **App-Store**: kuratierte Apps (LibreOffice, Microsoft 365, Outlook, Teams, Google Docs,
  Thunderbird, VLC, GIMP …) mit «Installieren» / «Öffnen» / Papierkorb. Suche findet zusätzlich
  alles aus dem Arch-Archiv. Installation über `pkexec` (normales Passwortfenster).
  Nur Arch-Pakete und Web-Apps, weil Flatpak auf Apple-Silicon (16K-Speicherseiten) oft nicht läuft.
- **Assistent**: Chatfenster für Claude Code. Erledigt Aufgaben selbst, fragt vor jeder
  Änderung «Soll ich?», nutzt `pkexec` statt `sudo`. Oben rechts wählbar: **Claude** (Claude Code,
  dein Claude-Abo) oder **Codex** (Codex CLI, dein ChatGPT-Abo); die Wahl bleibt gespeichert
  (`~/.config/omarchy-n00b/assistant.json`). Startfrage möglich:
  `n00b-app assistant "Richte meinen Drucker ein"`.

Alle drei Fenster folgen dem Omarchy-Theme (Farben aus `colors.toml`, hell/dunkel, Omarchy-Schrift)
und wechseln mit, wenn das Theme oder die Schrift geändert wird.

**Aus** stellt genau den Zustand von vorher wieder her: Layout pro Arbeitsfläche,
Dock-Position, angepinnte Apps.

## Dreimal «a»
Dreimal schnell hintereinander «a» drücken öffnet den Assistenten, überall. Die drei «a» werden
wieder gelöscht. Eine andere Taste dazwischen setzt den Zähler zurück, deshalb lösen Wörter wie
«Banane» nichts aus. Läuft komplett in Hyprland (`hypr/n00b-triple-a.lua`, geladen aus
`~/.config/hypr/bindings.lua`), ohne Programmstart pro Tastendruck.

## Ein/aus
- Omarchy-Menü › **n00b Modus** › Ein / Aus (mit Häkchen), dort auch die drei Apps
- App-Starter: «n00b Modus»
- Einstellungen › «n00b Modus aus»
- Terminal: `omarchy-n00b on | off | toggle | status`

## Installation
`./install.sh` (kein sudo). Legt an:
- `~/.local/bin/omarchy-n00b` und `~/.local/bin/n00b-app` (Verknüpfungen auf dieses Verzeichnis)
- Starter in `~/.local/share/applications/`
- einen markierten Block in `~/.config/omarchy/extensions/omarchy-menu.jsonc`

Danach startet es die Omarchy-Oberfläche neu, damit das Dock die neuen Starter kennt.

Voraussetzungen: Omarchy 4.5+, `python-gobject`, `libadwaita`, für den Assistenten `claude`.

## Warum Omarchy-Updates weiter funktionieren
Der Modus nutzt nur Omarchys eigene Schalter: den schwebenden Workspace-Modus
(`~/.local/state/omarchy/workspace-layouts/`), das eingebaute Dock (`omarchy dock`),
die Titelleisten von `omarchy-hyprland-titlebars`, die Shell-Panels und die Menü-Erweiterung.
Nichts unter `/usr/share/omarchy` wird verändert. Updates macht Omarchy selbst inklusive
Systemstand vorher (`omarchy-snapshot`).

## Ideen für später
- Update-Hinweis mit Knopf statt Terminalfenster
- Erste-Schritte-Tour beim ersten Einschalten
- Sprachbedienung des Assistenten direkt im Fenster (heute: Superwhisper-Kürzel)
- Als Arch-Paket `omarchy-n00b` verteilen
