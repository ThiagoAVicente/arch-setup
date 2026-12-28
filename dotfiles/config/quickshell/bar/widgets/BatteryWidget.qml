import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../.." as Root

Item {
    id: root

    property bool vertical: false

    property int percentage: 0
    property bool charging: false
    property int lastPct: 100
    readonly property var notifyThresholds: [30, 20, 10]

    onPercentageChanged: {
        if (charging) { lastPct = percentage; return }
        for (const t of notifyThresholds) {
            if (lastPct > t && percentage <= t) {
                const urgency = t <= 10 ? "critical" : t <= 20 ? "normal" : "low"
                Quickshell.execDetached([
                    "notify-send", "-a", "battery", "-u", urgency,
                    "-i", "battery-caution",
                    "Battery " + t + "%",
                    "Plug in soon."
                ])
            }
        }
        lastPct = percentage
    }

    visible: percentage > 0 || charging

    // Horizontal: wide pill around icon + number; Vertical: narrower taller pill
    implicitWidth: vertical ? 30 : hRow.implicitWidth + 14
    implicitHeight: vertical ? vCol.implicitHeight + 10 : 24

    Rectangle {
        anchors.fill: parent
        radius: root.vertical ? 10 : height / 2
        color: batMa.containsMouse ? Root.Theme.barHover : "transparent"
        Behavior on color { ColorAnimation { duration: 130 } }
    }

    // ── Horizontal: icon + number side by side ────────────────────────────
    RowLayout {
        id: hRow
        visible: !root.vertical
        anchors.centerIn: parent
        spacing: 6

        Text {
            text: Root.IconMaps.batteryIcon(root.percentage, root.charging)
            color: {
                if (root.charging) return Root.Theme.ok
                if (root.percentage <= 10) return Root.Theme.critical
                if (root.percentage <= 20) return Root.Theme.alert
                return batMa.containsMouse ? Root.Theme.barAccent : Root.Theme.barSubtext
            }
            font.family: Root.Theme.fontIcon
            font.pixelSize: Root.Theme.iconSize
            Behavior on color { ColorAnimation { duration: 300 } }
        }

        Text {
            text: root.percentage
            color: root.percentage <= 20 && !root.charging ? Root.Theme.critical
                : batMa.containsMouse ? Root.Theme.barSubtext : Root.Theme.barMuted
            font.family: Root.Theme.fontUi
            font.features: Root.Theme.tabular
            font.pixelSize: Root.Theme.textMd
            Behavior on color { ColorAnimation { duration: 300 } }
        }
    }

    // ── Vertical: icon on top, number below ──────────────────────────────
    Column {
        id: vCol
        visible: root.vertical
        anchors.centerIn: parent
        spacing: 3

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Root.IconMaps.batteryIcon(root.percentage, root.charging)
            color: {
                if (root.charging) return Root.Theme.ok
                if (root.percentage <= 10) return Root.Theme.critical
                if (root.percentage <= 20) return Root.Theme.alert
                return batMa.containsMouse ? Root.Theme.barAccent : Root.Theme.barSubtext
            }
            font.family: Root.Theme.fontIcon
            font.pixelSize: Root.Theme.iconSize
            Behavior on color { ColorAnimation { duration: 300 } }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.percentage
            color: root.percentage <= 20 && !root.charging ? Root.Theme.critical
                : batMa.containsMouse ? Root.Theme.barSubtext : Root.Theme.barMuted
            font.family: Root.Theme.fontUi
            font.features: Root.Theme.tabular
            font.pixelSize: Root.Theme.textSm
            Behavior on color { ColorAnimation { duration: 300 } }
        }
    }

    // Read capacity + status in one shot
    Process {
        id: batteryCheck
        command: ["sh", "-c",
            "p=$(cat /sys/class/power_supply/BAT0/capacity 2>/dev/null || echo 0);" +
            "s=$(cat /sys/class/power_supply/BAT0/status 2>/dev/null || echo Discharging);" +
            "echo \"$p $s\""]
        running: true
        stdout: SplitParser {
            onRead: data => {
                const parts = data.trim().split(" ")
                if (parts.length < 2) return
                root.percentage = parseInt(parts[0]) || 0
                root.charging = parts[1] === "Charging"
            }
        }
    }

    Timer {
        interval: 30000; running: true; repeat: true
        onTriggered: batteryCheck.running = true
    }

    MouseArea {
        id: batMa; anchors.fill: parent; hoverEnabled: true
    }
}
