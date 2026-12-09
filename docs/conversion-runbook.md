# Conversion Runbook: gtex62-lcars-e

Working record. Background: [phase0-audit.md](phase0-audit.md),
[phase1-decisions.md](phase1-decisions.md), and core's
[legacy-suite-conversion-guide.md](../../gtex62-core/docs/legacy-suite-conversion-guide.md).

## State (2026-12-08)

Every panel is ported, checked offscreen and launched on the real desktop (see below).

| # | Panel | View model | Core data | State |
| --- | --- | --- | --- | --- |
| 1 | Chassis frame and titles | — | — | Done; seen on desktop |
| 2 | SYSTEM meters and boxes | `metrics`, `github` | `system` | Done; seen on desktop |
| 3 | TIME and day strip | `clock`, `calendar` | `time`, `calendar` | Done; seen on desktop |
| 4 | NETWORK meters and boxes | `metrics` | `net`, `connectivity` | Done; seen on desktop |
| 5 | Central core | `pfsense` | `pfsense` | Done; seen on desktop |
| 6 | Weather and forecast | `weather` | `weather` | Done; seen on desktop |
| 7 | METAR and TAF | `aviation` | `aviation` | Done; seen on desktop |
| 8 | Station model | `aviation` | `aviation` | Done; seen on desktop |
| 9 | AMB, AQI, SLP | `weather`, `air`, `aviation` | `weather`, `air`, `aviation` | Done; seen on desktop |
| 10 | Atmos Array | `air` | `air` | Done; seen on desktop |
| 11 | Biome Array | `biome` | `solar`, shared pollen CSV | Done; seen on desktop |
| 12 | Globe window | `orb` | `orb` | Done; seen on desktop |

## Checks run

- **Chassis against legacy:** rendered alone, both suites give the same pixels except the central
  core's traffic markers (1779 pixels, all inside that housing). Panel 1, and the geometry of the
  rest of the frame.
- **Whole picture against legacy:** side by side at 2850 x 1290 with network, SSH and command
  calls blocked in the legacy copy. Panels 2 to 12 sit where legacy draws them. Their values
  differ because legacy's caches were stale, so they were compared by eye, not pixel by pixel.
- **Renders from a cache snapshot:** populated; default config with an empty cache; alt mode with
  `lcars_first_contact`; `theme.scale = 0.6`; rain as the current condition.
- **Logic:** METAR and TAF wrapping matched legacy's `awk` on five reports; pfSense disabled,
  online, stale, gate tripped, error and no cache; Moon position and stale ephemeris; stale
  system data.
- **Launch:** shell and Lua syntax; bootstrap into an empty config; `start-conky.sh` with stubbed
  `pkill`, `feh` and launcher (choices passed on, remembered, bad input refused);
  `gtex62-conkystart --dry-run` lists the suite as native.

## Desktop check

**2026-12-08:** the maintainer launched the suite (dark, `borg`). The core refresh loops, which
run only while the main window's Conky is alive, were updating the shared caches, including
`pfsense` `ifaces.json`. The screenshot shows every panel with data, the wallpaper through the
gaps and the globe above the main window. A render from the live caches raised no Lua errors.

CPU use after about five minutes (`ps`, share of one thread): main window 2%, globe window 60%.
Offscreen, one globe frame costs about 46 ms against 43–44 ms for the legacy globe, so the load
came across from legacy. The night and land dots are about 38 ms of it.

Changed afterwards in `lua/ui/globe.lua`: each dot layer is masked to the sphere once instead of
clipping every dot. Offscreen this takes the frame to about 34 ms, with differences only around
the globe's edge. On the desktop, `ps` then showed the globe window at 50% after about two and a
half minutes, and the maintainer saw no visible difference.

The globe turned once every 36 s, not the 360 s in `rotation.period_seconds`, here and in legacy:
`conky_config` is the config file's path, so `lua/ui/globe.lua` counted each update as one second.
Fixed after the final scan, keeping the 36 s turn (see below).

A relaunch over the running suite left only the two new Conky processes, with new launcher PID
files and the shared caches updating.

## Final compliance scan

Run 2026-12-08 against core's [suite-conversion-final-scan.md](../../gtex62-core/docs/suite-conversion-final-scan.md),
after the desktop launch and the globe masking change, by a session that did not write the code.
It replaces an earlier scan that the code's author ran offscreen before the launch. Unused code
was checked by function. Panel numbers as above. Nothing below is fixed yet.

