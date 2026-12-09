-- lua/suite/aviation.lua
-- Raw METAR and TAF from core's `aviation` cache, and the line wrapping for the
-- text boxes. The station is set in the core aviation profile.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR") or (HOME .. "/.config/conky/gtex62-lcars-e")
local cache     = dofile(SUITE_DIR .. "/lua/suite/cache.lua")

local DIR = "/shared/aviation/home/"
local MAX_AGE = 3600

local M = {}

local tick = { at = nil }

-- A JSON string value with its escapes turned back into characters.
local function text_value(json, key)
  local v = cache.string(json, key)
  if not v then return nil end
  return (v:gsub("\\n", "\n"):gsub("\\r", ""):gsub("\\t", " "):gsub("\\/", "/"))
end

local function load()
  local now = os.time()
  if tick.at == now then return tick end
  tick = { at = now }
  if not cache.fresh(DIR .. "status.json", MAX_AGE) then return tick end
  local json = cache.read(DIR .. "current.json")
  tick.metar = text_value(json, "metar_raw")
  tick.taf = text_value(json, "taf_raw")
  tick.station_metar = text_value(json, "station_model_raw")
  tick.station = cache.string(cache.object(json, "stations"), "station_model")
  return tick
end

-- One line, without the leading report type.
local function observation(raw)
  local s = (raw or ""):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
  s = s:gsub("^METAR ", ""):gsub("^SPECI ", "")
  return s
end

function M.metar() return observation(load().metar) end

function M.station_metar() return observation(load().station_metar or load().metar) end

function M.station() return load().station end

-- Break at the last space inside `col` characters.
local function wrap(s, col, out)
  while #s > col do
    local split
    for i = col, 2, -1 do
      if s:sub(i, i) == " " then
        split = i
        break
      end
    end
    split = split or col
    out[#out + 1] = s:sub(1, split - 1)
    s = s:sub(split + 1):gsub("^%s+", "")
  end
  if s ~= "" then out[#out + 1] = s end
end

-- METAR lines, with the remarks starting on a new line.
function M.metar_lines(col)
  local s, out = M.metar(), {}
  if s == "" then return out end
  local rmk = s:find(" RMK ", 1, true)
  if rmk then
    wrap(s:sub(1, rmk - 1), col, out)
    wrap(s:sub(rmk + 1), col, out)
  else
    wrap(s, col, out)
  end
  return out
end

-- TAF lines, one change group per line, cut at max_lines.
function M.taf_lines(col, max_lines)
  local raw, out = (load().taf or ""):gsub("\r", ""), {}
  raw = raw:gsub("\n%s*=.*$", "")
  local s = raw:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
  if s == "" then return out end
  s = s:gsub("^.*%f[%w]TAF%s+", "TAF ")
  s = s:gsub(" (FM%d%d%d%d%d%d)", "\n%1")
  s = s:gsub(" (TEMPO)", "\n%1"):gsub(" (PROB%d%d)", "\n%1"):gsub(" (BECMG)", "\n%1")
  for group in s:gmatch("[^\n]+") do
    wrap(group, col, out)
  end
  while #out > max_lines do table.remove(out) end
  return out
end

return M
