#!/bin/sh
# Usage: session-branch.sh "<desktop name and command>"
# Puts this repo on the branch of the session being started: niri -> niri,
# Hyprland -> master. ~/.zprofile runs it at login, before the compositor
# reads its config. Keep it identical on both branches.
case $1 in
*niri*) want=niri ;;
*[Hh]yprland*) want=master ;;
*) exit 0 ;;
esac

cd "$HOME/installation" || exit 0
now=$(git branch --show-current)
# Already there, or on some other branch on purpose (or mid-rebase)
case $now in
"$want") exit 0 ;;
niri | master) ;;
*) exit 0 ;;
esac

if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
  why="uncommitted changes"
else
  why=$(git switch --quiet "$want" 2>&1) && exit 0
fi
# Once the desktop is up
(sleep 10; notify-send -u critical "Dotfiles still on $now, not $want" "$why") >/dev/null 2>&1 &
