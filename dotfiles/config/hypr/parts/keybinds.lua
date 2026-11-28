local mainMod = "SUPER"
local terminal = "foot"
local fileManager = "pcmanfm"
local qs = os.getenv("HOME") .. "/scripts/qs-cmd.sh"

-- Programs
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mainMod .. " + M", hl.dsp.window.fullscreen({ mode = "maximized" }))
-- Hide/show the focused window in screenshots and screen sharing (drawn black
-- there); the bar's eye-off counter (quickshell HiddenWindows) is pinged to re-check
hl.bind(
	mainMod .. " + SHIFT + M",
	hl.dsp.exec_cmd(
		"hyprctl dispatch 'hl.dsp.window.set_prop({ prop = \"no_screen_share\", value = \"toggle\" })' && "
			.. qs
			.. " noshare"
	)
)
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + T", hl.dsp.window.float())
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd(qs .. " launcher"))
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd(qs .. " bar"))
hl.bind(mainMod .. " + A", hl.dsp.exec_cmd(qs .. " todo"))
hl.bind(mainMod .. " + SPACE", hl.dsp.exec_cmd(qs .. " quick"))

-- Performance overrides (reverts on hyprctl reload)
hl.bind(
	mainMod .. " + ALT + S",
	hl.dsp.exec_cmd("hyprctl keyword decoration:screen_shader '~/.config/hypr/shaders/contrast.glsl'")
)
hl.bind("CTRL + ALT + SPACE", hl.dsp.global("com.anthropic.Claude:C0C403E9B4A297D6C93E2F4BB86408F6-Ctrl+Alt+Space"))
-- Move focus
hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }))

-- Move windows
hl.bind(mainMod .. " + SHIFT + left", hl.dsp.window.move({ direction = "left" }))
hl.bind(mainMod .. " + SHIFT + right", hl.dsp.window.move({ direction = "right" }))
hl.bind(mainMod .. " + SHIFT + up", hl.dsp.window.move({ direction = "up" }))
hl.bind(mainMod .. " + SHIFT + down", hl.dsp.window.move({ direction = "down" }))

-- Switch workspaces: 1–8 are shared by all monitors, so a workspace already
-- shown on another monitor moves the focus there (see parts/workspaces.lua)
for i = 1, 8 do
	hl.bind(mainMod .. " + " .. i, hl.dsp.focus({ workspace = i }))
	hl.bind(mainMod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end

-- Other monitor: focus it, or send the focused window there
hl.bind(mainMod .. " + O", hl.dsp.focus({ monitor = "+1" }))
hl.bind(mainMod .. " + SHIFT + O", hl.dsp.window.move({ monitor = "+1" }))

hl.bind(mainMod .. " + H", hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + H", hl.dsp.window.move({ workspace = "special:magic", follow = false }))
-- Where Claude puts the windows it opens (browsers, test apps), out of the way
hl.bind(mainMod .. " + I", hl.dsp.workspace.toggle_special("claude"))
hl.bind(mainMod .. " + SHIFT + I", hl.dsp.window.move({ workspace = "special:claude", follow = false }))

-- Scroll through workspaces
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "r+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "r-1" }))

hl.bind(mainMod .. " + ALT + left", hl.dsp.focus({ workspace = "r-1" }))
hl.bind(mainMod .. " + ALT + right", hl.dsp.focus({ workspace = "r+1" }))

-- Move/resize with mouse
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Multimedia keys
hl.bind(
	"XF86AudioRaiseVolume",
	hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioLowerVolume",
	hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioMute",
	hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioMicMute",
	hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),
	{ locked = true, repeating = true }
)
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl set 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 5%-"), { locked = true, repeating = true })

hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

-- Custom commands
hl.bind(mainMod .. " + SHIFT + R", hl.dsp.exec_cmd("hyprctl reload"))
hl.bind(
	"CTRL + SHIFT + S",
	hl.dsp.exec_cmd(
		"SLURP_ARGS='-d' grimblast --freeze copysave area ~/Pictures/Screenshots/screenshot_$(date +'%Y-%m-%d_%H-%M-%S').png"
	)
)
hl.bind(mainMod .. " + SHIFT + V", hl.dsp.exec_cmd(os.getenv("HOME") .. "/scripts/record-toggle.sh"))
-- Show workspace numbers on the bar while Super is held (quickshell/shell.qml)
hl.bind("Super_L", hl.dsp.global("quickshell:mod"))
hl.bind("Super_R", hl.dsp.global("quickshell:mod"))
hl.bind("ALT + Tab", hl.dsp.exec_cmd("pkill -SIGUSR1 hyprexpose"))
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("hyprlock"))
hl.bind(mainMod .. " + Tab", hl.dsp.exec_cmd("playerctl -p spotify play-pause"))
hl.bind(mainMod .. " + Escape", hl.dsp.exec_cmd(qs .. " powermenu"))
hl.bind(mainMod .. " + ALT + W", hl.dsp.exec_cmd(qs .. " wallpaper"))
hl.bind(mainMod .. " + N", hl.dsp.exec_cmd(os.getenv("HOME") .. "/scripts/wallpaper-daemon-toggle.sh"))
hl.bind("SUPER + S", hl.dsp.window.pin())

