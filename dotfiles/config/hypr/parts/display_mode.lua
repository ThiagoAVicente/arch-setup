-- Display mode picked from the bar (quickshell bar/popouts/DisplaysPopout.qml):
-- "extend|mirror|laptop|external [left|right|above|below]". Runs after
-- monitors.lua so it overrides the saved layout; quickshell reloads Hyprland
-- when the mode or the plugged-in monitors change, so this is re-evaluated
-- against what is connected now.
local home = os.getenv("HOME")
local path = (os.getenv("XDG_STATE_HOME") or (home .. "/.local/state")) .. "/quickshell/display-mode"
local f = io.open(path)
local line = f and f:read("l") or ""
if f then
	f:close()
end
local mode, side = line:match("^(%S+)%s*(%S*)")
mode = mode or "extend"
if mode == "extend" and side == "" then
	return
end

-- Connected outputs from sysfs (card1-DP-1 -> DP-1); the laptop panel is eDP
local internal, external
local p = io.popen([[for f in /sys/class/drm/card*-*/status; do [ "$(cat "$f")" = connected ] && basename "$(dirname "$f")"; done]])
if not p then
	return
end
for l in p:lines() do
	local name = l:gsub("^card%d+%-", "")
	if name:match("^eDP") then
		internal = internal or name
	else
		external = external or name
	end
end
p:close()
-- A single screen: nothing to mirror or arrange, and never switch the only one off
if not (internal and external) then
	return
end

if mode == "mirror" then
	hl.monitor({ output = external, mode = "preferred", position = "auto", scale = 1, mirror = internal })
elseif mode == "laptop" then
	hl.monitor({ output = external, disabled = true })
elseif mode == "external" then
	hl.monitor({ output = internal, disabled = true })
elseif mode == "extend" then
	-- Keep nwg-displays' mode/scale per output (re-read monitors.lua into a
	-- table), only move the external to the chosen side of the laptop
	local auto = { left = "auto-left", right = "auto-right", above = "auto-up", below = "auto-down" }
	if not auto[side] then
		return
	end
	local specs, real = {}, hl.monitor
	hl.monitor = function(s)
		specs[s.output] = s
	end
	pcall(dofile, home .. "/.config/hypr/monitors.lua")
	hl.monitor = real
	local int = specs[internal] or { output = internal, mode = "preferred", scale = 1 }
	local ext = specs[external] or { output = external, mode = "preferred", scale = 1 }
	int.position = "0x0"
	ext.position = auto[side]
	hl.monitor(int)
	hl.monitor(ext)
end
