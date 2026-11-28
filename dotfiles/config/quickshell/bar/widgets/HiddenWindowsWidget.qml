import QtQuick
import "../.." as Root

// Eye-off and how many windows are hidden from screenshots and screen sharing
// (Root.HiddenWindows). Only shown while at least one is.
Item {
    id: root
    property bool vertical: false

    visible: Root.HiddenWindows.count > 0
    implicitWidth: vertical ? 28 : row.implicitWidth + 16
    implicitHeight: vertical ? col.implicitHeight + 10 : 24

    Rectangle {
        anchors.fill: parent
        radius: Math.min(width, height) / 2
        color: Root.Theme.barHover
    }

    Row {
        id: row
        visible: !root.vertical
        anchors.centerIn: parent
        spacing: 5
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "󰈉"
            color: Root.Theme.barAccent
            font.family: Root.Theme.fontFamily
            font.pixelSize: 14
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Root.HiddenWindows.count
            color: Root.Theme.barText
            font.family: Root.Theme.fontMono
            font.pixelSize: 12
        }
    }

    Column {
        id: col
        visible: root.vertical
        anchors.centerIn: parent
        spacing: 2
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "󰈉"
            color: Root.Theme.barAccent
            font.family: Root.Theme.fontFamily
            font.pixelSize: 14
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Root.HiddenWindows.count
            color: Root.Theme.barText
            font.family: Root.Theme.fontMono
            font.pixelSize: 9
        }
    }
}
