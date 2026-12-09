-- lua/suite/biome.lua
-- The Biome Array: solar values from core's `solar` cache and the day's pollen
-- figures from the table in gtex62-shared-assets.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR") or (HOME .. "/.config/conky/gtex62-lcars-e")
local cache     = dofile(SUITE_DIR .. "/lua/suite/cache.lua")

local SHARED = os.getenv("GTEX62_SHARED_ASSETS") or os.getenv("GTEX62_CONKY_SHARED_ASSETS")
    or (SUITE_DIR .. "/../gtex62-shared-assets")
local SOLAR = "/shared/solar/home/"
local MAX_AGE = 7200

local M = {}

local function solar_values()
  local out = {}
  if not cache.fresh(SOLAR .. "status.json", MAX_AGE) then return out end
  local norm = cache.object(cache.read(SOLAR .. "current.json"), "norm")
  for i, key in ipairs({ "UV", "VI", "IR", "CL", "RAD" }) do
    local v = cache.number(norm, key)
    if v then out[i] = math.max(0, math.min(100, v * 100)) end
  end
  return out
end

local pollen = { key = nil, tree_grass = {}, weed_mold = {} }

-- `file` is a path or "" for the shared table (v2, then v1).
local function pollen_values(file)
  local doy = tonumber(os.date("%j"))
  local key = file .. ":" .. doy
  if pollen.key == key then return pollen end

  local paths = file ~= "" and { file } or {
    SHARED .. "/data/pollen/pollen_mem_v2.csv",
    SHARED .. "/data/pollen/pollen_mem_v1.csv",
  }
  for _, path in ipairs(paths) do
    local f = io.open(path, "r")
    if f then
      pollen = { key = key, tree_grass = {}, weed_mold = {} }
      for line in f:lines() do
        local d, tree, grass, weed, mold =
            line:match("^(%d+),(%-?[%d%.]+),(%-?[%d%.]+),(%-?[%d%.]+),(%-?[%d%.]+)")
        if tonumber(d) == doy then
          pollen.tree_grass = { tonumber(tree), tonumber(grass) }
          pollen.weed_mold = { tonumber(weed), tonumber(mold) }
          break
        end
      end
      f:close()
      break
    end
  end
  return pollen
end

local read_at, data = nil, nil

function M.read(pollen_file)
  local now = os.time()
  if read_at == now then return data end
  local p = pollen_values(pollen_file or "")
  read_at, data = now, { solar = solar_values(), tree_grass = p.tree_grass, weed_mold = p.weed_mold }
  return data
end

return M
