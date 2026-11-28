pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick

// What the screens do when another monitor is plugged in, picked from the bar
// (bar/popouts/DisplaysPopout.qml): extend | mirror | laptop | external, and
// in extend which side of the laptop the other monitor sits on.
// Saved where hypr/parts/display_mode.lua reads it; a Hyprland reload applies it.
Singleton {
    id: displays

    readonly property var modes: ["extend", "mirror", "laptop", "external"]
    property string mode: "extend"
    // left | right | above | below; empty keeps the nwg-displays layout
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

    // Picking the current side again goes back to the nwg-displays layout
    function setSide(s) {
        side = s === side || !sides.includes(s) ? "" : s
        save()
    }

    function save() {
        store.setText(mode + " " + side + "\n")
        reload()
    }

    function reload() { Quickshell.execDetached(["hyprctl", "reload"]) }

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
        command: ["hyprctl", "monitors", "all", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let names = []
                try { names = JSON.parse(text).map(m => m.name).sort() }
                catch (e) { console.warn("displays: unparsable hyprctl output", e); return }
                const changed = displays.connected.length > 0
                    && names.join() !== displays.connected.join()
                displays.connected = names
                // A monitor came or went: re-evaluate the mode against what is
                // plugged in now. Never leaves "external only" with no screen on.
                if (changed && (displays.mode !== "extend" || displays.side)) displays.reload()
            }
        }
    }

    property Connections events: Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "monitoradded" || event.name === "monitorremoved") displays.probe.running = true
        }
    }

    Component.onCompleted: probe.running = true
}
