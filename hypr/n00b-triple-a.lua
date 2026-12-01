-- n00b Modus: dreimal schnell «a» öffnet den Assistenten.
--
-- The «a» presses stay with the app (non-consuming), so typing is unaffected.
-- Only three plain «a» in a row, each within WINDOW_MS of the last, count; any
-- other key in between starts over, so words such as «Banane» never trigger it.
-- The three «a» are deleted again before the assistant opens.
-- Everything runs inside Hyprland's Lua: no process is started per keystroke.

local WINDOW_MS = 450
local COMMAND = "uwsm-app -- n00b-app assistant"

local count, generation = 0, 0

local function reset()
  count = 0
  generation = generation + 1
end

-- Down and up apart, as Omarchy's clipboard keys do, so no synthetic key stays stuck.
local function press_later(key, delay)
  hl.timer(function()
    hl.dispatch(hl.dsp.send_key_state({ mods = "", key = key, state = "down" }))
    hl.timer(function()
      hl.dispatch(hl.dsp.send_key_state({ mods = "", key = key, state = "up" }))
    end, { type = "oneshot", timeout = 30 })
  end, { type = "oneshot", timeout = delay })
end

local function on_a()
  count = count + 1
  generation = generation + 1
  local mine = generation

  if count >= 3 then
    reset()
    for i = 1, 3 do press_later("BackSpace", i * 60) end
    hl.timer(function() hl.exec_cmd(COMMAND) end, { type = "oneshot", timeout = 260 })
    return
  end

  hl.timer(function()
    if generation == mine then count = 0 end
  end, { type = "oneshot", timeout = WINDOW_MS })
end

local passthrough = { non_consuming = true, transparent = true }
hl.bind("a", on_a, passthrough)
-- For testing: hyprctl eval "n00b_triple_a()" three times.
n00b_triple_a = on_a

-- Any other typing key resets the count. ignore_mods also catches Shift+key.
local others = { "space", "Return", "BackSpace", "Tab", "period", "comma", "minus" }
for c in ("bcdefghijklmnopqrstuvwxyz0123456789"):gmatch(".") do others[#others + 1] = c end
local resetting = { non_consuming = true, transparent = true, ignore_mods = true }
for _, key in ipairs(others) do
  hl.bind(key, reset, resetting)
end
