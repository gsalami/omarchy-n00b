# Bildschirm-Stream empfangen (für eine eigene Mac-App)

Der Linux-Computer sendet seinen Bildschirm mit `n00b-stream` (Dock: «Bildschirm senden»).
Diese Datei beschreibt alles, was eine Empfänger-App wissen muss. Man kann sie so wie sie ist
Claude auf dem Mac geben: «Bau mir eine macOS-App nach dieser Beschreibung».

## Finden
- Bonjour/mDNS-Dienst `_n00bstream._tcp`, Name z. B. «Bildschirm von omarchy-m3-gu», Port 8765.
  TXT-Einträge: `path=/stream`, `info=/info`, `format=mjpeg`.
- Ohne Bonjour: `http://<rechnername>.local:8765` oder `http://<IP>:8765`.

## Zugang
- Jede Anfrage braucht den Code als Parameter `k`, z. B. `?k=d861d3` (6 Zeichen, hexadezimal).
- Der Code steht in der Mitteilung auf dem Linux-Computer und ist bei jedem Start neu.
  Er wird absichtlich nicht über Bonjour verteilt: die App fragt einmal danach und merkt ihn sich,
  bis eine Anfrage mit `403` antwortet (dann neu fragen).
- Falscher oder fehlender Code: HTTP `403`.

## Endpunkte
| Pfad | Antwort |
|---|---|
| `GET /info?k=CODE` | JSON: `{"name", "format": "mjpeg", "stream", "frame", "fps": 15, "width": 2268, "viewers"}` |
| `GET /stream?k=CODE` | MJPEG: `Content-Type: multipart/x-mixed-replace; boundary=frame`. Jeder Teil: `--frame`, `Content-Type: image/jpeg`, `Content-Length: N`, Leerzeile, N Bytes JPEG |
| `GET /frame.jpg?k=CODE` | ein einzelnes aktuelles Bild (JPEG) |
| `GET /?k=CODE` | fertige Browser-Ansicht (Fallback, Vollbild mit Taste F oder Doppelklick) |

- Bild: 2268 Pixel breit (1,5 × die logische Breite), etwa 15 Bilder pro Sekunde, ca. 2 MB/s.
- Die Aufnahme läuft nur, solange mindestens ein `/stream` offen ist. Der Linux-Computer zeigt
  eine Mitteilung, sobald jemand zuschaut.
- Bricht die Verbindung ab (Stream gestoppt, WLAN), einfach alle 2 Sekunden neu verbinden.

## Was die Mac-App können sollte
- Quelle per Bonjour finden, Code einmal eingeben
- Bild im Fenster anzeigen, Seitenverhältnis behalten, schwarzer Rand; Vollbild per Knopf, Doppelklick, ⌘F
- Fenster mit klarem Titel («Bildschirm von …»), damit man es in Zoom, Teams, Slack, Meet als Fenster teilen kann
- Hinweis «Verbindung unterbrochen …» und automatisch neu verbinden
- Technik-Tipp: MJPEG mit `URLSession`-Datenstrom lesen und an `--frame`/`Content-Length` zerlegen,
  jedes JPEG als `NSImage`/`CGImage` in eine `CALayer` (contentsGravity `.resizeAspect`) setzen.
  Bonjour: `NWBrowser(for: .bonjour(type: "_n00bstream._tcp", domain: nil))`.
  App braucht in der Info.plist `NSLocalNetworkUsageDescription` und `NSBonjourServices` = `_n00bstream._tcp`,
  sowie Ausnahme für unverschlüsseltes HTTP im lokalen Netz (`NSAllowsLocalNetworking`).
