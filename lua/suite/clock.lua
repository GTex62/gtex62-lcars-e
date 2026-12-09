-- lua/suite/clock.lua
-- Local and UTC time. The zone offset comes from core's `time` cache, so every
-- suite shows the same local time; the seconds come from the system clock.
-- Without the cache the system's own zone is used.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR") or (HOME .. "/.config/conky/gtex62-lcars-e")
local cache     = dofile(SUITE_DIR .. "/lua/suite/cache.lua")

local M = {}

local read_at, offset_sec = nil, nil

local function offset()
  local now = os.time()
  if read_at == now then return offset_sec end
  read_at, offset_sec = now, nil
  if cache.fresh("/shared/time/local/status.json", 120) then
    local minutes = cache.number(cache.object(cache.read("/shared/time/local/current.json"), "local"), "offset_min")
    if minutes then offset_sec = minutes * 60 end
  end
  return offset_sec
end

-- os.date format in the local zone.
function M.local_text(format)
  local off = offset()
  if off then return os.date("!" .. format, os.time() + off) end
  return os.date(format)
end

function M.utc_text(format)
  return os.date("!" .. format)
end

function M.today()
  local y, m, d = M.local_text("%Y-%m-%d"):match("^(%d+)-(%d+)-(%d+)$")
  return { year = tonumber(y), month = tonumber(m), day = tonumber(d) }
end

return M
