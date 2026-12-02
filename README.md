# n00b Modus für Omarchy

Omarchy mit der Maus statt mit der Tastatur. Ein Schalter, jederzeit umkehrbar.
Alles Agentische bleibt, nur die Bedienung wird mausfreundlich.

## Was der Modus macht

**Fenster**
- Alle Arbeitsflächen mit freien Fenstern statt Kacheln
- Titelleiste an jedem Fenster: − (ins Dock), □ (maximieren), × (schliessen)
- Fenster an der Titelleiste verschieben, an den Rändern grösser/kleiner ziehen
- Nach einem Neustart kommen die offenen Fenster wieder, wie am Mac (siehe «Fenster nach dem Neustart»)

**Dock** (unten, immer sichtbar)
- Vorne: **Assistent**, **Einstellungen**, **App-Store**, **Bildschirmfoto**, **Ablage**, **Bildschirm senden**, **Teilen**, danach die bisherigen Apps
- Offene und minimierte Fenster zurückholen, ⋮⋮⋮ zeigt alle Apps
- Kurz mit der Maus über einem Symbol: Name und was es tut
- Rechtsklick zeigt zusätzlich die Kurzbefehle der App (z. B. «Aktuelles Fenster ablegen»)
- Dafür eine angepasste Kopie von Omarchys Dock (`dock/n00b-dock`, `dock/patch.py`), die nach jedem
  Omarchy-Update neu erzeugt wird (Hook `post-update.d`). Passt die Anpassung nicht mehr, bleibt das Original-Dock.
  Die Kopie startet Apps selbst, denn Omarchy gibt einer kopierten Dock-Erweiterung keinen Zugriff
  auf den App-Starter. Änderungen an der Kopie wirken erst nach `omarchy restart shell`.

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
Dock-Position, angepinnte Apps. Das Mitschreiben der offenen Fenster hört dann auf.

## Fenster nach dem Neustart
Hyprland merkt sich von sich aus nicht, welche Programme offen waren. Darum schreibt
`n00b-sitzung` im Hintergrund alle 5 Sekunden mit: Programm, Arbeitsfläche, Position, Grösse,
bei Terminals der Ordner, bei Web-Apps die Adresse (`~/.local/state/omarchy-n00b/sitzung.json`).
Nach dem Anmelden öffnet es diese Fenster wieder und setzt sie an ihren Platz
(`hypr/n00b-sitzung.lua`, nur beim Start von Hyprland).
- Werden es weniger Fenster, zählt das erst nach 20 Sekunden. So überschreibt das Schliessen
  aller Fenster beim Herunterfahren den Stand nicht.
- Ein Browser wird nur einmal gestartet und bringt seine Tabs selbst mit; seine Fenster
  werden danach an ihren alten Platz gesetzt.
- Terminals kommen im alten Ordner zurück, aber ohne ihren früheren Inhalt.
- Nur bei eingeschaltetem n00b Modus. Von Hand: `n00b-sitzung zeigen | wiederherstellen | stopp`.

**Terminal-Schrift wächst mit.** Foot liest die Schriftgrösse nur beim Start; Omarchys «Text size»
ändert darum nur neue Terminals. `n00b-sitzung` merkt die Änderung an `foot.ini` innerhalb einer
Sekunde und schickt jedem offenen Foot-Fenster Ctrl+0 und Ctrl+Ziffernblock-Plus/-Minus, bis es passt
(Ziffernblock, weil «=» auf der Schweizer Tastatur Umschalt+0 ist). Fenster, die schon vor der
vorherigen Änderung offen waren, bleiben unverändert, weil ihre Startgrösse nicht bekannt ist.

## Ablage (Scratchpad)
Omarchys Scratchpad heisst im n00b Modus «Ablage»: ein Platz für Fenster, die man griffbereit
haben will, ohne dass sie im Weg sind (Notizen, Assistent, Rechner …).
- **⌃S** (Ctrl + S): Ablage ein- und ausblenden
- Knopf **⤓** in jeder Titelleiste: Fenster in die Ablage legen, dort gedrückt holt es zurück
- **Ablage** im Dock: ein- und ausblenden; Rechtsklick: aktuelles Fenster ablegen, alle zurückholen
- Omarchy-Menü › n00b Modus › Ablage: dasselbe als Menü
- Fenster in der Ablage schweben frei mit Titelleiste, statt den ganzen Bildschirm zu füllen
  (`hypr/n00b-scratchpad.lua`; Omarchy selbst lässt die Ablage gekachelt)
- Tastatur geht weiter: Super+S zeigt, Super+Alt+S legt ab
- Terminal: `n00b-ablage zeigen | ablegen | zurueck | alle`

