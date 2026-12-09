-- lua/suite/metrics.lua
-- Named values for the OPERATIONS panels. A meter or box in
-- theme/lcars-content.lua says `source = "<name>"`; get(name) returns the text
-- for it, or nil when core has no current value (the panel then shows a
-- placeholder, never a made-up zero).
--
-- Everything comes from core's caches except live throughput, which uses
-- Conky's own counters on the interface core names.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR") or (HOME .. "/.config/conky/gtex62-lcars-e")
local cache     = dofile(SUITE_DIR .. "/lua/suite/cache.lua")

-- Profiles match the suite binding (suites/lcars-e.toml).
local SYSTEM = "/shared/system/local/"
local NET    = "/shared/net/local/"
local SPEED  = "/shared/connectivity/default/current.json"

local M = {}

-- Set from the theme: text removed from the board name, and a WAN IP stand-in
-- for screenshots.
M.board_strip = {}
M.wan_ip_override = ""

----------------------------------------------------------------
-- One read of each file per second
----------------------------------------------------------------
local tick = { at = nil }

local function load()
  local now = os.time()
  if tick.at == now then return tick end
  tick = { at = now }
  if cache.fresh(SYSTEM .. "status.json", 20) then
    tick.system = cache.read(SYSTEM .. "current.json")
    tick.storage = cache.read(SYSTEM .. "storage.json")
  end
  if cache.fresh(NET .. "status.json", 20) then
    tick.net = cache.vars(NET .. "state.vars")
    tick.vlan = {}
    for line in (cache.read(NET .. "vlan.tsv") or ""):gmatch("[^\r\n]+") do
      local host, _, ms = line:match("^([^\t]+)\t([^\t]*)\t([^\t]*)")
      if host then tick.vlan[#tick.vlan + 1] = { host = host, ms = tonumber(ms) } end
    end
  end
  return tick
end

local function sys_object(key)
  return cache.object(load().system, key)
end

local function sys_number(object, key)
  return cache.number(sys_object(object), key)
end

local function net_var(key)
  local v = (load().net or {})[key]
  if v == nil or v == "" or v == "---" then return nil end
  return v
end

local function str(v)
  if v == nil then return nil end
  return tostring(v)
end

----------------------------------------------------------------
-- Hardware names, shortened to fit the LCARS blocks
----------------------------------------------------------------
local function cpu_short_name()
  local model = cache.string(sys_object("cpu"), "model")
  if not model then return nil end
  return model:match("i%d%-(%w+)")
      or model:match("Ryzen%s+%d%s+(%w+)")
      or model:match("Ultra%s+%d%s+(%w+)")
      or model:match("(%w+)%s+CPU")
end

local function gpu_short_name()
  local model = cache.string(sys_object("gpu"), "model")
  if not model then return nil end
  local out = model:upper()
  for _, word in ipairs({ "NVIDIA", "GEFORCE", "RTX", "GTX" }) do out = out:gsub(word, "") end
  out = out:gsub("%s+", "")
  return out ~= "" and out or nil
end

----------------------------------------------------------------
-- Named values
----------------------------------------------------------------
local getters = {
  cpu_short_name = cpu_short_name,
  gpu_short_name = gpu_short_name,

  cpu_percent = function() return str(sys_number("cpu", "usage_percent")) end,
  ram_percent = function() return str(sys_number("memory", "usage_percent")) end,
  gpu_percent = function() return str(sys_number("gpu", "usage_percent")) end,
  vram_percent = function()
    local memory = cache.object(sys_object("gpu"), "memory")
    local used, total = cache.number(memory, "used_mb"), cache.number(memory, "total_mb")
    if not used or not total or total <= 0 then return nil end
    return str(math.floor(used / total * 100 + 0.5))
  end,

  cpu_temp = function()
    local t = sys_number("cpu", "temperature_c")
    return t and string.format("%.0f°C", t) or nil
  end,

  os_codename = function() return cache.string(sys_object("os"), "codename") end,
  os_version = function() return cache.string(sys_object("os"), "version_id") end,
  kernel = function() return cache.string(sys_object("kernel"), "release") end,
  gpu_driver = function() return cache.string(sys_object("gpu"), "driver_version") end,
  gpu_power = function() return str(sys_number("gpu", "power_w")) end,
  board = function()
    local name = cache.string(sys_object("motherboard"), "name")
    if not name then return nil end
    for _, text in ipairs(M.board_strip) do
      local i, j = name:find(text, 1, true)
      if i then name = name:sub(1, i - 1) .. name:sub(j + 1) end
    end
    return name
  end,
  span_days = function()
    local born = cache.number(sys_object("os"), "root_birth_ts")
    if not born or born <= 0 then return nil end
    return string.format("SPAN %04d", math.max(0, (os.time() - born) // 86400))
  end,

  -- KiB/s, from Conky's counters on core's primary interface.
  net_down = function()
    local iface = net_var("IFACE")
    if not iface or type(conky_parse) ~= "function" then return nil end
    return conky_parse("${downspeedf " .. iface .. "}")
  end,
  net_up = function()
    local iface = net_var("IFACE")
    if not iface or type(conky_parse) ~= "function" then return nil end
    return conky_parse("${upspeedf " .. iface .. "}")
  end,

  ping_cf = function() return str(tonumber(net_var("CF_1111_MS"))) end,
  ping_google = function() return str(tonumber(net_var("GOOGLE_8888_MS"))) end,

  wan_ip = function()
    if M.wan_ip_override ~= "" then return M.wan_ip_override end
    return net_var("WAN_IP")
  end,
  wan_ip_label = function()
    return net_var("VPN_STATE") == "ON" and "VPN IP" or "WAN IP"
  end,
  lan_ip = function() return net_var("LAN_IP") end,
  dns = function() return net_var("DNS") end,
  subnet = function() return net_var("SUBNET") end,
  gateway = function() return net_var("GATEWAY") end,
  lan_status = function()
    local v = net_var("STATUS")
    return v and v:upper() or nil
  end,

  speedtest_down = function()
    local speed = cache.object(cache.read(SPEED), "speedtest")
    local down = cache.number(speed, "download_mbps")
    return down and down > 0 and str(down) or nil
  end,
}

-- "vlan_ms:<row>" and "vlan_label:<row>" follow core's VLAN gateway list; the
-- label is the third octet of the gateway address.
local function vlan_row(name)
  local field, index = name:match("^(vlan_%a+):(%d+)$")
  if not field then return nil end
  return field, (load().vlan or {})[tonumber(index)]
end

function M.get(name)
  local getter = getters[name]
  if getter then return getter() end
  local field, row = vlan_row(name)
  if not row then return nil end
  if field == "vlan_ms" then return str(row.ms) end
  return row.host:match("^%d+%.%d+%.(%d+)%.%d+$")
end

-- Percent used for a filesystem in core's storage list, or nil for an
-- unlisted path, a stopped provider or an unmounted share (core gives an
-- unmounted target a size of 0).
function M.storage_percent(path)
  local storage = load().storage
  local list = storage and storage:match('"filesystems"%s*:%s*(%b[])')
  for row in (list or ""):gmatch("%b{}") do
    if cache.string(row, "mount") == path then
      if (cache.number(row, "size_bytes") or 0) <= 0 then return nil end
      return cache.number(row, "use_percent")
    end
  end
  return nil
end

return M
