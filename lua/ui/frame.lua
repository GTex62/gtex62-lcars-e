---@diagnostic disable: undefined-global
-- lua/ui/frame.lua
-- Draws a list of panel modules on one window, scaled by theme.scale. The
-- modules work in design pixels and centre themselves on theme.view_w/view_h.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-lcars-e")

local M = {}

-- names are files in lua/ui, drawn in order.
function M.new(names)
  local theme = dofile(SUITE_DIR .. "/theme/lcars-theme.lua")
  -- lua/ui/draw.lua reads the font corrections from here.
  LCARS_THEME = theme
  local modules = {}
  for i, name in ipairs(names) do
    modules[i] = dofile(SUITE_DIR .. "/lua/ui/" .. name .. ".lua")
  end

  return function(cr, w, h)
    local s = tonumber(theme.scale) or 1.0
    theme.view_w, theme.view_h = w / s, h / s
    cairo_save(cr)
    cairo_scale(cr, s, s)
    for _, module in ipairs(modules) do
      module.draw(cr, theme, theme.layout)
    end
    cairo_restore(cr)
  end
end

return M
