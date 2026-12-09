-- theme/lcars-layout.lua
-- Window geometry and monitor targeting for the two Conky processes. Both
-- windows are the same size and place, so the globe lands in its housing.
-- Positions inside the window are in panels.lua.
--
-- The panels are centred on the window, and the window is centred on the
-- monitor, so the picture sits where the legacy suite put it.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-lcars-e")

local theme = dofile(SUITE_DIR .. "/theme/lcars-theme.lua")
local s = tonumber(theme.scale) or 1.0

local function px(v)
  return math.floor(v * s + 0.5)
end

-- The environment housing reaches 16 px past the nominal width on the right,
-- and a panel title 7 px above the nominal height. Both sides grow by the same
-- amount so the centre stays put.
local OVERHANG_X, OVERHANG_Y = 16, 7

local lcars = theme.lcars
local frame = {
  width  = px(lcars.overall_width + 2 * OVERHANG_X),
  height = px(math.max(lcars.operations.height, lcars.environmental.height) + 2 * OVERHANG_Y),
}

local function window()
  return {
    frame         = frame,
    xinerama_head = theme.monitor_head,
    alignment     = "middle_middle",
    gap_x         = 0,
    gap_y         = 0,
  }
end

return { main = window(), globe = window() }
