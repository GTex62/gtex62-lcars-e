-- lua/suite/calendar.lua
-- Season starts, DST dates and events from core's calendar events.json.
-- When core's calendar has stopped, available() is false and there are no
-- events; the drawing code then shows the calendar as unavailable.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR") or (HOME .. "/.config/conky/gtex62-lcars-e")
local cache     = dofile(SUITE_DIR .. "/lua/suite/cache.lua")

local DIR = "/shared/calendar/local/"
local RELOAD_SEC = 60
local MAX_AGE = 3600

-- Event names core uses, mapped to the keys the drawing code asks for.
local SEASONAL_KEYS = {
  ["Vernal Equinox"] = "SPRING_EQ_DATE",
  ["Summer Solstice"] = "SUMMER_SOL_DATE",
  ["Autumnal Equinox"] = "AUTUMN_EQ_DATE",
  ["Winter Solstice"] = "WINTER_SOL_DATE",
  ["DST Start"] = "DST_START_DATE",
  ["DST End"] = "DST_END_DATE",
}

local M = {}

local list, read_at, available = {}, nil, false

local function load()
  local now = os.time()
  if read_at and now - read_at < RELOAD_SEC then return end
  read_at = now
  available = cache.fresh(DIR .. "status.json", MAX_AGE)
  if not available then
    list = {}
    return
  end
  local fresh = {}
  local body = (cache.read(DIR .. "events.json") or ""):match('"events"%s*:%s*(%b[])')
  for row in (body or ""):gmatch("%b{}") do
    local date, name = cache.string(row, "date"), cache.string(row, "name")
    local y, m, d = (date or ""):match("^(%d+)-(%d+)-(%d+)$")
    if y and name then
      fresh[#fresh + 1] = { date = date, y = tonumber(y), m = tonumber(m), d = tonumber(d), name = name }
    end
  end
  -- Keep the last good list if the file is momentarily half read.
  if #fresh > 0 then list = fresh end
end

-- True while core's calendar is running and has events.
function M.available()
  load()
  return available and #list > 0
end

function M.events()
  load()
  return list
end

function M.seasonal(year)
  local out = {}
  for _, e in ipairs(M.events()) do
    local key = SEASONAL_KEYS[e.name]
    if key and e.y == year then out[key] = e.date end
  end
  return out
end

return M
