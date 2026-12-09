-- lua/suite/cache.lua
-- Readers for core's cache files. Plain file reads and pattern matches, so the
-- draw tick never waits on a process.

local HOME = os.getenv("HOME") or ""

local M = {}

M.root = os.getenv("GTEX62_CACHE_DIR") or os.getenv("GTEX62_CONKY_CACHE_DIR")
    or (HOME .. "/.cache/gtex62-core")

function M.read(path)
  local f = io.open(M.root .. path, "r")
  if not f then return nil end
  local s = f:read("*a")
  f:close()
  return s
end

-- KEY=value files, as a table of strings.
function M.vars(path)
  local out = {}
  for line in (M.read(path) or ""):gmatch("[^\r\n]+") do
    local key, value = line:match("^%s*([%w_]+)%s*=%s*(.-)%s*$")
    if key then out[key] = value end
  end
  return out
end

-- JSON by key name. Narrow to the enclosing object first where a name repeats.
function M.object(json, key)
  return json and json:match('"' .. key .. '"%s*:%s*(%b{})')
end

-- A non-empty string value, else nil.
function M.string(json, key)
  local v = json and json:match('"' .. key .. '"%s*:%s*"([^"]*)"')
  if v == "" then return nil end
  return v
end

function M.number(json, key)
  return json and tonumber(json:match('"' .. key .. '"%s*:%s*(-?[%d%.eE+-]+)'))
end

-- Seconds since the epoch for an ISO time ending in "Z".
function M.epoch(iso)
  local y, mo, d, h, mi, s = (iso or ""):match("^(%d+)-(%d+)-(%d+)T(%d+):(%d+):(%d+)")
  if not y then return nil end
  y, mo = tonumber(y), tonumber(mo)
  if mo <= 2 then y = y - 1 end
  local era = y // 400
  local yoe = y - era * 400
  local doy = (153 * (mo + (mo > 2 and -3 or 9)) + 2) // 5 + tonumber(d) - 1
  local doe = yoe * 365 + yoe // 4 - yoe // 100 + doy
  local days = era * 146097 + doe - 719468
  return days * 86400 + tonumber(h) * 3600 + tonumber(mi) * 60 + tonumber(s)
end

-- True if the provider behind a status.json is working: not disabled or in
-- error, and run within max_age seconds.
function M.fresh(status_path, max_age)
  local status = M.read(status_path)
  local state = M.string(status, "state")
  if not state or state == "disabled" or state == "error" then return false end
  local stamp = M.epoch(M.string(status, "generated_at"))
  return stamp ~= nil and os.time() - stamp <= max_age
end

return M
