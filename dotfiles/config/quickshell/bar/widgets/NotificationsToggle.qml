import Quickshell
import QtQuick
import "../.." as Root

// Click: notification centre. Right click: do not disturb
Item {
    id: notifToggle

    property bool vertical: false
    readonly property var barScreen: QsWindow.window?.screen ?? null

    Component.onCompleted: Root.State.bells = Root.State.bells.concat([notifToggle])
    Component.onDestruction: Root.State.bells = Root.State.bells.filter(b => b !== notifToggle)

    implicitWidth: 24
    implicitHeight: 24

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Root.State.notificationsMuted ? Qt.rgba(0.85, 0.48, 0.55, 0.14)
            : ntMa.containsMouse ? Root.Theme.barHover : "transparent"
        Behavior on color { ColorAnimation { duration: 130 } }
    }

    Text {
        anchors.centerIn: parent
        text: Root.State.notificationsMuted ? "󰂛" : "󰂚"
        color: Root.State.notificationsMuted ? Root.Theme.critical
            : ntMa.containsMouse ? Root.Theme.barAccent : Root.Theme.barSubtext
        font.pixelSize: Root.Theme.iconSize
        font.family: Root.Theme.fontIcon
        Behavior on color { ColorAnimation { duration: 130 } }
    }

    // Something came in during do not disturb
    Rectangle {
        visible: Root.NotifLog.missed > 0
        anchors { right: parent.right; top: parent.top; margins: 3 }
        width: 6; height: 6; radius: 3
        color: Root.Accent.color
    }

    MouseArea {
        id: ntMa
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) Root.State.notificationsMuted = !Root.State.notificationsMuted
            else {
                Root.State.clickedBell = notifToggle
                Root.State.drawerRequested("notifications")
                Root.State.clickedBell = null
            }
        }
    }
}
