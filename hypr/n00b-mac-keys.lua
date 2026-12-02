-- n00b Modus: Tastenkürzel wie am Mac. ⌘ ist die Super-Taste.
--
-- ⌘ + Buchstabe geht als Ctrl + Buchstabe an die App (im Terminal Ctrl+Shift), dazu die
-- Mac-Fensterkürzel (⌘Q, ⌘Tab, ⌘H, ⌃⌘F, ⇧⌘3/4 …) und Textnavigation (⌘←, ⌥← …).
-- Omarchy-Kürzel, die dabei im Weg sind, gehen nicht verloren: sie bekommen ⌃⌥ dazu
-- (⌘F → ⌃⌥⌘F), ist das schon belegt ⌃⌥⇧; Arbeitsflächen wie am Mac auf ⌃1…9.
--
-- Only active while the n00b mode is on (omarchy-n00b reloads Hyprland when it switches).
-- Needs n00b-keys-registry.lua, loaded before Omarchy's defaults, for Omarchy's dispatchers.

local STATE = (os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/omarchy-n00b/on"

local function n00b_on()
  local file = io.open(STATE, "r")
  if file then
    file:close()
    return true
  end
  return false
end

if not n00b_on() or not n00b_bind_registry or not n00b_real_bind then
  return
end

local bind, unbind = n00b_real_bind, n00b_real_unbind

-- sending keys ---------------------------------------------------------------

-- Like Omarchy's universal clipboard keys: explicit mods to the focused surface, down and up
-- apart so no synthetic key stays stuck, and the physically held ⌘ does not leak into it.
local function press(mods, key)
  hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "down" }))
  hl.timer(function()
    hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "up" }))
  end, { timeout = 40, type = "oneshot" })
end

local function in_terminal()
  local window = hl.get_active_window()
  for _, tag in ipairs(window and window.tags or {}) do
    if tag:gsub("%*$", "") == "terminal" then
      return true
    end
  end
  return false
end

-- ⌘X → Ctrl+X, in a terminal Ctrl+Shift+X (plain Ctrl+letters are shell controls there).
local function app_key(key, extra)
  return function()
    local mods = "CTRL" .. (extra and (" " .. extra) or "")
    if in_terminal() and not (extra or ""):find("SHIFT") then
      mods = mods .. " SHIFT"
    end
    press(mods, key)
  end
end

local function send(mods, key)
  return function() press(mods, key) end
end

-- several keys one after the other (⌘⌫: select to line start, delete)
local function sequence(steps)
  return function()
    for i, step in ipairs(steps) do
      hl.timer(function() press(step[1], step[2]) end, { timeout = 1 + (i - 1) * 90, type = "oneshot" })
    end
  end
end

-- Omarchy's own dispatcher for a combination, as the registry recorded it.
local function omarchy(keys)
  local norm = n00b_keys_norm(keys)
  for _, entry in ipairs(n00b_bind_registry) do
    if entry.norm == norm and not (entry.opts and entry.opts.release) then
      return entry.dispatcher
    end
  end
  return nil
end

local function quit_app()
  local active = hl.get_active_window()
  if not active then
    return
  end
  for _, window in ipairs(hl.get_windows()) do
    if window.class == active.class then
      hl.dispatch(hl.dsp.window.close({ window = "address:" .. window.address }))
    end
  end
end

-- ⌘Tab / ⌘< like the Mac: while ⌘ stays down, every Tab (or <) steps further through a
-- list taken at the first press, most recently used first. Letting go of ⌘ ends it, so a
-- quick ⌘Tab always goes back to the previous app. A timeout ends it too, should the
-- release ever get lost.
local switch = nil -- { kind, targets = { addresses }, index, last }

local function by_recent(a, b)
  return (a.focus_history_id or 1e9) < (b.focus_history_id or 1e9)
end

