-- n00b Modus: merkt sich jede Tastenbelegung, damit die Mac-Tasten (n00b-mac-keys.lua)
-- Omarchys Kürzel später verschieben statt löschen können.
--
-- Loaded from hyprland.lua before Omarchy's defaults. It wraps hl.bind and hl.unbind, keeps
-- each binding's dispatcher (Hyprland itself only reports "__lua <id>" for them), and changes
-- nothing else: every call still goes straight through to Hyprland.

if n00b_real_bind == nil then
  n00b_real_bind, n00b_real_unbind = hl.bind, hl.unbind
end
n00b_bind_registry = {}

local MOD_ALIASES = { CONTROL = "CTRL", MOD4 = "SUPER", WIN = "SUPER", META = "SUPER", LOGO = "SUPER", MOD1 = "ALT" }
local MODS = { SUPER = true, CTRL = true, ALT = true, SHIFT = true }

-- "SUPER + ctrl + F" and "CTRL+SUPER+f" are the same combination.
function n00b_keys_norm(keys)
  local mods, key, original = {}, "", ""
  for raw in tostring(keys):gmatch("[^+]+") do
    local part = raw:match("^%s*(.-)%s*$")
    local upper = MOD_ALIASES[part:upper()] or part:upper()
    if MODS[upper] then
      mods[#mods + 1] = upper
    elseif part ~= "" then
      key, original = part:lower(), part
    end
  end
  table.sort(mods)
  return table.concat(mods, "+") .. "|" .. key, mods, original
end

hl.bind = function(keys, dispatcher, opts)
  table.insert(n00b_bind_registry, { keys = keys, dispatcher = dispatcher, opts = opts, norm = n00b_keys_norm(keys) })
  return n00b_real_bind(keys, dispatcher, opts)
end

hl.unbind = function(keys)
  local norm = n00b_keys_norm(keys)
  for i = #n00b_bind_registry, 1, -1 do
    if n00b_bind_registry[i].norm == norm then
      table.remove(n00b_bind_registry, i)
    end
  end
  return n00b_real_unbind(keys)
end
