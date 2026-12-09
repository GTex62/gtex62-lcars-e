# Phase 0 Audit: gtex62-lcars

Audited 2026-12-08 against legacy commit `d39f63c`. Decisions taken from it are in
[phase1-decisions.md](phase1-decisions.md).

## Windows

| Conf | Interval | Draws |
| --- | --- | --- |
| `widgets/lcars.conky.conf` | 1.0 s | Chassis and every panel |
| `widgets/lcars-globe.conky.conf` | 0.1 s | Earth and orbit ring, over the environment housing |

Both are `middle_middle`, gap 0, with `use_xft`, so Conky enlarged them by the font DPI.
The picture is centred in the window. All drawing was already Cairo. `conky.text` in the main
conf ran three fetch scripts with `execi`.

## Lua

| Legacy module | Draws or does | Data source |
| --- | --- | --- |
| `ui/chassis.lua` | Frame, titles, central core | pfSense cache over SSH |
| `widgets/system_meters.lua` | SYSTEM and NETWORK readouts | Conky built-ins, `execi nvidia-smi`, `ping`, shell scripts |
| `widgets/time_panel.lua` | Time and date | `tztime`, `config/owm.vars` |
| `widgets/calendar_linear.lua` | Day strip, seasons, DST | `seasonal.vars` |
| `widgets/env_weather.lua` | Current and forecast | OpenWeather cache, `jq` per field |
| `widgets/env_aviation.lua` | METAR and TAF text | `metar_ob.sh`, `taf_wrap.sh` from the draw hook |
| `widgets/env_vertical_meters.lua` | AMB, AQI, SLP, Atmos, Biome | OpenWeather, AirNow, solar caches, pollen CSV |
| `widgets/env_station_model.lua` | Station model | `metar_ob.sh` |
| `widgets/env_globe.lua` | Globe and orbit bodies | `sky.vars`, coast and land tables |
| `lib/theme-core.lua` | Tone palettes, dark/light, fonts | — |
| `lib/util.lua` | Draw helpers, theme reload, WAN IP, clone total | — |
| `lib/pfsense.lua`, `air_quality.lua`, `biome_data.lua` | Readers and fetch triggers | — |
| `lib/nexus_csv.lua` | Nothing referenced it | — |

`ui/chassis.lua` also held an unused second copy of the OPERATIONS meter code.

## Values hardcoded to one machine

CPU model, GPU fallback name, motherboard suffix, network interface, five VLAN gateway
addresses, speedtest server, weather station, time zone fallback, disk mount points.

## Outside the suite

`conky-github-traffic.timer` (user unit) runs `gtex62-lcars/scripts/github_traffic_fetch.sh`
every 12 hours. The legacy directory therefore has to stay in place while that timer is enabled.
Core's `gtex62-github-traffic.timer` reads the same repository list, and on 2026-12-08 the two
caches held the same history.