## Bildschirm senden (NDI)
Klick auf **Bildschirm senden** im Dock schickt den Bildschirm als **NDI-Quelle** ins lokale Netz;
nochmals klicken stoppt. Kein Code, keine Adresse: Auf dem anderen Computer erscheint die Quelle
**«RECHNERNAME (Bildschirm)»** in jeder NDI-App, z. B. NDI Studio Monitor, OBS oder vMix.
Für Zoom, Teams, Slack oder Meet auf dem anderen Computer: **NDI Webcam** (aus den kostenlosen
NDI Tools) macht daraus eine Kamera, die man im Call auswählt.
- `n00b-ndi start | stop | toggle | status` (`ndi/n00b-ndi`)
- Gesendet wird der Bildschirm mit dem Fokus, 1920×1080 bei 30 fps, ohne Ton
- Aufnahme mit `wf-recorder`, gesendet von einem kleinen eigenen Sender (`ndi/ndi-send.c`, gebaut nach `~/.local/bin/n00b-ndi-send`)
- Firewall: NDI-Ports nur für das lokale Netz, in dem du gerade bist; pro Netz einmalig mit Passwort
- **NDI SDK**: darf wegen der NDI-Lizenz nicht im Repo liegen. `ndi/setup.sh` (läuft bei `./install.sh`)
  lädt es direkt bei NDI und baut das AUR-Paket `ndi-sdk` lokal, auch für ARM64 (Asahi auf Apple Silicon,
  getestet mit 16K-Speicherseiten). Mit der Installation akzeptierst du die NDI SDK License Agreement.
  Das Paket aktualisiert sich nicht automatisch; für eine neue Version `./ndi/setup.sh` nach
  `sudo pacman -R ndi-sdk` erneut ausführen.

## Teilen (wie AirDrop)
**Teilen** im Dock öffnet LocalSend: Dateien, Ordner oder Text an Geräte in der Nähe senden und
von dort empfangen. Funktioniert mit iPhone, Android, Mac und Windows, wenn dort die App
**LocalSend** installiert ist (AirDrop selbst geht nur zwischen Apple-Geräten). Rechtsklick:
Dateien, Ordner oder kopierten Text direkt senden (Omarchys `omarchy-menu-share`).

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
| ⌘Tab / ⇧⌘Tab | Zwischen Apps wechseln (zuletzt benutzte zuerst; ⌘ gedrückt halten und Tab mehrmals drücken) |
| ⌘< / ⇧⌘< | Zwischen den Fenstern derselben App wechseln (Taste links von Y) |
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

## Trackpad beim Tippen
Omarchy sperrt das Trackpad beim Tippen schon, aber nur 0,2 bis 0,5 Sekunden nach dem letzten
Tastendruck (fest in libinput, nicht einstellbar). Bei einer kurzen Tipp-Pause verschiebt der
aufliegende Handballen dann den Zeiger. Darum, nur für das eingebaute MacBook-Trackpad (Asahi):
- **Handballen früher erkennen**: libinput ignoriert breite Auflageflächen ab 1000 statt 1600
  (`trackpad/local-overrides.quirks`, nach `/etc/libinput/` durch `trackpad/setup.sh`, braucht
  einmal das Passwort, wirkt nach dem nächsten Anmelden).
- **Zeiger etwas träger**: Empfindlichkeit −0.3 statt 0 (`hypr/n00b-trackpad.lua`, wirkt sofort).
Gilt unabhängig vom Ein/aus-Schalter. Zu träge oder werden Finger ignoriert: die Zahlen in den
beiden Dateien anpassen.

## Tasten wiederholen langsamer
Eine gedrückte Taste wiederholt erst nach 0,8 Sekunden und dann 12-mal pro Sekunde (Omarchy:
0,25 Sekunden, 40-mal), damit ein etwas zu langer Tastendruck keine doppelten Buchstaben gibt
(`hypr/n00b-trackpad.lua`, wirkt sofort, in schon offenen Terminals erst nach dem Neuöffnen).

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
```
git clone https://github.com/gsalami/omarchy-n00b ~/Code/omarchy-n00b
cd ~/Code/omarchy-n00b && ./install.sh --on
```
`--on` schaltet den Modus gleich ein. Kein sudo; für Pakete erscheint Omarchys Passwortfenster. Legt an:
- `~/.local/bin/omarchy-n00b`, `n00b-app`, `n00b-ablage`, `n00b-sitzung`, `n00b-ndi` (Verknüpfungen auf dieses Verzeichnis)
- `~/.local/bin/n00b-ndi-send` (gebaut) und das Paket `ndi-sdk` (Passwortfenster), siehe «Bildschirm senden»
- Starter in `~/.local/share/applications/`
- einen markierten Block in `~/.config/omarchy/extensions/omarchy-menu.jsonc`

Danach startet es die Omarchy-Oberfläche neu, damit das Dock die neuen Starter kennt.

Voraussetzungen: Omarchy 4.5+, `python-gobject`, `libadwaita`, `localsend`, `wf-recorder` (werden bei Bedarf installiert),
für NDI `base-devel`, für den Assistenten `claude` oder `codex`.

Entfernen: `./uninstall.sh` (das Paket `ndi-sdk` bleibt; `sudo pacman -R ndi-sdk` entfernt es).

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
