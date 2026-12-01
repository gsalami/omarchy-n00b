# n00b Modus für Omarchy

Omarchy mit der Maus statt mit der Tastatur. Ein Schalter, jederzeit umkehrbar.

**An:**
- Alle Arbeitsflächen mit freien Fenstern statt Kacheln
- Titelleiste an jedem Fenster mit − (minimieren ins Dock), □ (maximieren), × (schliessen)
- Fenster an der Titelleiste verschieben, an den Rändern grösser/kleiner ziehen
- Dock unten, immer sichtbar: Apps starten, offene und minimierte Fenster zurückholen
- Fensterknöpfe auch in GTK-Apps (Dateien, Einstellungen usw.)

**Aus:** genau der Zustand von vorher (Layouts pro Arbeitsfläche, Dock-Position, Knöpfe).

## Ein/aus
- Omarchy-Menü › **n00b Modus** (Häkchen zeigt den Zustand)
- App-Starter: «n00b Modus»
- Terminal: `omarchy-n00b on | off | toggle | status`

## Installation
`./install.sh` (kein sudo). Legt `~/.local/bin/omarchy-n00b`, einen App-Starter-Eintrag
und eine Zeile in `~/.config/omarchy/extensions/omarchy-menu.jsonc` an.

## Warum Omarchy-Updates weiter funktionieren
Der Modus nutzt nur Omarchys eigene Schalter: den schwebenden Workspace-Modus
(`~/.local/state/omarchy/workspace-layouts/`), das eingebaute Dock (`omarchy dock`),
die Titelleisten von `omarchy-hyprland-titlebars` und gsettings. Nichts unter
`/usr/share/omarchy` wird verändert.

## Nächste Schritte (Ideen)
- App-Store mit Maus (GNOME Software + Flatpak)
- Einstellungs-Fenster für WLAN, Bluetooth, Ton, Bildschirm, Drucker
- Assistenten-Knopf im Dock: Agent per Chat/Sprache statt Terminal
- Update-Knopf mit automatischem Systemstand vorher
