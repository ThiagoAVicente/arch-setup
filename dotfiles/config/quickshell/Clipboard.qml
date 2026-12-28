import QtQuick
import QtQuick.Layouts
import "." as Root

// Clipboard history: type to search, Enter or a click copies it again
Root.Drawer {
    id: clipboard

    body: Item {
        id: view
        property alias focusTarget: search
        property int selected: 0
        readonly property var shown: {
            const q = search.text.trim().toLowerCase()
            if (!q) return Root.ClipStore.entries
            return Root.ClipStore.entries.filter(e => (e.image ? "image imagem" : e.text.toLowerCase()).includes(q))
        }
        onShownChanged: selected = Math.max(0, Math.min(selected, shown.length - 1))

        function use(entry) {
            if (!entry) return
            Root.ClipStore.copy(entry.id)
            clipboard.close()
        }
        function step(by) {
            selected = Math.max(0, Math.min(shown.length - 1, selected + by))
            list.positionViewAtIndex(selected, ListView.Contain)
        }

        Root.DrawerHeader {
            id: header
            anchors { top: parent.top; left: parent.left; right: parent.right }
            icon: "󰅍"
            title: "CLIPBOARD"
            Text {
                text: view.shown.length
                font { pixelSize: 11; family: Root.Theme.fontFamily }
                color: Root.Theme.muted
            }
            Root.TextButton {
                visible: Root.ClipStore.entries.length > 0
                text: "Clear"
                onClicked: Root.ClipStore.clear()
            }
        }

        ListView {
            id: list
            anchors { top: header.bottom; left: parent.left; right: parent.right; bottom: searchArea.top; topMargin: 4; bottomMargin: 4 }
            clip: true
            model: view.shown
            // Newest next to the search field, like the launcher
            verticalLayoutDirection: ListView.BottomToTop
            boundsBehavior: Flickable.StopAtBounds

            delegate: Item {
                id: row
                required property var modelData
                required property int index
                readonly property bool isSelected: index === view.selected
                width: ListView.view.width
                height: modelData.image ? 112 : 46

                Rectangle {
                    anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                    radius: 10
                    color: row.isSelected ? Root.Theme.ink(0.07) : "transparent"
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPositionChanged: view.selected = row.index
                    onClicked: view.use(row.modelData)
                }
                Image {
                    visible: row.modelData.image
                    anchors { left: parent.left; leftMargin: 20; verticalCenter: parent.verticalCenter }
                    width: Math.min(implicitWidth, row.width - 80)
                    height: 96
                    horizontalAlignment: Image.AlignLeft
                    source: row.modelData.image ? "file://" + row.modelData.path : ""
                    sourceSize.height: 192
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                }
                Text {
                    visible: !row.modelData.image
                    anchors { left: parent.left; right: remove.left; leftMargin: 20; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    text: (row.modelData.text ?? "").trim().replace(/\s+/g, " ").slice(0, 300)
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    maximumLineCount: 2
                    wrapMode: Text.Wrap
                    color: row.isSelected ? Root.Theme.bright : Root.Theme.text
                    font { pixelSize: 12; family: Root.Theme.fontFamily }
                }
                Root.TextButton {
                    id: remove
                    anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                    opacity: row.isSelected ? 1 : 0
                    text: "󰅖"
                    onClicked: Root.ClipStore.remove(row.modelData.id)
                }
            }
        }
        Text {
            anchors.centerIn: list
            visible: view.shown.length === 0
            text: search.text ? "No results for \"" + search.text + "\"" : "Nothing copied yet"
            textFormat: Text.PlainText
            color: Root.Theme.muted
            font { pixelSize: 12; family: Root.Theme.fontFamily }
        }

        Item {
            id: searchArea
            anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
            height: 60
            Rectangle {
                anchors { top: parent.top; left: parent.left; right: parent.right }
                height: 1
                color: search.activeFocus ? Root.Theme.focusRing : Root.Theme.ink(0.06)
            }
            RowLayout {
                anchors { fill: parent; leftMargin: 18; rightMargin: 18 }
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
                    font { pixelSize: 15; family: Root.Theme.fontFamily; weight: Font.Light }
                    onTextChanged: { view.selected = 0; list.positionViewAtBeginning() }
                    Keys.onReturnPressed: view.use(view.shown[view.selected])
                    Keys.onEnterPressed: view.use(view.shown[view.selected])
                    Keys.onUpPressed: view.step(1)
                    Keys.onDownPressed: view.step(-1)
                    Keys.onPressed: event => {
                        if (event.key !== Qt.Key_Delete || !(event.modifiers & Qt.ShiftModifier)) return
                        const entry = view.shown[view.selected]
                        if (entry) Root.ClipStore.remove(entry.id)
                        event.accepted = true
                    }
                    Text {
                        visible: !search.text
                        text: "Search clipboard..."
                        color: Root.Theme.muted
                        font: search.font
                    }
                }
                Text {
                    text: "↵ copy   ⇧Del remove"
                    color: Root.Theme.muted
                    font { pixelSize: 10; family: Root.Theme.fontFamily }
                }
            }
        }
    }
}
