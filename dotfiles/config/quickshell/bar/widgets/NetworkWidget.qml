import Quickshell
import Quickshell.Io
import QtQuick
import "../.." as Root

Item {
    id: root

    property bool vertical: false
    property bool popoutOpen: false
    property int ssidMax: 12
    property bool vpn: false
    signal togglePopout()

    // Vertical: icon-only pill at fixed 30px; Horizontal: sized to content
    implicitWidth: root.vertical ? 30 : row.implicitWidth + 14
    implicitHeight: root.vertical && root.vpn ? 46 : 24

    // Background pill
    Rectangle {
        anchors.fill: parent; radius: Math.min(width, height) / 2
        color: root.popoutOpen ? Root.Theme.barAccent
            : hovMa.containsMouse ? Root.Theme.barHover : "transparent"
        Behavior on color { ColorAnimation { duration: 150 } }
    }

    Grid {
        id: row
        anchors.centerIn: parent
        rows: root.vertical ? -1 : 1
        columns: root.vertical ? 1 : -1
        verticalItemAlignment: Grid.AlignVCenter
        horizontalItemAlignment: Grid.AlignHCenter
        spacing: 6

        Text {
            id: wifiIcon
            text: "󰤭"
            color: root.popoutOpen ? Root.Theme.barInverse
                : hovMa.containsMouse ? Root.Theme.barAccent : Root.Theme.barSubtext
            font.family: Root.Theme.fontIcon
            font.pixelSize: Root.Theme.iconSize

            Behavior on color { ColorAnimation { duration: 150 } }

            // ── Added: Same blinking animation as Bluetooth widget ─────────
            SequentialAnimation on opacity {
                running: ssidLabel.text === "" && !root.popoutOpen
                loops: Animation.Infinite
                alwaysRunToEnd: true
                NumberAnimation { to: 0.3; duration: 600; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1.0; duration: 600; easing.type: Easing.InOutSine }
            }
        }

        Text {
            id: ssidLabel
            // Hide in vertical mode — icon-only; keep text intact so blink
            // condition (text === "") still reflects real connection status.
            visible: !root.vertical && text.length > 0
            text: ""
            color: root.popoutOpen ? Root.Theme.barInverse
                : hovMa.containsMouse ? Root.Theme.barSubtext : Root.Theme.barMuted
            font.family: Root.Theme.fontUi
            font.pixelSize: Root.Theme.textMd
            elide: Text.ElideRight
            maximumLineCount: 1

            Behavior on color { ColorAnimation { duration: 150 } }
        }

        Text {
            visible: root.vpn
            text: "\u{f099d}" // md-shield-lock
            color: root.popoutOpen ? Root.Theme.barInverse : Root.Theme.ok
            font.family: Root.Theme.fontIcon
            font.pixelSize: Root.Theme.iconSize
        }
    }

    MouseArea {
        id: hovMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.togglePopout()
    }

    // Poll network status every 3 seconds
    Process {
        id: statusProc
        property string buf: ""
        command: ["nmcli", "-t", "-f", "ACTIVE,SIGNAL,SSID", "device", "wifi", "list", "--rescan", "no"]
        stdout: SplitParser { onRead: data => statusProc.buf += data + "\n" }
        onRunningChanged: {
            if (!running) {
                const lines = buf.trim().split("\n")
                buf = ""
                let found = false
                for (const line of lines) {
                    const p = line.split(":")
                    if (p[0] === "yes" && p.length >= 3) {
                        const strength = parseInt(p[1]) || 0
                        const ssid = p.slice(2).join(":").trim()
                        if (strength >= 80) wifiIcon.text = "󰤨"
                        else if (strength >= 60) wifiIcon.text = "󰤥"
                        else if (strength >= 40) wifiIcon.text = "󰤢"
                        else if (strength >= 20) wifiIcon.text = "󰤟"
                        else wifiIcon.text = "󰤯"
                        ssidLabel.text = ssid.length > root.ssidMax ? ssid.slice(0, root.ssidMax) + "…" : ssid
                        found = true
                        break
                    }
                }
                if (!found) {
                    wifiIcon.text = "󰤭"
                    ssidLabel.text = ""
                }
            }
        }
    }

    // OpenVPN and the like are "vpn"; WireGuard, Proton's included, has its own type
    Process {
        id: vpnProc
        command: ["sh", "-c", "nmcli -t -f TYPE,STATE connection show --active | grep -qE '^(vpn|wireguard):activated$'"]
        onExited: code => root.vpn = code === 0
    }
    function refresh() {
        statusProc.running = false; statusProc.running = true
        vpnProc.running = true
    }

    // Event-driven: subscribe to NetworkManager events (replaces 15s poll)
    Process {
        running: true
        command: ["nmcli", "monitor"]
        stdout: SplitParser { onRead: netRefreshDebounce.restart() }
    }

    Timer {
        id: netRefreshDebounce
        interval: 800
        onTriggered: root.refresh()
    }

    // Fallback slow poll (30s) in case monitor misses events
    Timer {
        interval: 30000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
