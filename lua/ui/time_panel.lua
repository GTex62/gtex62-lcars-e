-- lua/ui/time_panel.lua
-- Local and UTC time, date and year.

local HOME = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR") or (HOME .. "/.config/conky/gtex62-lcars-e")
local util = dofile(SUITE_DIR .. "/lua/ui/draw.lua")
local clock = dofile(SUITE_DIR .. "/lua/suite/clock.lua")

local M = {}

local draw_text_left = util.draw_text_left

local function scale_for(layout, w, h)
  if layout then
    local mode = layout.scale_mode
    if mode == "manual" then
      return tonumber(layout.scale) or 1.0
    end
  end
  local bw = (layout and layout.base_width) or 3840
  local bh = (layout and layout.base_height) or 2160
  return math.min(w / bw, h / bh)
end

local function px(v, s)
  return (tonumber(v) or 0) * s
end

local function resolve_rect(base_x, base_y, cfg, s, parent)
  local x = cfg.x or 0
  local y = cfg.y or 0
  local w = cfg.width or 0
  local h = cfg.height or 0

  if parent then
    local inset_left = tonumber(cfg.inset_left)
    local inset_right = tonumber(cfg.inset_right)
    local inset_top = tonumber(cfg.inset_top)
    local inset_bottom = tonumber(cfg.inset_bottom)

    if inset_left ~= nil then x = parent.x + inset_left end
    if inset_top ~= nil then y = parent.y + inset_top end

    if inset_left ~= nil and inset_right ~= nil then
      w = parent.width - inset_left - inset_right
    elseif inset_right ~= nil and tonumber(cfg.width) ~= nil then
      x = parent.x + parent.width - inset_right - w
    elseif cfg.center_x then
      x = parent.x + ((parent.width - w) / 2)
    end

    if inset_top ~= nil and inset_bottom ~= nil then
      h = parent.height - inset_top - inset_bottom
    elseif inset_bottom ~= nil and tonumber(cfg.height) ~= nil then
      y = parent.y + parent.height - inset_bottom - h
    elseif cfg.center_y then
      y = parent.y + ((parent.height - h) / 2)
    end
  end

  return base_x + px(x, s), base_y + px(y, s), px(w, s), px(h, s)
end

local function resolve_font(theme, font_value, fallback)
  if type(font_value) == "string" then
    return (theme.fonts and theme.fonts[font_value]) or font_value or fallback
  end
  return fallback
end

function M.draw(cr, theme, layout)
  if conky_window == nil then return end

  local time_cfg = ((theme.data or {}).time or {})
  if time_cfg.enabled == false then return end

  local w, h = theme.view_w, theme.view_h
  local s = scale_for(layout, w, h)
  local cx = w / 2
  local cy = h / 2

  local lcars = theme.lcars or {}
  local ops = lcars.operations or {}
  local core = lcars.core or {}
  local total_w = px(lcars.overall_width or 2840, s)
  local gap = px(lcars.gap or 32, s)
  local ops_w = px(ops.width or 912, s)
  local core_w = px(core.width or 472, s)
  local left_x = cx - (total_w / 2)
  local ops_y = cy - (px(ops.height or 1280, s) / 2)
  local _core_x = left_x + ops_w + gap
  local _right_x = _core_x + core_w + gap

  local shell_void = ops.shell_void or {}
  local shell_void_x, shell_void_y = resolve_rect(left_x, ops_y, shell_void, s, { x = 0, y = 0, width = ops.width, height = ops.height })
  local shell_parent = {
    x = (shell_void_x - left_x) / s,
    y = (shell_void_y - ops_y) / s,
    width = shell_void.width or 0,
    height = shell_void.height or 0,
  }

  local section = ((ops.sections or {}).time or {})
  local sx, sy = resolve_rect(left_x, ops_y, section, s, shell_parent)
  local void_cfg = section.void or {}
  local vx, vy = resolve_rect(left_x, ops_y, void_cfg, s, {
    x = (sx - left_x) / s,
    y = (sy - ops_y) / s,
    width = section.width or 0,
    height = section.height or 0,
  })

  local roles = theme.lcars_roles or {}
  local type_scale = theme.type or {}
  local local_cfg = time_cfg.local_time or {}
  local utc_cfg = time_cfg.utc_time or {}
  local day_date_cfg = time_cfg.day_date or {}
  local year_cfg = time_cfg.year or {}

  local local_text = clock.local_text(local_cfg.format or "%H:%M")
  local utc_text = (utc_cfg.prefix or "UTC ") .. clock.utc_text(utc_cfg.format or "%H:%M")
  local day_date_text = clock.local_text(day_date_cfg.format or "%m/%d")
  local year_text = clock.local_text(year_cfg.format or "%Y")

  local local_x = vx + px(local_cfg.x or 0, s)
  local local_y = vy + px(local_cfg.y or 0, s)
  local utc_x = vx + px(utc_cfg.x or 0, s)
  local utc_y = vy + px(utc_cfg.y or 0, s)
  local day_date_x = vx + px(day_date_cfg.x or 0, s)
  local day_date_y = vy + px(day_date_cfg.y or 0, s)
  local year_x = vx + px(year_cfg.x or 0, s)
  local year_y = vy + px(year_cfg.y or 0, s)

  draw_text_left(
    cr,
    local_x,
    local_y,
    local_text,
    resolve_font(theme, local_cfg.font, theme.fonts.title_b),
    tonumber(local_cfg.size) or type_scale[local_cfg.type or "group_title"] or type_scale.group_title or 30,
    roles[local_cfg.role or "tone0"] or roles.tone0 or roles.chassis_dark,
    1.0
  )

  draw_text_left(
    cr,
    utc_x,
    utc_y,
    utc_text,
    resolve_font(theme, utc_cfg.font, theme.fonts.title_b),
    tonumber(utc_cfg.size) or type_scale[utc_cfg.type or "panel_title"] or type_scale.panel_title or 20,
    roles[utc_cfg.role or "tone0"] or roles.tone0 or roles.chassis_dark,
    1.0
  )

  draw_text_left(
    cr,
    day_date_x,
    day_date_y,
    day_date_text,
    resolve_font(theme, day_date_cfg.font, theme.fonts.title_b),
    tonumber(day_date_cfg.size) or type_scale[day_date_cfg.type or "data"] or type_scale.data or 14,
    roles[day_date_cfg.role or "tone0"] or roles.tone0 or roles.chassis_dark,
    1.0
  )

  draw_text_left(
    cr,
    year_x,
    year_y,
    year_text,
    resolve_font(theme, year_cfg.font, theme.fonts.title_b),
    tonumber(year_cfg.size) or type_scale[year_cfg.type or "data"] or type_scale.data or 14,
    roles[year_cfg.role or "tone0"] or roles.tone0 or roles.chassis_dark,
    1.0
  )
end

return M
