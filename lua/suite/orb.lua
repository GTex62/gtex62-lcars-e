-- lua/suite/orb.lua
-- Sun, Moon and planet positions for the globe's orbit ring, from core's `orb`
-- ephemeris. The Moon is placed by time between its rise and set; the others
-- use core's azimuth-based angle.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR") or (HOME .. "/.config/conky/gtex62-lcars-e")
local cache     = dofile(SUITE_DIR .. "/lua/suite/cache.lua")

local EPHEMERIS = "/shared/orb/home/ephemeris.vars"
local MAX_AGE = 3600

local M = {}

-- 0..180 degrees from rise to set, 180..360 from set to the next rise.
local function moon_theta(v, now)
  local rose, set = v.MOON_PREV_RISE_TS, v.MOON_PREV_SET_TS
  local next_rise, next_set = v.MOON_NEXT_RISE_TS, v.MOON_NEXT_SET_TS
  if not (rose and set and next_rise and next_set) then return v.MOON_THETA end
  local up = rose > set
  local from = up and rose or set
  local to = up and next_set or next_rise
  local p = math.max(0, math.min(1, (now - from) / math.max(1, to - from)))
  return (up and 0 or 180) + p * 180
end

local read_at, data = nil, {}

-- Numbers by key (SUN_THETA, MARS_THETA, ...), or {} when core has stopped.
function M.read()
  local now = os.time()
  if read_at and now - read_at < 5 then return data end
  read_at, data = now, {}
  local vars = {}
  for key, value in pairs(cache.vars(EPHEMERIS)) do vars[key] = tonumber(value) end
  if not vars.TS or now - vars.TS > MAX_AGE then return data end
  vars.MOON_THETA = moon_theta(vars, now)
  data = vars
  return data
end

return M
