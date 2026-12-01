# n00b Modus für Omarchy

Omarchy mit der Maus statt mit der Tastatur. Ein Schalter, jederzeit umkehrbar.
Alles Agentische bleibt, nur die Bedienung wird mausfreundlich.

## Was der Modus macht

**Fenster**
- Alle Arbeitsflächen mit freien Fenstern statt Kacheln
- Titelleiste an jedem Fenster: − (ins Dock), □ (maximieren), × (schliessen)
- Fenster an der Titelleiste verschieben, an den Rändern grösser/kleiner ziehen

**Dock** (unten, immer sichtbar)
- Vorne: **Assistent**, **Einstellungen**, **App-Store**, **Bildschirmfoto**, **Ablage**, **Bildschirm senden**, danach die bisherigen Apps
- Offene und minimierte Fenster zurückholen, ⋮⋮⋮ zeigt alle Apps
- Kurz mit der Maus über einem Symbol: Name und was es tut
- Rechtsklick zeigt zusätzlich die Kurzbefehle der App (z. B. «Aktuelles Fenster ablegen»)
- Dafür eine angepasste Kopie von Omarchys Dock (`dock/n00b-dock`, `dock/patch.py`), die nach jedem
  Omarchy-Update neu erzeugt wird (Hook `post-update.d`). Passt die Anpassung nicht mehr, bleibt das Original-Dock.

**Drei Apps** (`n00b-app`) und **Bildschirmfoto**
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

- **Bildschirmfoto**: Klick im Dock, Bereich aufziehen oder Fenster anklicken. Das Bild landet in der
  Zwischenablage und im Bilder-Ordner, mit Knöpfen «Öffnen» und «Bearbeiten» (Omarchys `omasnap`).
  Rechtsklick: ganzer Bildschirm, ein Fenster, Text aus Bild kopieren. Auch als Kachel in den Einstellungen.

Alle drei Fenster folgen dem Omarchy-Theme (Farben aus `colors.toml`, hell/dunkel, Omarchy-Schrift)
und wechseln mit, wenn das Theme oder die Schrift geändert wird.

**Aus** stellt genau den Zustand von vorher wieder her: Layout pro Arbeitsfläche,
Dock-Position, angepinnte Apps.

## Ablage (Scratchpad)
Omarchys Scratchpad heisst im n00b Modus «Ablage»: ein Platz für Fenster, die man griffbereit
haben will, ohne dass sie im Weg sind (Notizen, Assistent, Rechner …).
- Knopf **⤓** in jeder Titelleiste: Fenster in die Ablage legen, dort gedrückt holt es zurück
- **Ablage** im Dock: ein- und ausblenden; Rechtsklick: aktuelles Fenster ablegen, alle zurückholen
- Omarchy-Menü › n00b Modus › Ablage: dasselbe als Menü
- Fenster in der Ablage schweben frei mit Titelleiste, statt den ganzen Bildschirm zu füllen
  (`hypr/n00b-scratchpad.lua`; Omarchy selbst lässt die Ablage gekachelt)
- Tastatur geht weiter: Super+S zeigt, Super+Alt+S legt ab
- Terminal: `n00b-ablage zeigen | ablegen | zurueck | alle`

## Bildschirm senden (für Zoom, Teams, Slack, Meet auf einem anderen Computer)
Klick auf **Bildschirm senden** im Dock startet einen Stream im lokalen Netz; nochmals klicken stoppt.
Die Mitteilung zeigt Code und Adresse (Adresse liegt in der Zwischenablage). Auf dem anderen Computer
die Adresse im Browser öffnen (Vollbild: F oder Doppelklick) oder eine eigene App benutzen
(`stream/MAC-APP.md` beschreibt das Protokoll), dann dieses Fenster im Call teilen.
- `stream/n00b-stream start | stop | toggle | status`; MJPEG über HTTP, Port 8765, Bonjour `_n00bstream._tcp`
- Aufnahme mit `wf-recorder`, nur solange jemand zuschaut; Mitteilung, sobald jemand zuschaut
- Zugang nur mit dem Code; Firewall-Freigabe nur fürs Heimnetz, einmalig mit Passwort
- Warum nicht NDI: NDI kommt nur als fertig gebautes Programm, das auf Asahi (16K-Speicherseiten) oft nicht läuft,
  und ein Browser kann NDI nicht anzeigen

