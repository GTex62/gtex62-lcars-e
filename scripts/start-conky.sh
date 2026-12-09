#!/usr/bin/env bash
# scripts/start-conky.sh
# Choose mode, palette and wallpaper, then hand off to the core launcher.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SUITE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
RUNTIME_ROOT="${GTEX62_CONFIG_DIR:-${GTEX62_CONKY_CONFIG_DIR:-$HOME/.config/gtex62-core}}"
CACHE_ROOT="${GTEX62_CACHE_DIR:-${GTEX62_CONKY_CACHE_DIR:-$HOME/.cache/gtex62-core}}"
CORE_REPO="${GTEX62_CORE_DIR:-${GTEX62_CONKY_ENGINE_DIR:-$HOME/.config/conky/gtex62-core}}"
CORE_LAUNCHER="${GTEX62_CORE_LAUNCHER:-${GTEX62_CONKY_LAUNCHER:-$CORE_REPO/bin/gtex62-core-launch}}"
SHARED_ASSETS_ROOT="${GTEX62_SHARED_ASSETS:-${GTEX62_CONKY_SHARED_ASSETS:-$HOME/.config/conky/gtex62-shared-assets}}"
WALLPAPER_DIR="${GTEX62_WALLPAPERS_DIR:-${GTEX62_CONKY_WALLPAPERS_DIR:-$SHARED_ASSETS_ROOT/wallpapers}}"
PALETTE_FILE="$SUITE_DIR/theme/lcars-palettes.lua"
CHOICE_DIR="$CACHE_ROOT/runtime"
PIDS_DIR="$CACHE_ROOT/runtime/pids"

export CONKY_SUITE_DIR="$SUITE_DIR"
export GTEX62_SUITE_ID="lcars-e"
export GTEX62_CONFIG_DIR="$RUNTIME_ROOT"
export GTEX62_CACHE_DIR="$CACHE_ROOT"
export GTEX62_SHARED_ASSETS="$SHARED_ASSETS_ROOT"
export GTEX62_SHARED_ASSETS_DIR="$SHARED_ASSETS_ROOT"
export GTEX62_WALLPAPERS_DIR="$WALLPAPER_DIR"
export GTEX62_CONKY_SUITE_ID="lcars-e"
export GTEX62_CONKY_CONFIG_DIR="$RUNTIME_ROOT"
export GTEX62_CONKY_CACHE_DIR="$CACHE_ROOT"
export GTEX62_CONKY_SHARED_ASSETS="$SHARED_ASSETS_ROOT"
export GTEX62_CONKY_WALLPAPERS_DIR="$WALLPAPER_DIR"

# -- Baseline toolchain (jq, python3) --------------------------------------
missing_tools=()
for tool in jq python3; do
  command -v "$tool" >/dev/null 2>&1 || missing_tools+=("$tool")
