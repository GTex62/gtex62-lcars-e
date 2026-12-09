-- lua/suite/core_flag.lua
-- Says whether an opt-in core provider is switched on: true only if core.toml
-- has `<key> = true` under [<section>]. A missing file or key means off, the
-- same default the core launcher uses.

return function(section, key)
  local config = os.getenv("GTEX62_CONFIG_DIR") or os.getenv("GTEX62_CONKY_CONFIG_DIR")
    or (os.getenv("HOME") .. "/.config/gtex62-core")
  local f = io.open(config .. "/core.toml", "r")
  if not f then return false end
  local current, on = nil, false
  for line in f:lines() do
    line = line:gsub("#.*", "")
    current = line:match("^%s*%[([^%]]+)%]") or current
    if current == section and line:match("^%s*" .. key .. "%s*=%s*true%s*$") then on = true end
  end
  f:close()
  return on
end
