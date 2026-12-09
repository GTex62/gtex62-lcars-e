-- lua/suite/air.lua
-- Air quality from core's `air` cache, in the shape the Atmos meters use.
-- core's `selected` already prefers AirNow over OpenWeather where it can.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR") or (HOME .. "/.config/conky/gtex62-lcars-e")
local cache     = dofile(SUITE_DIR .. "/lua/suite/cache.lua")

local DIR = "/shared/air/home/"
local MAX_AGE = 7200

local M = {}

local read_at, data = nil, {}

function M.read()
  local now = os.time()
  if read_at == now then return data end
  read_at, data = now, {}
  if not cache.fresh(DIR .. "status.json", MAX_AGE) then return data end

  local json = cache.read(DIR .. "current.json")
  local owm = cache.object(json, "openweather")
  local airnow = cache.object(json, "airnow")
  local selected = cache.object(json, "selected")
  local values = cache.object(airnow, "values")
  local airnow_valid = airnow ~= nil and airnow:match('"valid"%s*:%s*true') ~= nil

  local from_airnow = {}
  for _, key in ipairs({ "pm2_5", "pm10", "o3", "no2", "so2", "co", "nh3" }) do
    from_airnow[key] = airnow_valid and cache.number(values, key) ~= nil
  end

  data = {
    aqi = cache.number(owm, "aqi"),
    -- The meter labelled "PM1" shows PM10: its label has room for three characters.
    pm1 = cache.number(selected, "pm10"),
    pm10 = cache.number(selected, "pm10"),
    pm25 = cache.number(selected, "pm2_5"),
    o3 = cache.number(selected, "o3"),
    no2 = cache.number(selected, "no2"),
    co = cache.number(selected, "co"),
    so2 = cache.number(selected, "so2"),
    nh3 = cache.number(selected, "nh3"),
    airnow_aqi = airnow_valid and cache.number(airnow, "aqi") or nil,
    airnow_aqi_ts = cache.number(airnow, "aqi_ts"),
    airnow_selected = from_airnow,
  }
  return data
end

return M
