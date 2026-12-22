import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import "." as Root

Scope {
    id: osdScope

    property int volume: 0
    property int brightness: 0
    property bool muted: false
    // -1 = not read yet; first read only seeds the value, never pops the OSD
    property int lastVolume: -1
    property int lastBrightness: -1
    property bool lastMuted: false
    property string osdType: ""

    // Subscribe to PipeWire/PulseAudio sink events (event-driven)
    Process {
        running: true
        command: ["pactl", "subscribe"]
        stdout: SplitParser {
            onRead: data => {
                if (data.includes("sink")) sinkMonitor.running = true
            }
        }
    }

    Component.onCompleted: sinkMonitor.running = true

    // Single Process reads vol + mute in one shot, replaces two parallel Processes
    Process {
        id: sinkMonitor
        command: ["sh", "-c",
            "out=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null);" +
            "v=$(echo \"$out\" | awk '{print int($2*100)}');" +
            "m=0; echo \"$out\" | grep -q MUTED && m=1;" +
            "echo \"$v $m\""]
        stdout: SplitParser {
            onRead: data => {
                const parts = data.trim().split(" ")
                if (parts.length !== 2) return
                const v = parseInt(parts[0])
                const m = parts[1] === "1"
                if (isNaN(v)) return
                if (osdScope.lastVolume < 0) {
                    osdScope.volume = osdScope.lastVolume = v
                    osdScope.muted = osdScope.lastMuted = m
                    return
                }
                let changed = false
                if (v !== osdScope.lastVolume) {
                    osdScope.volume = v
                    osdScope.lastVolume = v
                    changed = true
                }
                if (m !== osdScope.lastMuted) {
                    osdScope.muted = m
                    osdScope.lastMuted = m
                    changed = true
                }
                if (changed) osdScope.showOSD("volume")
            }
        }
    }

    Process {
        id: brightnessMonitor
        command: ["sh", "-c", "brightnessctl -m 2>/dev/null | cut -d',' -f4 | tr -d '%'"]
        stdout: SplitParser {
            onRead: data => {
                let val = parseInt(data.trim())
                if (!isNaN(val) && val !== osdScope.lastBrightness) {
                    const first = osdScope.lastBrightness < 0
                    osdScope.brightness = val
                    osdScope.lastBrightness = val
                    if (!first) osdScope.showOSD("brightness")
                }
            }
        }
    }

    // Event-driven: udev fires a change event on the backlight device instantly
    Process {
        running: true
        command: ["stdbuf", "-oL", "udevadm", "monitor", "--udev", "--subsystem-match=backlight"]
        stdout: SplitParser {
            onRead: data => {
                if (data.includes("change")) brightnessMonitor.running = true
            }
        }
    }

    // Fallback slow poll in case udev misses something
    Timer {
        interval: 10000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: brightnessMonitor.running = true
    }

    function showOSD(type) {
        osdType = type
        if (!osdWindow.visible) {
            osdWindow.visible = true
            capsule.opacity = 0
            capsule.yOffset = 8
            osdInAnim.restart()
        }
        hideTimer.restart()
    }

    PanelWindow {
        id: osdWindow
        visible: false
        BackgroundEffect.blurRegion: Region {
            x: capsule.x; y: capsule.y; width: capsule.width; height: capsule.height
            radius: 21
        }
        exclusiveZone: 0
        WlrLayershell.namespace: "qs-overlay"

        anchors {
            bottom: true
        }

        margins {
            bottom: 100
        }

        implicitWidth: 280
        implicitHeight: 60
        color: "transparent"

        Timer {
            id: hideTimer
            interval: 1500
            onTriggered: osdWindow.visible = false
        }

        ParallelAnimation {
            id: osdInAnim
            NumberAnimation { target: capsule; property: "opacity"; to: 1; duration: 160; easing.type: Easing.OutCubic }
            NumberAnimation { target: capsule; property: "yOffset"; to: 0; duration: 160; easing.type: Easing.OutCubic }
        }

        // ── Slim capsule: icon · track · value ─────────────────────────────
        Rectangle {
            id: capsule
            property real yOffset: 0
            anchors.centerIn: parent
            anchors.verticalCenterOffset: yOffset
            width: 250
            height: 42
            color: Root.Theme.panelFrost
            radius: height / 2
            border.color: Root.Theme.ink(0.09)
            border.width: 1

            // Inset top highlight
            Rectangle {
                anchors { top: parent.top; left: parent.left; right: parent.right; topMargin: 1; leftMargin: parent.radius; rightMargin: parent.radius }
                height: 1
                color: Root.Theme.ink(0.06)
            }

            Row {
                anchors.centerIn: parent
                spacing: 13

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 20
                    horizontalAlignment: Text.AlignHCenter
                    text: {
                        if (osdScope.osdType === "volume") {
                            if (osdScope.muted) return "󰝟"
                            if (osdScope.volume > 66) return "󰕾"
                            if (osdScope.volume > 33) return "󰖀"
                            return "󰕿"
                        } else {
                            if (osdScope.brightness > 66) return "󰃠"
                            if (osdScope.brightness > 33) return "󰃟"
                            return "󰃞"
                        }
                    }
                    color: osdScope.muted && osdScope.osdType === "volume"
                        ? Root.Theme.critical : Root.Theme.text
                    font.pixelSize: 16
                    font.family: "FiraCode Nerd Font"
                    Behavior on color { ColorAnimation { duration: 150 } }
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 150
                    height: 4
                    color: Root.Theme.ink(0.12)
                    radius: 2

                    Rectangle {
                        width: parent.width * Math.min(100, (osdScope.osdType === "volume" ? osdScope.volume : osdScope.brightness)) / 100
                        height: parent.height
                        color: osdScope.muted && osdScope.osdType === "volume"
                            ? Qt.rgba(0.85, 0.48, 0.55, 0.75) : Root.Theme.text
                        radius: 2
                        Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 150 } }
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 24
                    horizontalAlignment: Text.AlignRight
                    text: osdScope.muted && osdScope.osdType === "volume"
                        ? "m" : (osdScope.osdType === "volume" ? osdScope.volume : osdScope.brightness)
                    color: osdScope.muted && osdScope.osdType === "volume" ? Root.Theme.critical : Root.Theme.barMuted
                    font.pixelSize: 12
                    font.family: "FiraCode Nerd Font Mono"
                }
            }
        }
    }
}
