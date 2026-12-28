import QtQuick
import "../.." as Root

// Opens the displays popout (extend/mirror/one screen, workspace numbers).
// Only shown while another monitor is plugged in.
Item {
    id: root

    property bool vertical: false
    property bool popoutOpen: false
    signal togglePopout()

    visible: Root.Displays.multi
    implicitWidth: visible ? 24 : 0
    implicitHeight: visible ? 24 : 0

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.popoutOpen ? Root.Theme.barAccent
            : dispMa.containsMouse ? Root.Theme.barHover : "transparent"
        Behavior on color { ColorAnimation { duration: 130 } }
    }

    Text {
        anchors.centerIn: parent
        text: "󰍺"
        color: root.popoutOpen ? Root.Theme.barInverse
            : dispMa.containsMouse ? Root.Theme.barAccent : Root.Theme.barSubtext
        font.pixelSize: Root.Theme.iconSize
        font.family: Root.Theme.fontIcon
        Behavior on color { ColorAnimation { duration: 130 } }
    }

    MouseArea {
        id: dispMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.togglePopout()
    }
}
