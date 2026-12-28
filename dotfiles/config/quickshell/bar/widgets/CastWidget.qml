import QtQuick
import "../.." as Root

// While the screen is being shared: what the others see right now. Red with a
// window's title or the whole screen, grey while the dynamic cast shows nothing.
Item {
    id: root
    property bool vertical: false

    readonly property var casts: Root.Niri.casts.filter(c => c.kind === "PipeWire")
    readonly property bool showing: casts.some(c => !c.target.Nothing)
    readonly property string label: {
        const names = casts.filter(c => !c.target.Nothing).map(c => c.target.Output
            ? "Whole screen " + c.target.Output.name
            : Root.Niri.windows[c.target.Window.id]?.title || "A window")
        return names.length ? [...new Set(names)].join(" + ") : "Sharing nothing"
    }

    visible: casts.length > 0
    implicitWidth: vertical ? 24 : row.implicitWidth + 16
    implicitHeight: 24

    Rectangle {
        anchors.fill: parent
        radius: Math.min(width, height) / 2
        color: root.showing ? Qt.rgba(0.85, 0.3, 0.35, 0.16) : Root.Theme.barHover
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.showing ? "󰍹" : "󰶐" // nf-md-monitor, monitor_off
            color: root.showing ? Root.Theme.critical : Root.Theme.barMuted
            font { pixelSize: Root.Theme.iconSize; family: Root.Theme.fontIcon }
        }
        Text {
            visible: !root.vertical
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, 220)
            text: root.label
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: root.showing ? Root.Theme.barText : Root.Theme.barMuted
            font { pixelSize: Root.Theme.textMd; family: Root.Theme.fontUi }
        }
    }
}
