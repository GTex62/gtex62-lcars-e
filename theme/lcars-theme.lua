-- theme/lcars-theme.lua
-- Suite-wide settings: palette and mode, fonts, monitor, scale and the shared
-- tokens. Chassis geometry is in panels.lua, panel contents in
-- lcars-content.lua; both are attached to the table returned here.
-- Restart the suite (scripts/start-conky.sh) after editing a theme file.

local HOME             = os.getenv("HOME") or ""
local CORE_DIR         = os.getenv("GTEX62_CORE_DIR")
    or os.getenv("GTEX62_CONKY_ENGINE_DIR")
    or (HOME .. "/.config/conky/gtex62-core")
local SUITE_DIR        = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-lcars-e")

local catalog          = dofile(SUITE_DIR .. "/theme/lcars-palettes.lua")

----------------------------------------------------------------
-- Fonts
----------------------------------------------------------------
-- Detection is core's; which families this suite prefers and falls back to is
-- decided here. Without the core module every role uses its open fallback.
local ok, font_runtime = pcall(dofile, CORE_DIR .. "/lua/runtime/fonts.lua")

local function pick_font(preferred, fallback)
  if ok and type(font_runtime) == "table" then
    return font_runtime.pick_font(preferred, fallback)
  end
  return fallback
end

-- Commercial families, not redistributable; used only if installed.
local PRO_SQUARE_EXT = { "Eurostile LT Std Ext Two" }
local PRO_SQUARE_STD = { "Eurostile LT Std" }
local MICHROMA       = { "Michroma" }
local OCRA           = { "OCRA" }

local theme          = {}

----------------------------------------------------------------
-- Machine and launch choices
----------------------------------------------------------------
-- 0 = primary monitor, 1 = secondary. The repository ships 0.
theme.monitor_head   = 0

-- Size of the whole display. 1.0 is 2840 x 1280 pixels.
theme.scale          = 1.0

-- Set wan_ip to a placeholder before taking a screenshot to share, then back to "".
theme.screenshot     = { wan_ip = "" }

-- Text removed from the motherboard name so it fits the MBD box.
theme.board_strip    = { "-DELUXE II" }

local palette        = catalog.get_palette(
  os.getenv("CONKY_LCARS_PALETTE") or catalog.default_tone_palette,
  os.getenv("CONKY_LCARS_MODE") or catalog.default_tone_mode)
local tones          = palette.tones
local roles          = palette.roles

theme.palette        = palette
theme.tones          = tones
theme.roles          = roles
theme.semantic       = palette.semantic
theme.domain         = palette.domain

theme.fonts          = {
  title            = pick_font(PRO_SQUARE_EXT, "Orbitron Black"),
  title_b          = pick_font(PRO_SQUARE_EXT, "Roboto Condensed Black"),
  regular          = pick_font(PRO_SQUARE_STD, "Exo 2"),
  value            = pick_font(MICHROMA, "Michroma"),
  value_b          = pick_font(MICHROMA, "Michroma"),
  value_c          = pick_font(MICHROMA, "Michroma"),
  value_mono       = pick_font(MICHROMA, "Michroma"),
  subtle           = pick_font(MICHROMA, "Michroma"),
  accent           = pick_font(PRO_SQUARE_EXT, "Orbitron SemiBold"),
  accent_bold      = pick_font(PRO_SQUARE_EXT, "Orbitron Bold"),
  accent_black     = pick_font(PRO_SQUARE_EXT, "Orbitron Black"),
  accent_extrabold = pick_font(PRO_SQUARE_EXT, "Orbitron ExtraBold"),
  mono             = pick_font(OCRA, "Michroma"),
  wx_symbol        = "WX Symbols",
  astro_symbol     = "Astronomicon",
}

-- Size and baseline corrections for the fallback families.
-- y_offset is in pixels at scale 1.0.
theme.font_profiles  = {
  ["Michroma"]               = { y_offset = 0, size_scale = 1.00 },
  ["OCRA"]                   = { y_offset = 0, size_scale = 1.00 },
  ["Roboto Condensed Black"] = { y_offset = 0, size_scale = 1.10 },
  ["Exo 2"]                  = { y_offset = 0, size_scale = 1.10 },
  ["Exo 2 Light"]            = { y_offset = 0, size_scale = 1.10 },
  ["Orbitron SemiBold"]      = { y_offset = 0, size_scale = 1.10 },
  ["Orbitron Bold"]          = { y_offset = 0, size_scale = 1.10 },
  ["Orbitron Black"]         = { y_offset = 0, size_scale = 1.10 },
  ["Orbitron ExtraBold"]     = { y_offset = 0, size_scale = 1.10 },
}

----------------------------------------------------------------
-- Tokens, type scale and chassis colors
----------------------------------------------------------------
theme.tokens         = {
  radius_outer = 16,
  radius_large = 48,
  radius_panel = 32,
  radius_micro = 8,
  gap_hair = 4,
  gap_tight = 8,
  gap_standard = 16,
  gap_group = 24,
}

theme.type           = {
  group_title = 26,
  panel_title = 20,
  data = 14,
  label = 12,
  technical = 10,
}

theme.lcars_roles    = {
  bg_void = palette.chassis.void,
  white = palette.chassis.white,
  tone0 = tones.tone0,
  tone1 = tones.tone1,
  tone2 = tones.tone2,
  tone3 = tones.tone3,
  tone4 = tones.tone4,
  chassis_dark = tones.tone2,
  chassis_mid = tones.tone3,
  chassis_light = tones.tone4,
  text_primary = tones.tone4,
  text_secondary = tones.tone3,
  accent = tones.tone1 or palette.semantic.ramp,
  energy = roles.energy or tones.tone4,
}

theme.background     = { enabled = false }

----------------------------------------------------------------
-- Geometry and contents
----------------------------------------------------------------
local panels         = dofile(SUITE_DIR .. "/theme/panels.lua")
theme.lcars          = panels.lcars
theme.labels         = panels.labels

-- The panels are laid out in design pixels; lua/ui/frame.lua applies
-- theme.scale to the whole canvas.
theme.layout         = { scale_mode = "manual", scale = 1.0 }

dofile(SUITE_DIR .. "/theme/lcars-content.lua")(theme)

return theme
