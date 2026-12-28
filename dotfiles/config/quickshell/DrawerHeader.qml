import QtQuick
import QtQuick.Layouts
import "." as Root

// Title row of a drawer; children go at its right end
Item {
    id: header
    property string icon
    property string title
    default property alias actions: row.data
    height: 44

    RowLayout {
        id: row
        anchors { fill: parent; leftMargin: 18; rightMargin: 18 }
        spacing: 10
        Text {
            text: header.icon
            font { pixelSize: 13; family: Root.Theme.fontFamily }
            color: Root.Theme.subtext
        }
        Text {
            text: header.title
            font { pixelSize: 10; letterSpacing: 2; family: Root.Theme.fontFamily }
            color: Root.Theme.muted
            Layout.fillWidth: true
        }
    }
    Rectangle {
        anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
        height: 1
        color: Root.Theme.ink(0.06)
    }
}
