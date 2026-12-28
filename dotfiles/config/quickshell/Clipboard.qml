import QtQuick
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

        // As tall as what is in it, up to the cap
        readonly property int wanted: Math.min(560, search.height + 16 + Math.max(48, list.contentHeight))
        onWantedChanged: clipboard.cardH = wanted
        Component.onCompleted: clipboard.cardH = wanted

        Root.PanelField {
            id: search
            anchors { top: parent.top; left: parent.left; right: parent.right }
            placeholder: "Search clipboard"
            onTextChanged: { view.selected = 0; list.positionViewAtBeginning() }
            onEscaped: clipboard.close()
            onAccepted: view.use(view.shown[view.selected])
            onMoved: by => view.step(by)
            onRemoved: if (view.shown[view.selected]) Root.ClipStore.remove(view.shown[view.selected].id)

            Root.TextButton {
                visible: Root.ClipStore.entries.length > 0
                text: "Clear"
                onClicked: Root.ClipStore.clear()
            }
        }

        ListView {
            id: list
            anchors { top: search.bottom; left: parent.left; right: parent.right; bottom: parent.bottom; topMargin: 8; bottomMargin: 8 }
            clip: true
            model: view.shown
            boundsBehavior: Flickable.StopAtBounds

            delegate: Item {
                id: row
                required property var modelData
                required property int index
                readonly property bool isSelected: index === view.selected
                width: ListView.view.width
                height: modelData.image ? 112 : 48

                Rectangle {
                    anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                    radius: Root.Theme.radiusMd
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
                    font { pixelSize: Root.Theme.textMd; family: Root.Theme.fontUi }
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
            text: search.text ? "Nothing found" : "Nothing copied yet"
            textFormat: Text.PlainText
            color: Root.Theme.muted
            font { pixelSize: Root.Theme.textMd; family: Root.Theme.fontUi }
        }
    }
}