## Bildschirm bedienen (Computer Use)
Der Assistent kann den Bildschirm ansehen und Maus und Tastatur bedienen, mit Claude und mit Codex.
Er fragt vorher «Darf ich kurz die Maus übernehmen?», und eine Mitteilung zeigt, solange er steuert.
Werkzeuge (`computer/server.py`, MCP-Server, nur Python-Standardbibliothek): `screenshot`, `list_windows`,
`focus_window`, `click`, `move_mouse`, `drag`, `scroll`, `type_text`, `key`. Augen: `grim`. Maus: Hyprland
bewegt den Zeiger, `computer/vpointer.py` klickt und scrollt über einen virtuellen Wayland-Zeiger. Tasten: `wtype`.

Sicherheitssperren im Werkzeug selbst, nicht nur in der Anleitung für die KI:
- Klicks, Tasten und Text brauchen das Zielfenster (`window`). Liegt die Stelle oder das aktive Fenster
  woanders, passiert nichts. So landet nie ein Enter in einer App, die gerade nach vorne gesprungen ist.
- Chat- und Mail-Apps (Slack, WhatsApp, Signal, Teams, Outlook, Thunderbird, Gmail …) nur anschauen, nie bedienen.
- Kein Tippen in Passwort- und Anmeldefenster.
- Die KI läuft mit `computer/blocked-bin` vorne im `PATH`: `wtype`, `ydotool` & Co. und Tasten über `hyprctl`
  sind dort gesperrt. Maus und Tastatur gehen nur über die geprüften Werkzeuge.
- Testmodus ohne echte Klicks: `N00B_COMPUTER_DRYRUN=1`.

## Tastenkürzel wie am Mac
Im n00b Modus ist ⌘ (die Super-Taste) die Mac-Befehlstaste. Beim Ausschalten gilt wieder alles wie in Omarchy.

| Mac | Wirkung |
|---|---|
| ⌘ + Buchstabe (C, V, X, Z, A, S, F, N, T, W, P, O, R, L, …) | Ctrl + Buchstabe an die App, im Terminal Ctrl+Shift |
| ⇧⌘Z / ⇧⌘T / ⇧⌘N / ⇧⌘G | Wiederholen / Tab wieder öffnen / neues privates Fenster / rückwärts suchen |
| ⌘1…9, ⌘0, ⌘-, ⌘+, ⌘, | Tabs, Zoom, Einstellungen der App |
| ⌘Q · ⌘H · ⌘M | App beenden · Fenster ins Dock · Fenster ins Dock |
| ⌘Tab / ⇧⌘Tab | Nächstes / vorheriges Fenster |
| ⌘Leertaste | App-Starter (wie Spotlight) |
| ⌃⌘F · ⌃⌘Q · ⌃⌘Leertaste | Vollbild · Sperren · Emojis |
| ⌥⌘Esc | Programm sofort beenden (Fenster anklicken, Esc bricht ab) |
| ⇧⌘3 · ⇧⌘4 · ⇧⌘5 | Bildschirmfoto ganz · Bereich · Aufnahme-Menü |
| ⌃← / ⌃→ · ⌃1…9 · ⌃⇧1…9 | Arbeitsfläche wechseln · Arbeitsfläche N · Fenster auf Arbeitsfläche N |
| ⌘← ⌘→ ⌘↑ ⌘↓ (mit ⇧ markieren) | Zeilenanfang, -ende, Textanfang, -ende |
| ⌥← ⌥→ (mit ⇧ markieren) · ⌥⌫ · ⌘⌫ | Wort springen · Wort löschen · bis Zeilenanfang löschen |

Die linke Wahltaste ist ⌥ für diese Kürzel, die rechte tippt weiter Sonderzeichen (@ € …).

Omarchy-Kürzel, die ein Mac-Kürzel belegt, bleiben erreichbar mit **⌃⌥ davor**
(z. B. Tastenkürzel-Übersicht ⌃⌥⌘K, Ablage ⌃⌥⌘S, Fenster-Fokus ⌃⌥⌘←); ist das schon belegt, mit ⌃⌥⇧
(Vollbild-Kachel ⌃⌥⇧⌘F, schwebend/gekachelt ⌃⌥⇧⌘T). Alles steht in der Tastenkürzel-Übersicht
(Einstellungen › Tastenkürzel), die Mac-Kürzel mit «Mac:» davor.

Technik: `hypr/n00b-keys-registry.lua` (vor Omarchys Belegungen geladen) merkt sich jede Belegung,
`hypr/n00b-mac-keys.lua` (am Ende von `hyprland.lua`) verschiebt die belegten und setzt die Mac-Tasten.
Tasten gehen wie bei Omarchys Zwischenablage-Kürzeln per `send_key_state` an die App.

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
- Bildschirmfoto direkt an den Assistenten schicken («Was ist das?»)
- Erste-Schritte-Tour beim ersten Einschalten
- Sprachbedienung des Assistenten direkt im Fenster (heute: Superwhisper-Kürzel)
- Als Arch-Paket `omarchy-n00b` verteilen
