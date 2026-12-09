-- lua/suite/weather.lua
-- Current conditions and the daily forecast from core's `weather` cache. When
-- the provider has stopped, both come back empty.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR") or (HOME .. "/.config/conky/gtex62-lcars-e")
local cache     = dofile(SUITE_DIR .. "/lua/suite/cache.lua")
local clock     = dofile(SUITE_DIR .. "/lua/suite/clock.lua")

local DIR = "/shared/weather/home/"
local MAX_AGE = 3600

local M = {}

local tick = { at = nil }

local function load()
  local now = os.time()
  if tick.at == now then return tick end
  tick = { at = now, current = {}, forecast = {} }
  if not cache.fresh(DIR .. "status.json", MAX_AGE) then return tick end

  local current = cache.read(DIR .. "current.json")
  tick.current = {
    temp = cache.number(current, "temp_f"),
    humidity = cache.number(current, "humidity_pct"),
    clouds = cache.number(current, "cloud_percent"),
    wx_code = cache.number(current, "wx_code"),
    city = cache.string(cache.object(current, "location"), "name"),
  }

  -- D0_NAME, D0_HI, ... counted from today.
  local today = clock.local_text("%Y-%m-%d")
  local days = (cache.read(DIR .. "forecast_daily.json") or ""):match('"days"%s*:%s*(%b[])')
  local i = 0
  for day in (days or ""):gmatch("%b{}") do
    local date = cache.string(day, "date")
    if date and date >= today then
      local prefix = "D" .. i .. "_"
      local high = cache.number(day, "high_f")
      -- Today's high is never below the temperature right now.
      if i == 0 and date == today and high and tick.current.temp then
        high = math.max(high, tick.current.temp)
      end
      tick.forecast[prefix .. "NAME"] = cache.string(day, "day_name")
      tick.forecast[prefix .. "DATE"] = date:sub(6, 7) .. "." .. date:sub(9, 10)
      tick.forecast[prefix .. "HI"] = high
      tick.forecast[prefix .. "LO"] = cache.number(day, "low_f")
      tick.forecast[prefix .. "CLOUD"] = cache.number(day, "cloud_percent")
      tick.forecast[prefix .. "WXID"] = cache.number(day, "wx_code")
      i = i + 1
    end
  end
  return tick
end

function M.current() return load().current end

function M.forecast() return load().forecast end

return M
