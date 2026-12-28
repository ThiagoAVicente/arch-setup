import QtQuick
import "../.." as Root

// Bar icon that opens or closes one of shell.qml's drawers and menus
Item {
    id: button
    required property string icon
    required property string opens

    implicitWidth: 24
    implicitHeight: 24

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: area.containsMouse ? Root.Theme.barHover : "transparent"
        Behavior on color { ColorAnimation { duration: 130 } }
    }
    Text {
        anchors.centerIn: parent
        text: button.icon
        color: area.containsMouse ? Root.Theme.barAccent : Root.Theme.barSubtext
        font { pixelSize: Root.Theme.iconSize; family: Root.Theme.fontIcon }
        Behavior on color { ColorAnimation { duration: 130 } }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Root.State.drawerRequested(button.opens)
    }
}