done
if (( ${#missing_tools[@]} > 0 )); then
  echo "Missing required tool(s): ${missing_tools[*]}" >&2
  echo "Most gtex62 data providers depend on jq and python3; without them the meters freeze silently." >&2
  echo "Install them (see Requirements in $SUITE_DIR/README.md), then run this again." >&2
  exit 1
fi

# -- Bootstrap runtime if needed ------------------------------------------
if [[ ! -f "$RUNTIME_ROOT/core.toml" || ! -f "$RUNTIME_ROOT/suites/lcars-e.toml" ]]; then
  "$SUITE_DIR/scripts/bootstrap-runtime.sh"
fi

# -- Stop this suite's previous run ---------------------------------------
# PIDs are read before anything is killed, because the core launcher removes
# its PID files as it exits. The launcher goes first.
mkdir -p "$PIDS_DIR"
old_pids=()
for pid_file in "$PIDS_DIR/lcars-e-launcher.pid" "$PIDS_DIR"/lcars-e*-conky.pid; do
  [[ -f "$pid_file" ]] || continue
  pid="$(cat "$pid_file" 2>/dev/null || true)"
  [[ "$pid" =~ ^[0-9]+$ ]] && old_pids+=("$pid")
done
for pid in "${old_pids[@]}"; do
  kill "$pid" 2>/dev/null || true
done
pkill -f "$SUITE_DIR/widgets/" 2>/dev/null || true
for pid in "${old_pids[@]}"; do
  for _i in {1..30}; do
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
done

# -- Enforce suite exclusivity ---------------------------------------------
# Only one main suite runs at a time. Companions (`[launch] companion = true`
# in suite.toml, e.g. SitRep and Doctor) are left alone.
is_companion() {
  local manifest="$1/suite.toml"
  [[ -f "$manifest" ]] || return 1
  awk '
    /^\[/ { in_launch = ($0 ~ /^\[launch\][[:space:]]*(#.*)?$/); next }
    in_launch && /^[[:space:]]*companion[[:space:]]*=[[:space:]]*true[[:space:]]*(#.*)?$/ { found = 1 }
    END { exit !found }
  ' "$manifest"
}

CONKY_ROOT="$(dirname "$SUITE_DIR")"
for other_dir in "$CONKY_ROOT"/*/; do
  other_dir="${other_dir%/}"
  [[ "$other_dir" == "$SUITE_DIR" ]] && continue
  is_companion "$other_dir" && continue
  [[ -d "$other_dir/widgets" ]] || continue
  pkill -f "$other_dir/widgets/" 2>/dev/null || true
done

mkdir -p "$CHOICE_DIR"

# -- Mode ------------------------------------------------------------------
# The last choice is the default. With no terminal input, the default is used.
choose_mode() {
  local cache_last="$CHOICE_DIR/lcars-e-mode"
  local default_choice="1" choice=""

  [[ "$(cat "$cache_last" 2>/dev/null || true)" == "light" ]] && default_choice="2"

  echo "LCARS modes:"
  echo "1) dark"
  echo "2) alt"
  read -rp "Select mode [1-2] (Enter=$default_choice): " choice || echo
  choice="${choice:-$default_choice}"

  case "$choice" in
    1) export CONKY_LCARS_MODE="dark" ;;
    2) export CONKY_LCARS_MODE="light" ;;
    *) echo "Invalid selection." >&2; exit 1 ;;
  esac
  echo "$CONKY_LCARS_MODE" > "$cache_last"
}

# -- Palette ---------------------------------------------------------------
# Names and "-- Group" headings are read from the catalog's text. A combined
# launch passes its choice in GTEX62_CONKY_PALETTE_OVERRIDE.
choose_palette() {
  local cache_last="$CHOICE_DIR/lcars-e-palette"
  local default_palette="" default_choice="" choice="" last="" group="" last_group="" row="" i n
  local override="${GTEX62_CONKY_PALETTE_OVERRIDE:-}"
  local -a rows=() names=() groups=()

  default_palette="$(awk -F'"' '/^local default_tone_palette[[:space:]]*=/ { print $2; exit }' "$PALETTE_FILE")"

  mapfile -t rows < <(
    awk '
      /^local tone_palettes = [{]/ { inside = 1; next }
      inside && /^[}]/ { exit }
      inside && /^  --/ {
        line = $0; sub(/^  --[ \t]*/, "", line)
        g = (g == "") ? line : g " - " line
        next
      }
      inside && /^  [a-z0-9_]+ = [{]/ { if (g != "") print "@GROUP@" g; g = ""; print $1 }
    ' "$PALETTE_FILE"
  )
  for row in "${rows[@]}"; do
    if [[ "$row" == @GROUP@* ]]; then
      group="${row#@GROUP@}"
      continue
    fi
    names+=("$row")
    groups+=("$group")
  done
  (( ${#names[@]} > 0 )) || return 0

  if [[ -n "$override" ]]; then
    for i in "${!names[@]}"; do
      if [[ "${names[$i]}" == "$override" ]]; then
        export CONKY_LCARS_PALETTE="$override"
        echo "$override" > "$cache_last"
        echo "lcars-e palette: $override (from combo selection)"
        return 0
      fi
    done
    echo "Warning: palette '$override' not found for lcars-e; prompting instead." >&2
  fi

  last="$(cat "$cache_last" 2>/dev/null || true)"
  for i in "${!names[@]}"; do
    [[ "${names[$i]}" == "$default_palette" ]] && default_choice="$((i + 1))"
  done
  for i in "${!names[@]}"; do
    [[ "${names[$i]}" == "$last" ]] && default_choice="$((i + 1))"
  done

  echo "LCARS palettes:"
  for i in "${!names[@]}"; do
    n="$((i + 1))"
    if [[ "${groups[$i]}" != "$last_group" ]]; then
      last_group="${groups[$i]}"
      printf "\n%s\n" "$last_group"
    fi
    if [[ "${names[$i]}" == "$default_palette" ]]; then
      printf "%d) %s (default)\n" "$n" "${names[$i]}"
    else
      printf "%d) %s\n" "$n" "${names[$i]}"
    fi
  done
  read -rp "Select palette [1-${#names[@]}] (Enter=$default_choice): " choice || echo
  choice="${choice:-$default_choice}"

  if ! [[ "$choice" =~ ^[0-9]+$ ]] || (( choice < 1 || choice > ${#names[@]} )); then
    echo "Invalid selection." >&2
    exit 1
  fi
  export CONKY_LCARS_PALETTE="${names[$((choice - 1))]}"
  echo "$CONKY_LCARS_PALETTE" > "$cache_last"
}

# -- Wallpaper --------------------------------------------------------------
# Shared wallpapers with a "None" choice; the last choice is the default. A
# combined launch passes its choice in GTEX62_CONKY_WALLPAPER_OVERRIDE.
apply_wallpaper() {
  echo "$1" > "$CHOICE_DIR/lcars-e-wallpaper"
  if command -v feh >/dev/null 2>&1; then
    feh --no-xinerama --bg-fill "$WALLPAPER_DIR/$1" || echo "feh failed; continuing without changing wallpaper."
  else
    echo "feh not found; skipping wallpaper apply."
  fi
}

choose_wallpaper() {
  local cache_last="$CHOICE_DIR/lcars-e-wallpaper"
  local default_choice="" choice="" last="" override="${GTEX62_CONKY_WALLPAPER_OVERRIDE:-}" i
  local -a walls=()

  if [[ ! -d "$WALLPAPER_DIR" ]]; then
    echo "Shared wallpaper directory not found: $WALLPAPER_DIR"
    return 0
  fi
  mapfile -t walls < <(
    find "$WALLPAPER_DIR" -maxdepth 1 -type f \
      \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) \
      -printf '%f\n' | sort
  )
  if (( ${#walls[@]} == 0 )); then
    echo "No wallpapers found in: $WALLPAPER_DIR"
    return 0
  fi

  if [[ -n "$override" ]]; then
    if [[ "$override" == "none" ]]; then
      echo "none" > "$cache_last"
      echo "lcars-e wallpaper: none (from combo selection)"
      return 0
    fi
    for i in "${!walls[@]}"; do
      if [[ "${walls[$i]}" == "$override" ]]; then
        echo "lcars-e wallpaper: $override (from combo selection)"
        apply_wallpaper "$override"
        return 0
      fi
    done
    echo "Warning: wallpaper '$override' not found; prompting instead." >&2
  fi

  last="$(cat "$cache_last" 2>/dev/null || true)"
  [[ "$last" == "none" ]] && default_choice="0"
  for i in "${!walls[@]}"; do
    [[ "${walls[$i]}" == "$last" ]] && default_choice="$((i + 1))"
  done

  echo "Available wallpapers for gtex62-lcars-e:"
  printf "0) None\n"
  for i in "${!walls[@]}"; do
    printf "%d) %s\n" "$((i + 1))" "${walls[$i]}"
  done
  if ! read -rp "Select wallpaper [0-${#walls[@]}]${default_choice:+ (Enter=$default_choice)}: " choice; then
    echo
    return 0
  fi
  choice="${choice:-$default_choice}"

  if ! [[ "$choice" =~ ^[0-9]+$ ]] || (( choice < 0 || choice > ${#walls[@]} )); then
    echo "Invalid selection; leaving the wallpaper as it is." >&2
    return 0
  fi
  if (( choice == 0 )); then
    echo "none" > "$cache_last"
    return 0
  fi
  apply_wallpaper "${walls[$((choice - 1))]}"
}

choose_mode
choose_palette
choose_wallpaper

# -- Hand off to the core launcher ----------------------------------------
if [[ ! -x "$CORE_LAUNCHER" ]]; then
  echo "Core launcher not found at: $CORE_LAUNCHER" >&2
  exit 1
fi
if command -v setsid >/dev/null 2>&1; then
  setsid -f "$CORE_LAUNCHER" --suite lcars-e >/dev/null 2>&1
else
  nohup "$CORE_LAUNCHER" --suite lcars-e >/dev/null 2>&1 &
  disown || true
fi
