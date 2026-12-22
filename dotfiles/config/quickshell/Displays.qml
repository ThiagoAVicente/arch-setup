pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// What the screens do when another monitor is plugged in, picked from the bar
// (bar/popouts/DisplaysPopout.qml): extend | mirror | laptop | external, and
// in extend which side of the laptop the other monitor sits on.
// Applied by ~/scripts/niri-display.sh; niri forgets it on restart, so the
// saved mode is applied again at startup.
Singleton {
    id: displays

    readonly property var modes: ["extend", "mirror", "laptop", "external"]
    property string mode: "extend"
    // left | right | above | below; empty keeps the default, right
    readonly property var sides: ["left", "right", "above", "below"]
    property string side: ""
    // Plugged-in outputs, switched off or mirrored ones included
    property var connected: []
    readonly property bool multi: connected.length > 1

    function setMode(m) {
        if (m === mode || !modes.includes(m)) return
        mode = m
        save()
    }

    // Picking the current side again goes back to the default
    function setSide(s) {
        side = s === side || !sides.includes(s) ? "" : s
        save()
    }

    function save() {
        store.setText(mode + " " + side + "\n")
        reload()
    }

    function reload() {
        Quickshell.execDetached([Quickshell.env("HOME") + "/scripts/niri-display.sh", mode, side])
    }

    property FileView store: FileView {
        path: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") || "") + "/.local/state")
            + "/quickshell/display-mode"
        blockLoading: true
        blockWrites: true
        atomicWrites: true
        printErrors: false
        onLoaded: {
            const [m, s] = text().trim().split(/\s+/)
            if (displays.modes.includes(m)) displays.mode = m
            if (displays.sides.includes(s)) displays.side = s
        }
    }

    property Process probe: Process {
        command: ["niri", "msg", "-j", "outputs"]
        stdout: StdioCollector {
            onStreamFinished: {
                let mons = []
                try { mons = Object.values(JSON.parse(text)) }
                catch (e) { console.warn("displays: unparsable niri output", e); return }
                const names = mons.map(m => m.name).sort()
                // X games (Unity) list only one screen unless Xwayland has a
                // primary output; niri never sets one. External first.
                const on = mons.filter(m => m.logical)
                const primary = on.find(m => !m.name.startsWith("eDP")) ?? on[0]
                if (primary) Quickshell.execDetached(["xrandr", "--output", primary.name, "--primary"])
                const changed = names.join() !== displays.connected.join()
                displays.connected = names
                // Startup, or a monitor came or went: re-evaluate the mode against what is
                // plugged in now. Never leaves "external only" with no screen on.
                if (changed && (displays.mode !== "extend" || displays.side)) displays.reload()
            }
        }
    }

    property Connections events: Connections {
        // shortcut: unplugging a monitor that is switched off goes unnoticed until
        // the next screen change; poll niri's outputs if that matters
        target: Quickshell
        function onScreensChanged() { displays.probe.running = true }
    }

    Component.onCompleted: probe.running = true
}
