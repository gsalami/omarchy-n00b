-- n00b Modus: Trackpad ruhiger, damit der Handballen beim Tippen den Zeiger nicht verschiebt.
-- Gilt nur für das eingebaute MacBook-Trackpad (Asahi: «apple-mtp-multi-touch»);
-- andere Geräte bleiben unverändert. Die Handballen-Erkennung selbst steht in
-- trackpad/local-overrides.quirks (libinput, braucht root, siehe trackpad/setup.sh).

hl.device({
  name = "apple-mtp-multi-touch",
  -- Zeiger etwas träger (-1 bis 1, Standard 0): kleine, ungewollte Berührungen bewegen ihn weniger.
  sensitivity = -0.3,
})

-- Tasten ruhiger: eine etwas zu lange gedrückte Taste schreibt den Buchstaben nicht doppelt.
-- Wiederholen erst nach 0,8 s, dann 12 pro Sekunde (Omarchy: 0,25 s, 40 pro Sekunde).
hl.config({
  input = {
    repeat_delay = 800,
    repeat_rate = 12,
  },
})
