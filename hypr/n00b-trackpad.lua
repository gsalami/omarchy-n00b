-- n00b Modus: Trackpad ruhiger, damit der Handballen beim Tippen den Zeiger nicht verschiebt.
-- Gilt nur für das eingebaute MacBook-Trackpad (Asahi: «apple-mtp-multi-touch»);
-- andere Geräte bleiben unverändert. Die Handballen-Erkennung selbst steht in
-- trackpad/local-overrides.quirks (libinput, braucht root, siehe trackpad/setup.sh).

hl.device({
  name = "apple-mtp-multi-touch",
  -- Zeiger etwas träger (-1 bis 1, Standard 0): kleine, ungewollte Berührungen bewegen ihn weniger.
  sensitivity = -0.3,
})
