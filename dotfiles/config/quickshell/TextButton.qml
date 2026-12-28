import QtQuick
import "." as Root

// Small quiet button for drawer headers and rows
Rectangle {
    id: button
    property alias text: label.text
    property bool on: false
    signal clicked()

    implicitWidth: label.implicitWidth + 16
    implicitHeight: 24
    radius: Root.Theme.radiusMd
    color: on ? Root.Theme.ink(0.14) : area.containsMouse ? Root.Theme.ink(0.10) : "transparent"
    Behavior on color { ColorAnimation { duration: 120 } }

    Text {
        id: label
        anchors.centerIn: parent
        color: button.on || area.containsMouse ? Root.Theme.bright : Root.Theme.muted
        font { pixelSize: Root.Theme.textSm; family: Root.Theme.fontUi }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
