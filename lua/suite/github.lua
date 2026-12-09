-- lua/suite/github.lua
-- Clone total for one repository, from core's maintainer-only `github` cache.
-- Nothing is shown when core has no total for it.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR") or (HOME .. "/.config/conky/gtex62-lcars-e")
local cache     = dofile(SUITE_DIR .. "/lua/suite/cache.lua")

local M = {}

local read_at, last = nil, ""

function M.total(repo)
  local now = os.time()
  if read_at and now - read_at < 60 then return last end
  read_at = now
  local slug = tostring(repo or ""):gsub("[^%w]", "_")
  last = (cache.read("/shared/github/default/" .. slug .. ".total") or ""):gsub("%s+", "")
  return last
end

return M