-- Workspace peek submap: mod+P then a number peeks that workspace live.
local workspacePeek = os.getenv("HOME") .. "/scripts/workspace-peek.sh"
hl.bind(mainMod .. " + P", hl.dsp.exec_cmd("hyprctl dispatch 'hl.dsp.submap(\"peek\")'"))
hl.define_submap("peek", function()
	for i = 1, 8 do
		hl.bind(
			tostring(i),
			hl.dsp.exec_cmd("hyprctl dispatch 'hl.dsp.submap(\"reset\")' && " .. workspacePeek .. " " .. i)
		)
	end
	hl.bind("Escape", hl.dsp.exec_cmd("hyprctl dispatch 'hl.dsp.submap(\"reset\")'"))
end)

-- Zoom
hl.bind(
	mainMod .. " + equal",
	hl.dsp.exec_cmd(
		"hyprctl -q keyword cursor:zoom_factor $(hyprctl getoption cursor:zoom_factor -j | jq '.float * 1.1')"
	),
	{ repeating = true }
)
hl.bind(
	mainMod .. " + minus",
	hl.dsp.exec_cmd(
		"hyprctl -q keyword cursor:zoom_factor $(hyprctl getoption cursor:zoom_factor -j | jq '(.float * 0.9) | if . < 1 then 1 else . end')"
	),
	{ repeating = true }
)
hl.bind(mainMod .. " + SHIFT + minus", hl.dsp.exec_cmd("hyprctl -q keyword cursor:zoom_factor 1"))
hl.bind(mainMod .. " + SHIFT + equal", hl.dsp.exec_cmd("hyprctl -q keyword cursor:zoom_factor 1"))

-- Mouse-keys submap (wlrctl drives zwlr_virtual_pointer)
local wlrctl = os.getenv("HOME") .. "/.local/bin/wlrctl pointer "
local function ptr(args)
	return hl.dsp.exec_cmd(wlrctl .. args)
end

hl.bind(mainMod .. " + C", hl.dsp.exec_cmd("hyprctl dispatch 'hl.dsp.submap(\"mouse\")'"))
hl.define_submap("mouse", function()
	local step, fast, slow = 30, 150, 8
	local dirs = {
		h = { -1, 0 },
		j = { 0, 1 },
		k = { 0, -1 },
		l = { 1, 0 },
		left = { -1, 0 },
		down = { 0, 1 },
		up = { 0, -1 },
		right = { 1, 0 },
	}
	for key, d in pairs(dirs) do
		local function mv(n)
			return ptr(("move %d %d"):format(d[1] * n, d[2] * n))
		end
		hl.bind(key, mv(step), { repeating = true })
		hl.bind("SHIFT + " .. key, mv(fast), { repeating = true })
		hl.bind("CTRL + " .. key, mv(slow), { repeating = true })
	end

	-- Clicks
	hl.bind("u", ptr("click left"))
	hl.bind("i", ptr("click middle"))
	hl.bind("o", ptr("click right"))
	hl.bind("space", ptr("click left"))

	-- Exit
	hl.bind("Escape", hl.dsp.exec_cmd("hyprctl dispatch 'hl.dsp.submap(\"reset\")'"))
	hl.bind(mainMod .. " + C", hl.dsp.exec_cmd("hyprctl dispatch 'hl.dsp.submap(\"reset\")'"))
end)

-- Gaming submap (passes all keys to apps, keeps media keys)
-- Native hl.dsp.submap from a bind callback fails to enter the submap on keypress.
-- Workaround: bypass by spawning hyprctl, which DOES enter when invoked externally.
hl.bind(mainMod .. " + SHIFT + Escape", hl.dsp.exec_cmd("hyprctl dispatch 'hl.dsp.submap(\"gaming\")'"))
hl.define_submap("gaming", function()
	hl.bind(mainMod .. " + SHIFT + Escape", hl.dsp.exec_cmd("hyprctl dispatch 'hl.dsp.submap(\"reset\")'"))
	hl.bind(
		"XF86AudioRaiseVolume",
		hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+"),
		{ locked = true, repeating = true }
	)
	hl.bind(
		"XF86AudioLowerVolume",
		hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),
		{ locked = true, repeating = true }
	)
	hl.bind(
		"XF86AudioMute",
		hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),
		{ locked = true, repeating = true }
	)
	hl.bind(
		"XF86AudioMicMute",
		hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),
		{ locked = true, repeating = true }
	)
	hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl set 5%+"), { locked = true, repeating = true })
	hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 5%-"), { locked = true, repeating = true })
	hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
	hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
	hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
	hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })
end)
