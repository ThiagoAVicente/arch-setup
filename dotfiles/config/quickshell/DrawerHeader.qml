import QtQuick
import QtQuick.Layouts
import "." as Root

// Title row of a panel; children go at its right end
Item {
    id: header
    property string title
    default property alias actions: row.data
    implicitHeight: 52

    RowLayout {
        id: row
        anchors { fill: parent; leftMargin: 20; rightMargin: 14 }
        spacing: 4
        Text {
            text: header.title
            font { pixelSize: Root.Theme.textLg; family: Root.Theme.fontUi; weight: Font.DemiBold }
            color: Root.Theme.text
            Layout.fillWidth: true
        }
    }
    Rectangle {
        anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
        height: 1
        color: Root.Theme.ink(0.06)
    }
}
