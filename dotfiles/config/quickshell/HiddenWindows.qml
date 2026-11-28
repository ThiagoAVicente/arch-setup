pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick

// Windows hidden from screenshots and screen sharing (Hyprland's
// no_screen_share, toggled with Super+Shift+M in hypr/parts/keybinds.lua).
// Hyprland sends no event for it, so the keybind pings the IPC socket with
// "noshare"; closing a window also re-checks.
Singleton {
    id: hidden

    // Addresses of the hidden windows
    property var windows: []
    readonly property int count: windows.length

    function refresh() { check.running = true }

    Process {
        id: check
        command: ["sh", "-c", "for a in $(hyprctl clients -j | jq -r '.[].address'); do "
            + "[ \"$(hyprctl getprop address:$a no_screen_share)\" = true ] && echo $a; done"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: hidden.windows = text.split("\n").filter(a => a.length > 0)
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) { if (event.name === "closewindow") hidden.refresh() }
    }
}
