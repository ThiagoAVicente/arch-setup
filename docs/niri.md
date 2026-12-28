# niri Configuration

Everything is in `dotfiles/config/niri/`, linked to `~/.config/niri`. niri applies
changes as soon as a file is saved. Check for mistakes with:

```bash
niri validate
```

| File | Purpose |
|------|---------|
| `config.kdl` | Input, monitors, layout, window rules and keybindings |
| `anims/*.kdl` | Window open and close animations |
| `hypridle.conf` | When to lock and turn the screens off |

The bar, launcher, notifications and other panels are Quickshell, in
`dotfiles/config/quickshell/`.

## Layout

Windows sit side by side on a strip that scrolls sideways. A new one takes two
thirds of the width, and the focused one is kept in the centre. Opening or
resizing a window never shrinks the others. Steam games open maximized, and a
few small apps (file manager, volume, Bluetooth, Spotify) open floating.

The width is `default-column-width`, and the centring is `center-focused-column`,
both in the `layout` block.

## Your machine

The `output "eDP-1"` block sets the laptop screen to 1920x1200 at 60 Hz. Change it to
match yours; `niri msg outputs` lists names and modes. External monitors are
set up from the Displays button on the bar.

## Animations

```bash
~/scripts/niri-anim.sh            # list them
~/scripts/niri-anim.sh demo       # show each one
~/scripts/niri-anim.sh fire       # use one
```

## niri and Hyprland on one machine

Both are installed, and ly lets you pick at login. The niri setup lives on the
`niri` branch and the Hyprland one on `master`: `scripts/session-branch.sh`
switches `~/installation` to the right one at login. It does not switch when
there are uncommitted changes, and shows a notification instead.
