# Phase 1 Decisions: gtex62-lcars-e

## Shape

- Two windows, as in legacy: `main` and `globe`. The globe conf sleeps one second so it maps
  after the main window and stacks above it.
- Drawing code is ported nearly line for line. Every data read moved into `lua/suite/`.
- Panels work in design pixels. `lua/ui/frame.lua` applies `theme.scale` to the whole canvas.
- The window is the picture's real size, 2872 x 1294, without `use_xft`. The environment
  housing reaches 16 px past the nominal 2840 and a title 7 px above the nominal 1280; the
  inflated legacy window hid this.
- Mode (dark or alt) and palette are chosen by `scripts/start-conky.sh`, as in tri-hud-e.

## Domains

| Domain | Profile | Used for |
| --- | --- | --- |
| `time` | local | Zone offset |
| `system` | local | CPU, GPU, memory, disks, host details |
| `network` | local | Needed by `net` |
| `net` | local | Interface, addresses, ping, VLAN, status |
| `connectivity` | default | Speed test only |
| `calendar` | local | Seasons and DST |
| `orb` | home | Sun, Moon, planets |
| `weather` | home | Current and forecast |
| `aviation` | home | METAR and TAF |
| `air` | home | AQI and pollutants |
| `solar` | home | Solar meters |
| `pfsense` | main_router | Central core lanes (`ifaces`) |

The clone total above the SYSTEM boxes comes from core's maintainer-only `github` cache and is
blank for everyone else. LIVE throughput uses `${downspeedf}` and `${upspeedf}` on core's
interface, the guide's stated exception.

## Intentional differences from legacy

| Item | Legacy | Now |
| --- | --- | --- |
| Missing or stale value | `000`, last value, or a stand-in (500 Mbps, 53°C) | `---`, no marker |
| Station model without data | Demo values (55, 013, 1/2, 25 kt) | `/`, no wind |
| Current weather symbol | Never drawn: `debug_glyph = ""` overrode it | Drawn |
| DST line | A DST date came out one day early | Correct day |
| pfSense off | Static markers, `ONLINE` or `OFFLINE` | `DISABLED`, no markers |
| pfSense offline | Static markers | No markers |
| Unmounted share | `000` | `---`, no marker |
| Calendar stopped | Fixed season dates and the system clock's DST changes | `CALENDAR UNAVAILABLE`; no seasons, DST line or events |
| Void and white colors | Set in the theme | Fixed chassis colors in the palette file, the same in every palette and mode |
| CPU temperature | `hwmon temp 1` | Core's CPU temperature |
| Pollen table | `pollen_mem_v1.csv` | Shared `pollen_mem_v2.csv` |
| Station, VLAN gateways, interface | Set in the suite | Set in core |
| Theme edits | Reloaded while running | Restart the suite |

The pfSense markers keep the legacy keys, response curve and smoothing. The Moon is still placed
by time between rise and set; the Sun and planets use core's azimuth-based angle.

## Left behind

Fetch scripts, `config/`, per-suite `fonts/`, `icons/` and `wallpapers/` (the wallpapers are all
in shared assets), `earth_land_110m.topojson` (a source file nothing loaded), the palette PDF
generator, and the unused code named in the audit.

## Follow-up

`data/earth_land_points.lua` stays in this repo because shared assets does not have it. It could
move to `gtex62-shared-assets/data/geo/` beside the coast rings.