| Panel | Core-sourced | Rendering clean | Geometry confirmed | Dead code clear | Verdict |
| --- | --- | --- | --- | --- | --- |
| 1 | n/a | No: `bg_void`, `white` | Yes, pixel compare | No: `trim` | Pass with notes |
| 2 | Partly: unmounted disk reads 0; `github` not declared | No: `bg_void` | By eye only | No | Gaps |
| 3 | Partly: calendar fallback is silent | Yes | By eye only | Yes | Gap |
| 4 | Yes; screenshot WAN IP is on | No: `bg_void` | By eye only | No | Gaps |
| 5 | Yes | No: `white` | Yes, pixel compare | Yes | Pass with notes |
| 6 | Yes | No: `bg_void` | By eye only | Yes | Geometry unconfirmed |
| 7 | Yes | Yes | By eye only | Yes | Geometry unconfirmed |
| 8 | Yes | Yes | By eye only | No | Geometry unconfirmed |
| 9 | Yes | No: `bg_void` | By eye only, three parts combined | No | Geometry unconfirmed |
| 10 | Yes; PM1 shows PM10, as in legacy | No: `bg_void` | By eye only | No | Pass with notes |
| 11 | Yes; pollen from the shared CSV, as accepted in core | Yes | By eye only | No | Geometry unconfirmed |
| 12 | Yes | Yes | By eye only | Yes | Pass with notes |

Passed without notes: both `conky.text` blocks are empty; the drawing code makes no shell, `execpi`
or `/proc` calls; pfSense shows `DISABLED` from the core.toml toggle; the palette catalog is the
suite's own; launch asks mode, then palette, then wallpaper from shared assets with `None`;
`gtex62-conkystart --dry-run` lists the suite as native; the installed binding matches core's
example. The globe masking change composites the same as the per-dot clip and adds no colors.

### Fixed since the scan

- **Globe spin** (2026-12-08). `lua/ui/globe.lua` reads `conky_info.update_interval` instead of
  `conky_config`, which is the config file's path. `rotation.period_seconds` is now 36, the
  speed it already turned at, so the globe looks the same and the setting now matches it.
  Changing the globe's `update_interval` no longer changes the spin speed.
- **`github` domain.** Left undeclared on purpose. It is a private, maintainer-only provider that
  users cannot run, so it stays out of `suite.toml` and the binding; for everyone else the clone
  line above the SYSTEM boxes is blank.
- **Unused code.** The four `lua/ui/draw.lua` helpers, the five local functions and the globe
  conf's `net_avg_samples` are gone. Both windows render offscreen through Conky without errors.
- **Screenshot WAN IP.** `theme.screenshot.wan_ip` is `""` again.
- **Unmounted disk.** `storage_percent` returns nothing when core gives the target a size of
  0, so the box shows `---` and no marker.
- **Fixed colors.** `bg_void` and `white` come from a `chassis` table in
  `theme/lcars-palettes.lua`, outside the tone ladder, so the voids stay black in every palette
  and in alt mode (checked: alt mode renders the voids at 0, 0, 0).
- **Calendar.** `lua/suite/calendar.lua` checks core's `status.json` (one hour). While it is
  stale, the season row reads `CALENDAR UNAVAILABLE` and there are no seasons, DST line or
  events. The fixed season dates and system-clock DST fallback are gone.
- **PM1.** Not a fault: the meter shows PM10 and is labelled `PM1` because the label has three
  characters. `lua/suite/air.lua` now says so.
- **Globe CPU.** Accepted as it is: the maintainer is content with the globe window at about
  50% of one thread.
- **Geometry.** Closed without a part-by-part measurement. Legacy was already one window with
  these panels, the drawing code and its position values were ported nearly line for line, and
  the chassis matches legacy pixel for pixel, which confirms the window size and centring. The
  maintainer checked the whole picture on the desktop and found it correct.

The code changes above were rendered offscreen through Conky against a copy of the caches with core's calendar
stopped and the NAS unmounted, and against the live caches.

### Open items

1. **Carried over.** The `earth_land_points.lua` follow-up in the decisions file. Numeric
   fallbacks such as `{ 1, 1, 1 }` remain in the ported drawing code and apply only if a theme
   role is missing; panel positions in the drawing code keep legacy's numeric defaults behind
   the theme values.
