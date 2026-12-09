-- lua/ui/draw.lua
-- Cairo text and colour helpers. Per-font size and baseline corrections come
-- from the theme's font_profiles; lua/ui/frame.lua publishes the loaded theme.
-- Sizes are in design pixels: the frame applies theme.scale to the whole canvas.

local M = {}

local function get_theme()
  return rawget(_G, "LCARS_THEME") or {}
end

local function font_profile_for(font_face)
  if type(font_face) ~= "string" then return nil end
  local family = font_face
  local colon = family:find(":")
  if colon then family = family:sub(1, colon - 1) end
  family = family:gsub("^%s+", ""):gsub("%s+$", "")
  local t = get_theme()
  local profiles = t.font_profiles
  if type(profiles) ~= "table" then return nil end
  return profiles[family]
end

local function font_y_offset(font_face)
  local profile = font_profile_for(font_face)
  local offset = profile and tonumber(profile.y_offset)
  if not offset or offset == 0 then return 0 end
  return offset
end

local function font_size_scale(font_face)
  local profile = font_profile_for(font_face)
  local s = profile and tonumber(profile.size_scale)
  if not s or s == 0 then return 1.0 end
  return s
end

local function font_scaled_size(font_face, font_size)
  local size = tonumber(font_size) or 0
  return size * font_size_scale(font_face)
end

local function set_rgba(cr, c, a)
  if type(c) == "table" then
    local r = c[1] or 1
    local g = c[2] or 1
    local b = c[3] or 1
    local alpha = (a ~= nil) and a or (c[4] or 1)
    cairo_set_source_rgba(cr, r, g, b, alpha)
    return
  end
  cairo_set_source_rgba(cr, 1, 1, 1, a or 1)
end


local function draw_text_center_mid(cr, x, y, txt, font_face, font_size, col, alpha)
  if txt == nil or txt == "" then return end
  y = y + font_y_offset(font_face)
  local size = font_scaled_size(font_face, font_size)
  set_rgba(cr, col, alpha)
  cairo_select_font_face(cr, font_face, CAIRO_FONT_SLANT_NORMAL, CAIRO_FONT_WEIGHT_NORMAL)
  cairo_set_font_size(cr, size)
  local ext = cairo_text_extents_t:create()
  cairo_text_extents(cr, txt, ext)
  cairo_move_to(cr, x - (ext.width / 2 + ext.x_bearing), y + (ext.height / 2))
  cairo_show_text(cr, txt)
end


local function draw_text_left(cr, x, y, txt, font_face, font_size, col, alpha)
  if txt == nil or txt == "" then return end
  y = y + font_y_offset(font_face)
  local size = font_scaled_size(font_face, font_size)
  set_rgba(cr, col, alpha)
  cairo_select_font_face(cr, font_face, CAIRO_FONT_SLANT_NORMAL, CAIRO_FONT_WEIGHT_NORMAL)
  cairo_set_font_size(cr, size)
  cairo_move_to(cr, x, y)
  cairo_show_text(cr, txt)
end

local function draw_text_right(cr, x, y, txt, font_face, font_size, col, alpha)
  if txt == nil or txt == "" then return end
  y = y + font_y_offset(font_face)
  local size = font_scaled_size(font_face, font_size)
  set_rgba(cr, col, alpha)
  cairo_select_font_face(cr, font_face, CAIRO_FONT_SLANT_NORMAL, CAIRO_FONT_WEIGHT_NORMAL)
  cairo_set_font_size(cr, size)
  local ext = cairo_text_extents_t:create()
  cairo_text_extents(cr, txt, ext)
  cairo_move_to(cr, x - (ext.width + ext.x_bearing), y)
  cairo_show_text(cr, txt)
end

local function draw_text_right_mid(cr, x, y, txt, font_face, font_size, col, alpha)
  if txt == nil or txt == "" then return end
  y = y + font_y_offset(font_face)
  local size = font_scaled_size(font_face, font_size)
  set_rgba(cr, col, alpha)
  cairo_select_font_face(cr, font_face, CAIRO_FONT_SLANT_NORMAL, CAIRO_FONT_WEIGHT_NORMAL)
  cairo_set_font_size(cr, size)
  local ext = cairo_text_extents_t:create()
  cairo_text_extents(cr, txt, ext)
  cairo_move_to(cr, x - (ext.width + ext.x_bearing), y + (ext.height / 2))
  cairo_show_text(cr, txt)
end

local function draw_text_block_left(cr, x, y, txt, font_face, font_size, col, alpha, line_gap)
  if txt == nil or txt == "" then return end
  local step = font_scaled_size(font_face, font_size) + (line_gap or 0)
  local i = 0
  for line in tostring(txt):gmatch("[^\r\n]+") do
    if line ~= "" then
      draw_text_left(cr, x, y + (i * step), line, font_face, font_size, col, alpha)
      i = i + 1
    end
  end
end

M.set_rgba = set_rgba
M.draw_text_center_mid = draw_text_center_mid
M.draw_text_left = draw_text_left
M.draw_text_right = draw_text_right
M.draw_text_right_mid = draw_text_right_mid
M.draw_text_block_left = draw_text_block_left

return M
