import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import "." as Root
import "keybinds.js" as Binds

// Command palette of niri's keybinds, in the middle of the screen: type to
// search by name or keys, Enter or a click runs it
Scope {
    id: menu
    property bool visible: false
    property int selected: 0
    property var binds: []
    readonly property var shown: Binds.search(binds, search.text)

    function toggle() { visible = !visible }
    function step(by) {
        selected = Math.max(0, Math.min(shown.length - 1, selected + by))
        list.positionViewAtIndex(selected, ListView.Contain)
    }
    function run(bind) {
        if (!bind) return
        // Once the palette is off the screen, or a screenshot would have it
        Quickshell.execDetached(["sh", "-c", "sleep 0.2; name=$1; shift; exec niri msg action \"$name\" -- \"$@\"", "sh"].concat(bind.action))
        visible = false
    }

    // Read on every opening, as the palette is rebuilt each time
    FileView {
        path: Quickshell.env("HOME") + "/.config/niri/config.kdl"
        onLoaded: { menu.binds = Binds.parse(text()); console.info("DBG", Binds.search.toString().includes("indexOf"), menu.shown.slice(0,3).map(b => b.title), menu.binds.slice(0,3).map(b => b.title), menu.selected) }
    }

    PanelWindow {
        Component.onCompleted: screen = Root.BarLayout.focusedScreen()
        visible: menu.visible
        anchors { top: true; bottom: true; left: true; right: true }
        exclusiveZone: -1
        focusable: true
        color: "transparent"
        WlrLayershell.namespace: "qs-overlay"
        WlrLayershell.layer: WlrLayer.Overlay
        BackgroundEffect.blurRegion: Region {
            x: card.x; y: card.y; width: card.width; height: card.height
            radius: card.radius
        }
        onVisibleChanged: if (visible) { focusRetry.tries = 0; focusRetry.start() }

        // Wayland grants keyboard focus async: ask until the field has it
        Timer {
            id: focusRetry
            property int tries: 0
            interval: 60
            onTriggered: {
                search.forceActiveFocus()
                if (!search.activeFocus && ++tries < 6) start()
            }
        }

        MouseArea { anchors.fill: parent; onClicked: menu.visible = false }

        Rectangle {
            id: card
            anchors.centerIn: parent
            width: 640
            height: 480
            radius: Root.Theme.radiusLg
            color: Root.Theme.panelFrost
            border { width: 1; color: Root.Theme.hairline }

            MouseArea { anchors.fill: parent }

            RowLayout {
                id: searchRow
                anchors { top: parent.top; left: parent.left; right: parent.right; leftMargin: 20; rightMargin: 20 }
                height: 56
                spacing: 12
                Text {
                    text: "\u{f002}"
                    color: search.text ? Root.Theme.accent : Root.Theme.muted
                    font { pixelSize: 15; family: Root.Theme.fontFamily }
                }
                TextInput {
                    id: search
                    Layout.fillWidth: true
                    clip: true
                    color: Root.Theme.text
                    selectionColor: Root.Theme.ink(0.25)
                    font { pixelSize: 16; family: Root.Theme.fontFamily; weight: Font.Light }
                    onTextChanged: { menu.selected = 0; list.positionViewAtBeginning() }
                    Keys.onEscapePressed: menu.visible = false
                    Keys.onReturnPressed: menu.run(menu.shown[menu.selected])
                    Keys.onEnterPressed: menu.run(menu.shown[menu.selected])
                    Keys.onUpPressed: menu.step(-1)
                    Keys.onDownPressed: menu.step(1)
                    Text {
                        visible: !search.text
                        text: "Search keybinds..."
                        color: Root.Theme.muted
                        font: search.font
                    }
                }
                Text {
                    text: "↵ run"
                    color: Root.Theme.muted
                    font { pixelSize: 10; family: Root.Theme.fontFamily }
                }
            }
            Rectangle {
                id: line
                anchors { top: searchRow.bottom; left: parent.left; right: parent.right }
                height: 1
                color: Root.Theme.ink(0.08)
            }

            ListView {
                id: list
                anchors { top: line.bottom; left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8 }
                clip: true
                model: menu.shown
                boundsBehavior: Flickable.StopAtBounds

                delegate: Rectangle {
                    id: row
                    Component.onCompleted: if (index < 2) console.info("DBG row", index, menu, menu.selected, isSelected, color)
                    required property var modelData
                    required property int index
                    readonly property bool isSelected: index === menu.selected
                    width: ListView.view.width
                    height: 38
                    radius: 10
                    color: isSelected ? Root.Theme.ink(0.09) : "transparent"

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: menu.selected = row.index
                        onClicked: menu.run(row.modelData)
                    }
                    Text {
                        anchors { left: parent.left; right: caps.left; leftMargin: 14; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        text: row.modelData.title
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: row.isSelected ? Root.Theme.bright : Root.Theme.text
                        font { pixelSize: 13; family: Root.Theme.fontFamily }
                    }
                    Row {
                        id: caps
                        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        spacing: 4
                        Repeater {
                            model: row.modelData.keys
                            Rectangle {
                                required property string modelData
                                width: Math.max(24, cap.implicitWidth + 14)
                                height: 22
                                radius: 6
                                color: Root.Theme.ink(0.07)
                                border { width: 1; color: Root.Theme.ink(0.12) }
                                Text {
                                    id: cap
                                    anchors.centerIn: parent
                                    text: parent.modelData
                                    color: Root.Theme.subtext
                                    font { pixelSize: 11; family: Root.Theme.fontFamily }
                                }
                            }
                        }
                    }
                }
            }
            Text {
                anchors.centerIn: list
                visible: menu.shown.length === 0
                text: "No keybind for \"" + search.text + "\""
                textFormat: Text.PlainText
                color: Root.Theme.muted
                font { pixelSize: 12; family: Root.Theme.fontFamily }
            }
        }
    }
}
