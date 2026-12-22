#!/usr/bin/env bash
# Usage: niri-display.sh extend|mirror|laptop|external [left|right|above|below]
# Applies the display mode picked in quickshell (Displays.qml) to niri. The
# changes are temporary: niri forgets them on restart, quickshell re-applies.
set -u
mode=${1:-extend} side=${2:-}

outputs() { niri msg -j outputs; }
int=$(outputs | jq -r '[keys[] | select(startswith("eDP"))][0] // empty')
ext=$(outputs | jq -r '[keys[] | select(startswith("eDP") | not)][0] // empty')

pkill -x wl-mirror

# One screen: nothing to arrange, and it must never stay switched off
if [ -z "$int" ] || [ -z "$ext" ]; then
  [ -n "$int$ext" ] && niri msg output "$int$ext" on
  exit
fi

# Logical "width height" of an output, once niri has switched it on
size() {
  for _ in $(seq 20); do
    s=$(outputs | jq -r --arg o "$1" '.[$o].logical | select(.) | "\(.width) \(.height)"')
    [ -n "$s" ] && echo "$s" && return
    sleep 0.1
  done
  return 1
}

# Always switch the wanted screen on, and see it up, before the other goes off
case $mode in
laptop)
  niri msg output "$int" on
  size "$int" >/dev/null && niri msg output "$ext" off
  ;;
external)
  niri msg output "$ext" on
  size "$ext" >/dev/null && niri msg output "$int" off
  ;;
*)
  niri msg output "$int" on
  niri msg output "$ext" on
  read -r iw ih < <(size "$int")
  read -r ew eh < <(size "$ext")
  [ -n "${iw:-}" ] && [ -n "${ew:-}" ] || exit 1
  # Never negative: X11 windows misbehave there
  ix=0 iy=0 ex=$iw ey=0
  case $side in
  left) ix=$ew ex=0 ;;
  above) iy=$eh ex=0 ;;
  below) ex=0 ey=$ih ;;
  esac
  niri msg output "$int" position set "$ix" "$iy"
  niri msg output "$ext" position set "$ex" "$ey"
  [ "$mode" = mirror ] && exec wl-mirror --fullscreen-output "$ext" "$int"
  ;;
esac
