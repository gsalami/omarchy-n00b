-- n00b Modus: nach dem Anmelden die zuletzt offenen Fenster wieder öffnen und
-- danach mitschreiben, welche Fenster wo offen sind (n00b-sitzung).
-- Läuft nur beim Start von Hyprland, nicht bei jedem Neuladen der Konfiguration;
-- n00b-sitzung prüft selbst, ob der Modus an ist.

local bin = (os.getenv("HOME") or "") .. "/.local/bin/n00b-sitzung"

hl.on("hyprland.start", function()
  hl.exec_cmd(bin .. " start")
end)
