---@diagnostic disable: undefined-global, lowercase-global
-- lua/widgets/lcars_main.lua
-- Draw entrypoint for the main window: the chassis and every panel.
-- Loaded by widgets/lcars-main.conky.conf.

require "cairo"

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
  or (HOME .. "/.config/conky/gtex62-lcars-e")

local draw

local function ensure_loaded()
  if draw ~= nil then return end
  draw = dofile(SUITE_DIR .. "/lua/ui/frame.lua").new({ "chassis", "ops_data", "calendar", "time_panel", "aviation_text",
      "vertical_meters", "weather", "station_model" })
end

function conky_draw_lcars()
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
