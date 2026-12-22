#!/usr/bin/env bash
# Click a pixel: its hex code goes to the clipboard and stdout (hyprpicker can't run on niri)
hex=$(niri msg -j pick-color | jq -r '
  def h: (. * 255 | round) as $n | "0123456789abcdef" as $d
    | $d[($n / 16 | floor):][:1] + $d[($n % 16):][:1];
  select(.) | "#" + (.rgb | map(h) | add)')
[ -n "$hex" ] || exit 0 # cancelled
printf %s "$hex" | wl-copy
echo "$hex"
notify-send "Color copied" "$hex"
