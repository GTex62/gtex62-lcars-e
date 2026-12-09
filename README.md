# gtex62-lcars-e

The core-native conversion of [gtex62-lcars](https://github.com/GTex62/gtex62-lcars): a
widescreen LCARS chassis with system and network telemetry, a central core, weather, METAR and
TAF text, a station model, air and biome meters and a rotating Earth. It is drawn with Cairo,
and its data comes from [gtex62-core](https://github.com/GTex62/gtex62-core).

![lcars-e in dark mode with the borg palette](screenshots/lcars-e-main-dark-borg.jpg)

**Status:** version 0.1.0. All panels are converted. See
[docs/conversion-runbook.md](docs/conversion-runbook.md).

## Requirements

- [gtex62-core](https://github.com/GTex62/gtex62-core) and
  [gtex62-shared-assets](https://github.com/GTex62/gtex62-shared-assets), cloned into
  `~/.config/conky/` beside this repo
- Conky with Lua and Cairo support (`conky-all` on Debian, Ubuntu and Mint)
- `jq` and `python3`
- `feh` to set a wallpaper at launch (optional)
- Fonts: run `~/.config/conky/gtex62-core/scripts/install-fonts.sh`. If you own Eurostile LT Std,
  the suite uses it automatically.
- A screen at least 2872 pixels wide, or a smaller `theme.scale` (see Settings)

## Launch

```bash
scripts/start-conky.sh
```

It stops any running main suite (SitRep and Doctor keep running), asks for mode (dark or alt),
palette and wallpaper, then starts this one: a main window and a globe window. Missing runtime
config is created on the first run. Your location, API keys, weather station and network
settings go in `~/.config/gtex62-core/`.

## Settings

Restart the suite after editing a theme file.

- **Monitor:** `theme.monitor_head` in `theme/lcars-theme.lua` (`0` primary, `1` secondary).
- **Size:** `theme.scale` in the same file. At `1.0` the picture is about 2856 x 1287 pixels.
- **Motherboard name:** `theme.board_strip` removes text that does not fit the `MBD` box.
- **What the panels show:** `theme/lcars-content.lua`. Chassis geometry is in `theme/panels.lua`
  and the palettes are in `theme/lcars-palettes.lua`
  ([printed reference](docs/lcars-palette-reference.pdf)).
- **Disks:** the `CNTN` rows follow core's storage list (`/`, swap, `/mnt/NAS_Data`,
  `/boot/efi` and the WD Black path). A row whose path core does not list reads `---`.
- **VLAN rows:** the first five gateways in core's `net` profile; each label is the third octet
  of its address.
- **Central core:** the traffic markers are optional, for a pfSense router. Set `ifaces = true`
  under `[providers.pfsense]` in `~/.config/gtex62-core/core.toml`; otherwise the plates read
  `DISABLED`. Lanes and scales are under `live_pfsense` in `theme/lcars-content.lua`.
- **Screenshots:** before sharing one, set `theme.screenshot.wan_ip` to a placeholder and restart,
  then set it back to `""`. It masks the WAN address only; the LAN addresses, town and weather
  station still show.

`---` (or `/` on the station model) means core has no current value.

## Pollen

The `FLORA` and `SPORE` meters show a typical year, not live readings: the table has one row per
day, and the meters show today's. The bundled tables, in `gtex62-shared-assets/data/pollen/`, are
Memphis-area reference data. For somewhere else, make a CSV with the columns
`doy,tree,grass,weed,mold` (days 1 to 365, values 0 to 100) and set `biome.pollen_file` in
`theme/lcars-content.lua` to its full path.

## References

- [Station model](docs/WEATHER_STATION_MODEL.pdf)
- [METAR remarks](docs/METAR_AO2_RMK_REFERENCE.md)

## License

MIT. See [LICENSE](LICENSE).
