---@diagnostic disable: undefined-global, lowercase-global
-- lua/widgets/lcars_globe.lua
-- Draw entrypoint for the globe window, which refreshes ten times a second.
-- Loaded by widgets/lcars-globe.conky.conf.

require "cairo"

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
  or (HOME .. "/.config/conky/gtex62-lcars-e")

local draw

local function ensure_loaded()
  if draw ~= nil then return end
  draw = dofile(SUITE_DIR .. "/lua/ui/frame.lua").new({ "globe" })
end

function conky_draw_lcars_globe()
  if conky_window == nil then return end
  ensure_loaded()

  local w = conky_window.width
  local h = conky_window.height
  local surface = cairo_xlib_surface_create(
    conky_window.display, conky_window.drawable, conky_window.visual, w, h)
  local cr = cairo_create(surface)

  draw(cr, w, h)

  cairo_destroy(cr)
  cairo_surface_destroy(surface)
end
