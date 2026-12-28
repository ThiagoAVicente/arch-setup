#!/bin/bash
# Window open/close animation for niri, from ~/.config/niri/anims
# Usage: niri-anim.sh              list them, * marks the current one
#        niri-anim.sh <name>       use it
#        niri-anim.sh demo [name]  show all (or one), then put the current back
dir=$HOME/.config/niri
conf=$(readlink -f "$dir/config.kdl")
current=$(sed -n 's|^include "anims/\(.*\)\.kdl"$|\1|p' "$conf")
names=$(cd "$dir/anims" && ls *.kdl | sed 's/\.kdl$//')

use() { sed -i "s|^include \"anims/.*\"$|include \"anims/$1.kdl\"|" "$conf"; }
known() { grep -qx -- "$1" <<<"$names" || { echo "No animation '$1'. There are: ${names//$'\n'/ }" >&2; exit 1; }; }

case $1 in
"") for n in $names; do [ "$n" = "$current" ] && echo "* $n" || echo "  $n"; done ;;
demo)
  [ -n "$2" ] && known "$2" && names=$2
  trap 'use "$current"' EXIT
  trap exit INT TERM
  for n in $names; do
    use "$n"
    sleep 0.6 # niri reloads its config
    kitty --class anim-demo -o font_size=40 sh -c "printf '\n\n   %s\n' $n; ls --color=always /usr/bin | head -200 | column -c 60; sleep 1.3" 2>/dev/null
    sleep 0.6
  done
  ;;
*) known "$1"; use "$1" && echo "Now: $1" ;;
esac
