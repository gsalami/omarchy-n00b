-- n00b Modus: Fenster im Scratchpad («Ablage») schweben frei, mit Titelleiste.
--
-- Omarchy's floating mode leaves special workspaces alone, so a window moved to
-- the scratchpad stays tiled there and fills the whole screen with nothing to
-- grab. While the n00b mode is on, every window arriving there floats at a
-- comfortable size, centred, with the titlebar (− □ ×) and resizable edges.

local STATE = (os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/omarchy-n00b/on"
local SCRATCHPAD = "special:scratchpad"
local TITLEBAR_TAG = "omarchy-floating-workspace"

local function n00b_on()
  local file = io.open(STATE, "r")
  if file then
    file:close()
    return true
  end
  return false
end

local function on_scratchpad(window, workspace)
  local ws = workspace or window.workspace
  return ws and ws.name == SCRATCHPAD
end

local function float(window)
  if not window.floating then
    local monitor = window.monitor or {}
    local scale = monitor.scale or 1
    local width = math.floor((monitor.width or 1512) / scale)
    local height = math.floor((monitor.height or 982) / scale)
    hl.dispatch(hl.dsp.window.float({ action = "on", window = window }))
    hl.dispatch(hl.dsp.window.resize({
      x = math.min(1100, math.floor(width * 0.7)),
      y = math.min(760, math.floor(height * 0.75)),
      relative = false,
      window = window,
    }))
    hl.dispatch(hl.dsp.window.center({ window = window }))
  end
  hl.dispatch(hl.dsp.window.tag({ tag = "+" .. TITLEBAR_TAG, window = window }))
end

-- Omarchy's own handlers run on the same events and clear the titlebar tag on
-- special workspaces, so this runs a moment after them.
local function later(window, workspace)
  if not n00b_on() or not on_scratchpad(window, workspace) then
    return
  end
  local address = window.address
  hl.timer(function()
    for _, w in ipairs(hl.get_windows()) do
      if w.address == address and on_scratchpad(w) then
        float(w)
      end
    end
  end, { type = "oneshot", timeout = 80 })
end

hl.on("window.open", function(window) later(window) end)
hl.on("window.move_to_workspace", function(window, workspace) later(window, workspace) end)

-- Windows already there when the config loads (or when the mode is switched on).
function n00b_scratchpad_float_all()
  if not n00b_on() then
    return
  end
  for _, w in ipairs(hl.get_windows()) do
    if on_scratchpad(w) then
      float(w)
    end
  end
end

hl.timer(n00b_scratchpad_float_all, { type = "oneshot", timeout = 500 })

-- A button next to − □ × that puts the window into the Ablage, or takes it back out.
hl.timer(function()
  if not n00b_on() or not (hl.plugin and hl.plugin.hyprbars) then
    return
  end
  local colors = {}
  local theme = io.open((os.getenv("HOME")) .. "/.local/state/omarchy/current/theme/colors.toml", "r")
  if theme then
    for line in theme:lines() do
      local key, value = line:match('^%s*([%w_]+)%s*=%s*"(#%x+)"')
      if key then colors[key] = value end
    end
    theme:close()
  end
  local bar = colors.lighter_background or colors.selection or colors.background or "#333333"
  hl.plugin.hyprbars.add_button({
    bg_color = bar,
    fg_color = colors.foreground or "#ffffff",
    size = 20,
    icon = "⤓",
    action = os.getenv("HOME") .. "/.local/bin/n00b-ablage umschalten %WINDOW%",
  })
end, { type = "oneshot", timeout = 700 })
