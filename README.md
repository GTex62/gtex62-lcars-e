# gtex62-lcars-e

`gtex62-lcars-e` is the core-native conversion of
[gtex62-lcars](https://github.com/GTex62/gtex62-lcars), built for the shared
[`gtex62-core`](https://github.com/GTex62/gtex62-core) engine model.

LCARS-E is a widescreen LCARS chassis with system and network telemetry, a
central core, weather, METAR and TAF text, a station model, air and biome meters
and a rotating Earth. The suite owns the visual language and panel composition.
The engine owns the runtime model, provider orchestration, normalized cache, and
shared setup.

**Status:** version 0.1.0. All panels are converted. See
[docs/conversion-runbook.md](docs/conversion-runbook.md).

## Table of Contents

- [Purpose](#purpose)
- [Screenshots / Design References](#screenshots--design-references)
- [Features](#features)
- [Requirements](#requirements)
- [Installation](#installation)
- [Quick Start](#quick-start)
- [Configuration](#configuration)
- [Runtime Model](#runtime-model)
- [Repository Layout](#repository-layout)
- [Panel Map](#panel-map)
- [Customization](#customization)
  - [Monitor and scale](#monitor-and-scale)
  - [Content and geometry](#content-and-geometry)
  - [Palette](#palette)
  - [Pollen](#pollen)
- [Troubleshooting](#troubleshooting)
- [License](#license)

## Purpose

The older gtex62 suites are self-contained: each suite carries its own config
examples, cache helpers, fonts, icons, provider scripts, and diagnostics.
LCARS-E uses the newer engine split:

- `gtex62-core` owns shared runtime behavior and machine-specific setup.
- `gtex62-shared-assets` owns reusable fonts, wallpapers, icons, and shared
  data assets.
- `gtex62-lcars-e` owns only LCARS-specific layout, drawing, suite view models,
  documentation, and Conky entrypoints.

General architecture, provider contracts, cache roots, and bootstrap behavior
are documented in [`gtex62-core`](https://github.com/GTex62/gtex62-core). This
README keeps the suite-level facts close at hand without copying the engine
manual.

## Screenshots / Design References

![gtex62-lcars-e in dark mode with the borg palette](screenshots/lcars-e-main-dark-borg.jpg)

*Dark mode with the `borg` palette.*

- [Station model](docs/WEATHER_STATION_MODEL.pdf)
- [METAR remarks](docs/METAR_AO2_RMK_REFERENCE.md)
- [Palette reference](docs/lcars-palette-reference.pdf)

## Features

- Widescreen LCARS chassis drawn with Cairo, plus a separate globe window.
- System and network telemetry, including storage and VLAN gateway rows.
- Central core with optional pfSense traffic markers.
- Weather, METAR and TAF text, and a station model.
- Air quality and biome meters, including pollen from a typical-year table.
- Rotating Earth with an orbit ring.
- Dark and alt modes with selectable palettes and shared wallpapers.
- Engine-driven cache model using shared provider outputs under
  `~/.cache/gtex62-core/`.

## Requirements

Base runtime:

- Conky with Lua + Cairo support, for example `conky-all`
- `bash`, `jq`, `curl`
- `python3` (3.11 or newer recommended; `jq` and `python3` are checked at launch)
- PyEphem (`python3-ephem`) for the core astronomy and calendar providers
- `lm-sensors` for CPU temperature where available
- `feh` if you want the launcher to apply shared wallpapers
- A screen at least 2872 pixels wide, or a smaller `theme.scale` (see
  [Monitor and scale](#monitor-and-scale))

Fonts:

- Install the shared fonts with the core font helper (see
  [Installation](#installation)). `fonts-symbola` and `fonts-urw-base35` supply
  the symbol and monospace faces.
- If you own Eurostile LT Std, the suite uses it automatically.

Optional data sources:

- OpenWeather API key for weather and forecast.
- AirNow API key for AQI.
- Aviation station identifiers for METAR/TAF output.
- SSH target for pfSense-backed network data.
- Ookla `speedtest` CLI when manually refreshing speedtest snapshots.
- `nvidia-smi` for NVIDIA GPU data.

Shared repositories expected next to this suite:

```text
~/.config/conky/
├── gtex62-core/
├── gtex62-lcars-e/
└── gtex62-shared-assets/
```

## Installation

Install system packages. Debian / Ubuntu / Mint example:

```bash
sudo apt update
sudo apt install -y conky-all jq curl python3 python3-ephem lm-sensors feh fonts-symbola fonts-urw-base35
sudo sensors-detect || true
```

Clone the engine, shared assets, and suite into the Conky config root:

```bash
mkdir -p ~/.config/conky
cd ~/.config/conky
git clone https://github.com/GTex62/gtex62-core.git
git clone https://github.com/GTex62/gtex62-shared-assets.git
git clone https://github.com/GTex62/gtex62-lcars-e.git
```

Install fonts from shared assets. Run it once after cloning:

```bash
bash ~/.config/conky/gtex62-core/scripts/install-fonts.sh
```

## Quick Start

Bootstrap the runtime config:

```bash
cd ~/.config/conky/gtex62-lcars-e
bash scripts/bootstrap-runtime.sh
```

Edit the main local config file:

```bash
$EDITOR ~/.config/gtex62-core/site.toml
```

Then launch LCARS-E:

```bash
bash ~/.config/conky/gtex62-lcars-e/scripts/start-conky.sh
```

The launcher stops any running main suite (SitRep and Doctor keep running), asks
for mode (dark or alt), palette and wallpaper, and then delegates to:

```text
~/.config/conky/gtex62-core/bin/gtex62-core-launch --suite lcars-e
```

It starts a main window and a globe window. Missing runtime config is created on
the first run.

## Configuration

Most local setup belongs in one file:

```text
~/.config/gtex62-core/site.toml
```

Use it for:

- API keys
- home latitude, longitude, and timezone
- primary network interface
- VLAN labels and hosts
- speedtest baseline/fallback tier
- aviation stations
- pfSense SSH target and interface names

Domain profile files still exist under:

```text
~/.config/gtex62-core/profiles/
```

Those profiles are for domain-specific overrides. A normal install should not
require editing a pile of suite-local files.

Runtime suite binding lives at:

```text
~/.config/gtex62-core/suites/lcars-e.toml
```

The central core's traffic markers are optional and need a pfSense router. Set
`ifaces = true` under `[providers.pfsense]` in
`~/.config/gtex62-core/core.toml`; otherwise the plates read `DISABLED`. Lanes
and scales are under `live_pfsense` in `theme/lcars-content.lua`.

## Runtime Model

Standard engine roots:

```text
config  ~/.config/gtex62-core/
data    ~/.local/share/gtex62-core/
cache   ~/.cache/gtex62-core/
assets  ~/.config/conky/gtex62-shared-assets/
```

Compatibility environment variables are still exported for older helpers, but
new code should prefer:

- `GTEX62_CONFIG_DIR`
- `GTEX62_CACHE_DIR`
- `GTEX62_CORE_DIR`
- `GTEX62_SHARED_ASSETS`
- `GTEX62_SUITE_ID`

See the core README and docs for provider schemas and cache contracts:

- [gtex62-core README](https://github.com/GTex62/gtex62-core#readme)
- [Core Architecture](https://github.com/GTex62/gtex62-core/blob/main/docs/architecture.md)

## Repository Layout

```text
gtex62-lcars-e/
├── suite.toml      # suite identity, entrypoints, shared asset roots
├── README.md
├── data/           # land points for the globe
├── docs/           # conversion notes and references
├── lua/
│   ├── suite/      # LCARS-derived view models over engine cache
│   ├── ui/         # chassis and panel drawing
│   └── widgets/    # Conky Lua entrypoints
├── screenshots/
├── scripts/        # launch and bootstrap helpers only
├── theme/          # layout, panels, content, palettes, and visual theme
└── widgets/        # Conky config entrypoints
```

## Panel Map

`Operations`
: system and network telemetry, including the `CNTN` disk rows and VLAN rows.

`Central Core`
: the core display, with optional pfSense traffic markers.

`Environmental`
: weather, METAR and TAF text, station model, and air and biome meters.

`Globe`
: rotating Earth and orbit ring, drawn in its own window over the environment
  housing.

`---` (or `/` on the station model) means core has no current value.

- **Disks:** the `CNTN` rows follow core's storage list (`/`, swap,
  `/mnt/NAS_Data`, `/boot/efi` and the WD Black path). A row whose path core does
  not list reads `---`.
- **VLAN rows:** the first five gateways in core's `net` profile; each label is
  the third octet of its address.

## Customization

Start with these files:

- [theme/lcars-theme.lua](theme/lcars-theme.lua): monitor, scale, fonts, and
  screenshot overrides.
- [theme/lcars-content.lua](theme/lcars-content.lua): what the panels show.
- [theme/panels.lua](theme/panels.lua): chassis geometry.
- [theme/lcars-palettes.lua](theme/lcars-palettes.lua): palettes.
- [widgets/lcars-main.conky.conf](widgets/lcars-main.conky.conf) and
  [widgets/lcars-globe.conky.conf](widgets/lcars-globe.conky.conf): Conky
  windows.

Restart the suite after editing a theme file.

### Monitor and scale

- **Monitor:** `theme.monitor_head` in `theme/lcars-theme.lua` (`0` primary, `1`
  secondary).
- **Size:** `theme.scale` in the same file. At `1.0` the picture is about
  2856 x 1287 pixels.

### Content and geometry

- **Motherboard name:** `theme.board_strip` removes text that does not fit the
  `MBD` box.
- **What the panels show:** `theme/lcars-content.lua`. Chassis geometry is in
  `theme/panels.lua`.
- **Screenshots:** before sharing one, set `theme.screenshot.wan_ip` to a
  placeholder and restart, then set it back to `""`. It masks the WAN address
  only; the LAN addresses, town and weather station still show.

### Palette

The launcher asks for mode and palette and remembers the last choice. Palettes
are defined in [theme/lcars-palettes.lua](theme/lcars-palettes.lua); see the
[printed reference](docs/lcars-palette-reference.pdf).

Data customization belongs in `~/.config/gtex62-core/site.toml` unless the
change is truly suite-specific.

### Pollen

The `FLORA` and `SPORE` meters show a typical year, not live readings: the table
has one row per day, and the meters show today's. The bundled tables, in
`gtex62-shared-assets/data/pollen/`, are Memphis-area reference data. For
somewhere else, make a CSV with the columns `doy,tree,grass,weed,mold` (days 1 to
365, values 0 to 100) and set `biome.pollen_file` in `theme/lcars-content.lua` to
its full path.

## Troubleshooting

Create any missing runtime config from core (existing files are kept):

```bash
bash scripts/bootstrap-runtime.sh
```

Check provider outputs:

```bash
find ~/.cache/gtex62-core/shared -maxdepth 3 -type f | sort
```

If a panel reads `---`, check the matching core provider cache first. LCARS-E
panels render derived views from engine cache; they should not need suite-local
copies of provider data.

## License

MIT. See [LICENSE](LICENSE).
