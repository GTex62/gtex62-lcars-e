-- lua/suite/pfsense.lua
-- Interface rates for the central core's lanes, from core's `pfsense`
-- ifaces.json. Core does the SSH, the gate and the rate arithmetic.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR") or (HOME .. "/.config/conky/gtex62-lcars-e")
local cache     = dofile(SUITE_DIR .. "/lua/suite/cache.lua")
local core_flag = dofile(SUITE_DIR .. "/lua/suite/core_flag.lua")

local IFACES = "/shared/pfsense/main_router/ifaces.json"
local MAX_AGE = 15

local M = {}

local read_at, current = nil, nil
local enabled, enabled_at = false, nil
local smooth = { stamp = nil, down = {}, up = {} }

local function is_enabled(now)
  if not enabled_at or now - enabled_at >= 30 then
    enabled, enabled_at = core_flag("providers.pfsense", "ifaces"), now
  end
  return enabled
end

-- status is "online", "offline" or "disabled".
local function load()
  local now = os.time()
  if read_at == now then return current end
  read_at = now
  if not is_enabled(now) then
    current = { status = "disabled" }
    return current
  end
  local json = cache.read(IFACES)
  -- A momentarily unreadable file keeps the last reading.
  if not json and current and current.json then return current end
  local stamp = cache.epoch(cache.string(json, "generated_at"))
  local gate = cache.object(json, "ssh_gate")
  local ok = cache.string(json, "state") == "ok"
      and not (gate and gate:match('"tripped"%s*:%s*true'))
      and stamp ~= nil and now - stamp <= MAX_AGE
  current = { status = ok and "online" or "offline", json = json }
  return current
end

function M.status()
  return load().status
end

local function response(mbps, cap, pf, key)
  if cap <= 0 then return 0 end
  local floor = tonumber((pf.floors_mbps or {})[key]) or 0
  local norm = math.max(0, math.min(1, math.max(0, mbps - floor) / cap))
  local mode = tostring(pf.scale_mode or "linear"):lower()
  if mode == "sqrt" then
    local gamma = tonumber(pf.scale_sqrt_gamma) or 0.35
    if gamma <= 0 then gamma = 0.35 end
    norm = norm ^ gamma
  elseif mode == "log" then
    local base = tonumber(pf.scale_log_base) or 4.0
    local min_norm = tonumber(pf.scale_log_min_norm) or 0.0008
    if base < 1.001 then base = 4.0 end
    if norm > 0 and norm < min_norm then norm = min_norm end
    norm = math.log(1 + (base - 1) * norm) / math.log(base)
  end
  return math.max(tonumber(pf.clamp_min_pct) or 0, math.min(tonumber(pf.clamp_max_pct) or 1, norm))
end

-- One entry per configured lane that has a rate: { key, down, up } as 0..1.
-- Smoothing is applied after the response curve and steps once per new reading.
function M.lanes(pf)
  local data = load()
  if data.status ~= "online" then return {} end
  local interfaces = cache.object(data.json, "interfaces")
  local stamp = cache.string(data.json, "generated_at")
  local alpha = math.max(0, math.min(1, tonumber(pf.smoothing_alpha) or 0.35))
  local step = stamp ~= smooth.stamp
  smooth.stamp = stamp

  local out = {}
  for i, key in ipairs(pf.keys or {}) do
    local iface = cache.object(interfaces, key)
    local down = cache.number(iface, "rate_ibytes_per_sec")
    local up = cache.number(iface, "rate_obytes_per_sec")
    -- A null rate (first reading, counter wrap) does not move the filter.
    if step and down and up then
      local cap_in = tonumber((pf.link_mbps_in or {})[key]) or 1000
      local cap_out = tonumber((pf.link_mbps_out or {})[key]) or 1000
      local d = response(down * 8 / 1e6, cap_in, pf, key)
      local u = response(up * 8 / 1e6, cap_out, pf, key)
      smooth.down[key] = smooth.down[key] and (alpha * d + (1 - alpha) * smooth.down[key]) or d
      smooth.up[key] = smooth.up[key] and (alpha * u + (1 - alpha) * smooth.up[key]) or u
    end
    if smooth.down[key] then
      out[#out + 1] = { lane = i, key = key, down = smooth.down[key], up = smooth.up[key] }
    end
  end
  return out
end

return M
