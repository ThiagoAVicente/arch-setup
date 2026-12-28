import QtQuick
import "../.." as Root

// Opens the bar colours popout (bar/popouts/ColorsPopout.qml)
Item {
    id: accentButton

    property bool vertical: false
    property bool popoutOpen: false
    signal togglePopout()

    implicitWidth: 24
    implicitHeight: 24

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: accentButton.popoutOpen ? Root.Theme.barAccent
            : abMa.containsMouse ? Root.Theme.barHover : "transparent"
        Behavior on color { ColorAnimation { duration: 130 } }
    }

    Text {
        anchors.centerIn: parent
        text: "󰏘"
        color: accentButton.popoutOpen ? Root.Theme.barInverse
            : abMa.containsMouse ? Root.Accent.color : Root.Theme.barSubtext
        font.pixelSize: Root.Theme.iconSize
        font.family: Root.Theme.fontIcon
        Behavior on color { ColorAnimation { duration: 130 } }
    }

    MouseArea {
        id: abMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: accentButton.togglePopout()
    }
}
