pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import "." as Root

// Colours set from the bar (bar/popouts/ColorsPopout.qml):
//   accent  the hairline and the music wave's rim
//   text    the bar's text and icons   } empty = the light/dark theme's own
//   bg      the bar, frame and drawers }
// Persisted, and remembered for the wallpaper that was on screen when they
// were set: they come back whenever it is applied again. A wallpaper with no
// colours of its own keeps the current ones.
Singleton {
    id: accent

    readonly property color fallback: "#e6383f"
    property color color: fallback
    property string barText: ""
    property string barBg: ""
    // Wallpaper path to the hex set while it was applied, one map per colour
    property var byWallpaper: ({})
    property var textByWallpaper: ({})
    property var bgByWallpaper: ({})

    readonly property string stateDir:
        (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") || "") + "/.local/state")
        + "/quickshell"
    readonly property string storePath: stateDir + "/accent.json"

    // Applied wallpaper. State has it once the wallpaper picker has loaded or
    // set one; until then it is read from the picker's own state file
    property string savedWallpaper: ""
    readonly property string wallpaper: Root.State.appliedWallpaper || savedWallpaper
    onWallpaperChanged: {
        if (![byWallpaper, textByWallpaper, bgByWallpaper].some(m => wallpaper in m)) return
        const hex = parse(byWallpaper[wallpaper])
        if (hex) color = hex
        barText = parse(textByWallpaper[wallpaper]) ?? ""
        barBg = parse(bgByWallpaper[wallpaper]) ?? ""
        save()
    }

    // "#rgb", "#rrggbb" or "#rrggbbaa", the "#" optional; null if it isn't one
    function parse(text) {
        const t = (text || "").trim()
        const m = /^#?([0-9a-fA-F]{3}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.exec(t)
        if (!m) return null
        let h = m[1]
        if (h.length === 3) h = h.split("").map(c => c + c).join("")
        // Qt reads 8 digits as #aarrggbb; people paste #rrggbbaa
        if (h.length === 8) h = h.slice(6) + h.slice(0, 6)
        return "#" + h.toLowerCase()
    }

    // Shows a colour without saving it (dragging in the picker)
    function preview(kind, hex) {
        if (kind === "text") barText = hex
        else if (kind === "bg") barBg = hex
        else color = hex
    }

    // Applies and saves `text` if it is a colour, tied to the current
    // wallpaper; returns whether it was
    function apply(kind, text) {
        const hex = parse(text)
        if (!hex) return false
        preview(kind, hex)
        remember(kind, hex)
        return true
    }

    // Back to the theme's own colour
    function reset(kind) {
        preview(kind, kind === "accent" ? String(fallback) : "")
        remember(kind, null)
    }

    function remember(kind, hex) {
        if (wallpaper !== "") {
            const key = ({ text: "textByWallpaper", bg: "bgByWallpaper" })[kind] ?? "byWallpaper"
            const map = Object.assign({}, accent[key])
            if (hex) map[wallpaper] = hex
            else delete map[wallpaper]
            accent[key] = map
        }
        save()
    }

    function save() {
        store.setText(JSON.stringify({
            color: String(color), text: barText, bg: barBg,
            byWallpaper, textByWallpaper, bgByWallpaper
        }) + "\n")
    }

    FileView {
        id: store
        path: accent.storePath
        blockLoading: true
        blockWrites: true
        atomicWrites: true
        printErrors: false
        onLoaded: {
            try {
                const data = JSON.parse(text() || "{}")
                accent.byWallpaper = data.byWallpaper ?? {}
                accent.textByWallpaper = data.textByWallpaper ?? {}
                accent.bgByWallpaper = data.bgByWallpaper ?? {}
                accent.barText = accent.parse(data.text) ?? ""
                accent.barBg = accent.parse(data.bg) ?? ""
                const hex = accent.parse(data.color)
                if (hex) accent.color = hex
            } catch (e) {
                console.warn("accent: ignoring unparsable", accent.storePath, e)
            }
        }
    }

    // Written by WallpaperSelector.qml when a wallpaper is applied
    FileView {
        path: accent.stateDir + "/wallpaper"
        blockLoading: true
        printErrors: false
        onLoaded: accent.savedWallpaper = text().trim()
    }
}