local function switch_targets(kind)
  local windows = {}
  for _, window in ipairs(hl.get_windows()) do
    if window.mapped ~= false and window.workspace and not tostring(window.workspace.name or ""):match("^special") then
      windows[#windows + 1] = window
    end
  end
  table.sort(windows, by_recent)

  local targets = {}
  if kind == "app" then
    -- one entry per app: its most recently used window
    local seen = {}
    for _, window in ipairs(windows) do
      if not seen[window.class] then
        seen[window.class] = true
        targets[#targets + 1] = window.address
      end
    end
  else
    local active = hl.get_active_window()
    for _, window in ipairs(windows) do
      if active and window.class == active.class then
        targets[#targets + 1] = window.address
      end
    end
  end
  return targets
end

local function switcher(kind, forward)
  return function()
    local now = os.time()
    if not switch or switch.kind ~= kind or now - switch.last > 3 then
      switch = { kind = kind, targets = switch_targets(kind), index = 1 }
    end
    switch.last = now
    local count = #switch.targets
    if count < 2 then
      return
    end
    switch.index = (switch.index - 1 + (forward and 1 or -1)) % count + 1
    local address = switch.targets[switch.index]
    hl.dispatch(hl.dsp.focus({ window = "address:" .. address }))
    hl.dispatch(hl.dsp.window.bring_to_top())
  end
end

local function end_switch()
  switch = nil
end

-- the Mac table ----------------------------------------------------------------

local mac = {}
local function add(keys, description, dispatcher)
  if dispatcher then
    mac[#mac + 1] = { keys = keys, description = "Mac: " .. description, dispatcher = dispatcher }
  end
end

-- ⌘ + letter → the app's own Ctrl shortcut (copy, paste, save, find, new tab, print …).
-- Left out on purpose: H (hide), M (minimize), Q (quit) are window keys below.
for letter in ("ABCDEFGIJKLNOPRSTUVWXYZ"):gmatch(".") do
  add("SUPER + " .. letter, "⌘" .. letter, app_key(letter))
end
-- ⇧⌘ combinations every app knows; the other ⇧⌘ letters keep Omarchy's app launchers.
add("SUPER + SHIFT + Z", "Wiederholen (⇧⌘Z)", app_key("Z", "SHIFT"))
add("SUPER + SHIFT + T", "Geschlossenen Tab öffnen (⇧⌘T)", app_key("T", "SHIFT"))
add("SUPER + SHIFT + N", "Neues privates Fenster / Ordner (⇧⌘N)", app_key("N", "SHIFT"))
add("SUPER + SHIFT + G", "Rückwärts suchen (⇧⌘G)", app_key("G", "SHIFT"))

-- ⌘1…⌘9, ⌘0 → tabs; ⌘- / ⌘+ zoom (on the Swiss keyboard + is ⇧1)
for i = 0, 9 do
  local digit = tostring((i + 1) % 10)
  add("SUPER + code:" .. (10 + i), "⌘" .. digit .. " (Tab " .. digit .. ")", app_key(digit))
end
-- Zoom over the keypad keys: Hyprland has no key named "plus", and Ctrl+Shift+minus is no zoom in
-- terminals. Ctrl+KP_Add / Ctrl+KP_Subtract zoom in browsers, GTK apps and foot alike.
add("SUPER + minus", "Verkleinern (⌘-)", send("CTRL", "KP_Subtract"))
add("SUPER + SHIFT + code:10", "Vergrössern (⌘+)", send("CTRL", "KP_Add"))
add("SUPER + comma", "Einstellungen der App (⌘,)", app_key("comma"))

-- windows and apps
add("SUPER + Q", "App beenden (⌘Q)", quit_app)
add("SUPER + H", "Fenster ausblenden (⌘H)", omarchy("SUPER + M"))
add("SUPER + TAB", "Nächste App (⌘Tab)", switcher("app", true))
add("SUPER + SHIFT + TAB", "Vorherige App (⇧⌘Tab)", switcher("app", false))
-- code:49 is the key left of Y on the Swiss Mac keyboard (< and >)
add("SUPER + code:49", "Nächstes Fenster der App (⌘<)", switcher("window", true))
add("SUPER + SHIFT + code:49", "Vorheriges Fenster der App (⇧⌘<)", switcher("window", false))
-- ⌃S: the Ablage (scratchpad) with one easy chord. Free, since ⌘S is «save» here: it reaches
-- apps as a sent Ctrl+S, which goes to the window directly and does not hit this bind.
add("CTRL + S", "Ablage ein- und ausblenden (⌃S)", hl.dsp.workspace.toggle_special("scratchpad"))
add("SUPER + CTRL + F", "Vollbild (⌃⌘F)", omarchy("SUPER + F"))
add("SUPER + CTRL + Q", "Bildschirm sperren (⌃⌘Q)", omarchy("SUPER + CTRL + L"))
add("SUPER + ALT + ESCAPE", "Programm sofort beenden: Fenster anklicken (⌥⌘Esc)", hl.dsp.exec_cmd("hyprctl kill"))
add("SUPER + CTRL + SPACE", "Emojis (⌃⌘Leertaste)", hl.dsp.exec_cmd("omarchy-shell shell toggle omarchy.emojis"))
add("SUPER + SHIFT + code:12", "Bildschirmfoto ganz (⇧⌘3)", hl.dsp.exec_cmd("omarchy-capture-screenshot fullscreen"))
add("SUPER + SHIFT + code:13", "Bildschirmfoto Bereich (⇧⌘4)", hl.dsp.exec_cmd("omarchy-capture-screenshot region"))
add("SUPER + SHIFT + code:14", "Aufnahme-Menü (⇧⌘5)", omarchy("SUPER + CTRL + C"))
add("CTRL + LEFT", "Arbeitsfläche links (⌃←)", omarchy("SUPER + SHIFT + TAB"))
add("CTRL + RIGHT", "Arbeitsfläche rechts (⌃→)", omarchy("SUPER + TAB"))

-- text navigation
add("SUPER + LEFT", "Zeilenanfang (⌘←)", send("", "Home"))
add("SUPER + RIGHT", "Zeilenende (⌘→)", send("", "End"))
add("SUPER + UP", "Textanfang (⌘↑)", send("CTRL", "Home"))
add("SUPER + DOWN", "Textende (⌘↓)", send("CTRL", "End"))
add("SUPER + SHIFT + LEFT", "Bis Zeilenanfang markieren (⇧⌘←)", send("SHIFT", "Home"))
add("SUPER + SHIFT + RIGHT", "Bis Zeilenende markieren (⇧⌘→)", send("SHIFT", "End"))
add("SUPER + SHIFT + UP", "Bis Textanfang markieren (⇧⌘↑)", send("CTRL SHIFT", "Home"))
add("SUPER + SHIFT + DOWN", "Bis Textende markieren (⇧⌘↓)", send("CTRL SHIFT", "End"))
add("ALT + LEFT", "Wort zurück (⌥←)", send("CTRL", "Left"))
add("ALT + RIGHT", "Wort vor (⌥→)", send("CTRL", "Right"))
add("ALT + SHIFT + LEFT", "Wort zurück markieren (⇧⌥←)", send("CTRL SHIFT", "Left"))
add("ALT + SHIFT + RIGHT", "Wort vor markieren (⇧⌥→)", send("CTRL SHIFT", "Right"))
add("ALT + BACKSPACE", "Wort löschen (⌥⌫)", send("CTRL", "BackSpace"))
add("SUPER + BACKSPACE", "Bis Zeilenanfang löschen (⌘⌫)", sequence({ { "SHIFT", "Home" }, { "", "BackSpace" } }))

-- moving Omarchy's shortcuts out of the way -------------------------------------

local taken = {}
for _, entry in ipairs(mac) do
  entry.norm = n00b_keys_norm(entry.keys)
  taken[entry.norm] = true
end

-- Which Omarchy combinations a Mac key sits on. Digits move as a whole row, so
-- «window to workspace N» stays on one modifier for every N.
local displaced, displaced_order = {}, {}
local function displace(norm)
  if not displaced[norm] then
    displaced[norm] = {}
    displaced_order[#displaced_order + 1] = norm
  end
end
for _, entry in ipairs(n00b_bind_registry) do
  if taken[entry.norm] then
    displace(entry.norm)
    local mods, code = entry.norm:match("^(.-)|code:(%d+)$")
    if code and tonumber(code) >= 10 and tonumber(code) <= 19 then
      for c = 10, 19 do
        displace(mods .. "|code:" .. c)
      end
    end
  end
end

local occupied = {}
for _, entry in ipairs(n00b_bind_registry) do
  if displaced[entry.norm] then
    table.insert(displaced[entry.norm], entry)
  else
    occupied[entry.norm] = true
  end
end
for norm in pairs(taken) do
  occupied[norm] = true
end

local function keys_from(mods, key)
  local parts = {}
  for _, m in ipairs(mods) do parts[#parts + 1] = m end
  parts[#parts + 1] = key
  return table.concat(parts, " + ")
end

-- Omarchy keys the Mac keys already cover one to one: dropped, not moved.
local SAME = { ["SUPER|a"] = true, ["SUPER|c"] = true, ["SUPER|v"] = true, ["SUPER|x"] = true }

-- Where a moved key has a Mac home of its own: workspaces on ⌃1…9 like Spaces,
-- «window to workspace» on ⌃⇧1…9.
local function mac_home(norm, key)
  if norm:match("^SUPER|code:1%d$") then
    return "CTRL + " .. key
  elseif norm:match("^SHIFT%+SUPER|code:1%d$") then
    return "CTRL + SHIFT + " .. key
  end
  return nil
end

n00b_moved_keys = {}
for _, norm in ipairs(displaced_order) do
  local entries = displaced[norm]
  if #entries > 0 and SAME[norm] then
    unbind(entries[1].keys)
  elseif #entries > 0 then
    local _n, mods, key = n00b_keys_norm(entries[1].keys)
    local base = {}
    for _, m in ipairs(mods) do base[m] = true end
    local target
    local home = mac_home(norm, key)
    if home and not occupied[n00b_keys_norm(home)] then
      target = home
      occupied[n00b_keys_norm(home)] = true
    end
    for _, extra in ipairs(target and {} or { { "CTRL", "ALT" }, { "CTRL", "ALT", "SHIFT" }, { "CTRL" } }) do
      local set, list = {}, {}
      for m in pairs(base) do set[m] = true end
      for _, m in ipairs(extra) do set[m] = true end
      for _, m in ipairs({ "SUPER", "CTRL", "ALT", "SHIFT" }) do
        if set[m] then list[#list + 1] = m end
      end
      local candidate = keys_from(list, key)
      local cnorm = n00b_keys_norm(candidate)
      if not occupied[cnorm] then
        target = candidate
        occupied[cnorm] = true
        break
      end
    end
    unbind(entries[1].keys)
    if target then
      for _, entry in ipairs(entries) do
        local opts = {}
        for k, v in pairs(entry.opts or {}) do opts[k] = v end
        bind(target, entry.dispatcher, opts)
      end
      n00b_moved_keys[#n00b_moved_keys + 1] = { from = entries[1].keys, to = target,
        description = entries[1].opts and entries[1].opts.description or "" }
    end
  end
end

-- the Mac keys themselves, last so nothing above shadows them
for _, entry in ipairs(mac) do
  -- Combinations no Omarchy key used (⌘H, ⌥←, …) may still have a bind from elsewhere.
  if not displaced[entry.norm] then
    unbind(entry.keys)
  end
  bind(entry.keys, entry.dispatcher, { description = entry.description })
end

-- Letting go of ⌘ ends a ⌘Tab / ⌘< round. Transparent, non-consuming and ignoring
-- modifiers, like Omarchy's bind_hold, so the key itself still reaches everything else.
for _, key in ipairs({ "SUPER_L", "SUPER_R" }) do
  bind(key, end_switch, { release = true, transparent = true, non_consuming = true, ignore_mods = true })
end
