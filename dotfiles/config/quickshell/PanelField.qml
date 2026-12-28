import QtQuick
import QtQuick.Layouts
import "." as Root

// The line you type in at the top of a panel; children go at its right end
FocusScope {
    id: field
    property string icon: "\u{f0349}" // md-magnify
    property string placeholder
    property alias text: input.text
    default property alias actions: row.data

    signal accepted()
    signal escaped()
    // Up, down, and Tab unless it completes
    signal moved(int by)
    property bool tabCompletes: false
    signal completed()
    // Shift+Delete
    signal removed()

    implicitHeight: 52

    RowLayout {
        id: row
        anchors { fill: parent; leftMargin: 20; rightMargin: 14 }
        spacing: 12
        Text {
            text: field.icon
            color: Root.Theme.muted
            font { pixelSize: Root.Theme.iconSize; family: Root.Theme.fontIcon }
        }
        TextInput {
            id: input
            Layout.fillWidth: true
            focus: true
            clip: true
            color: Root.Theme.text
            selectionColor: Root.Theme.ink(0.25)
            font { pixelSize: Root.Theme.textLg; family: Root.Theme.fontUi }
            Keys.onPressed: event => {
                event.accepted = true
                if (event.key === Qt.Key_Escape) field.escaped()
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) field.accepted()
                else if (event.key === Qt.Key_Up) field.moved(-1)
                else if (event.key === Qt.Key_Tab && field.tabCompletes) field.completed()
                else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab) field.moved(1)
                else if (event.key === Qt.Key_Delete && event.modifiers & Qt.ShiftModifier) field.removed()
                else event.accepted = false
            }
            Text {
                visible: !input.text
                text: field.placeholder
                color: Root.Theme.muted
                font: input.font
            }
        }
    }
    Rectangle {
        anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
        height: 1
        color: Root.Theme.ink(0.06)
    }
}
