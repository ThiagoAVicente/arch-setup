import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "." as Root
import "duedate.js" as DueDate

Scope {
    id: todo
    property bool visible: false
    readonly property int rowH: 44
    property var items: []
    property var displayItems: []

    // ~/.cache is disposable — todos live in XDG data. Older versions kept
    // them in ~/.cache; that file is migrated on first load.
    readonly property string _home: Quickshell.env("HOME") || ""
    readonly property string storePath:
        (Quickshell.env("XDG_DATA_HOME") || _home + "/.local/share") + "/quickshell/todo.json"
    readonly property string legacyPath: _home + "/.cache/quickshell-todo.json"

    readonly property color cRed:     Root.Theme.critical
    readonly property color cText:    Root.Theme.text
    readonly property color cSubtext: Root.Theme.subtext
    readonly property color cMuted:   Root.Theme.muted

    function toggle() {
        visible = !visible
        if (visible) {
            inputField.text = ""
            inputField.forceActiveFocus()
        }
    }

    // Drawer surface, read by shell.qml to morph into the next drawer
    readonly property alias surface: goo

    // Animated close: content out, surface drains back into the bar
    function close() {
        if (!visible || goo.closing) return
        goo.close()
    }

    // ── Storage ────────────────────────────────────────────────────────────
    // FileView reads/writes directly (no shell processes). Writes are atomic
    // and blocking, so nothing is lost when the drawer unloads right after an
    // edit. watchChanges picks up edits made to the file from elsewhere.
    function applyJson(text) {
        try {
            const parsed = JSON.parse(text || "[]")
            if (!Array.isArray(parsed)) return
            if (JSON.stringify(parsed) === JSON.stringify(todo.items)) return
            todo.items = parsed
        } catch (e) {
            console.warn("todo: ignoring unparsable", todo.storePath, e)
            return
        }
        todo.rebuildDisplay()
    }

    function save() {
        store.setText(JSON.stringify(items))
    }

    FileView {
        id: store
        path: todo.storePath
        blockLoading: true
        blockWrites: true
        atomicWrites: true
        watchChanges: true
        printErrors: false
        onLoaded: todo.applyJson(text())
        onFileChanged: reload()
        onLoadFailed: err => {
            if (err !== FileViewError.FileNotFound) return
            // First run on the new path: carry over the old ~/.cache file
            const old = legacy.text()
            if (old) {
                todo.applyJson(old)
                todo.save()
            }
        }
    }

    FileView {
        id: legacy
        path: todo.legacyPath
        blockLoading: true
        printErrors: false
    }

    function dueInfo(iso) {
        if (!iso) return { label: "", color: cMuted, days: Infinity }
        const today = new Date(); today.setHours(0, 0, 0, 0)
        const d = new Date(iso + "T00:00:00")
        const days = Math.round((d - today) / 86400000)
        let label
        if (days < 0) label = "overdue " + (-days) + "d"
        else if (days === 0) label = "today"
        else if (days === 1) label = "tomorrow"
        else if (days < 7) label = days + "d"
        // Day first, like the bar's date; the year only when it isn't this one
        else label = Qt.formatDate(d, d.getFullYear() === today.getFullYear() ? "dd/MM" : "dd/MM/yy")
        let color = cMuted
        if (days < 0) color = cRed
        else if (days <= 2) color = Qt.color("#f9e2af")
        else color = cSubtext
        return { label, color, days }
    }

    function rebuildDisplay() {
        const arr = items.map((it, i) => ({
            text: it.text,
            done: !!it.done,
            due: it.due || null,
            _i: i
        }))
        arr.sort((a, b) => {
            if (a.done !== b.done) return a.done ? 1 : -1
            const ad = a.due ? Date.parse(a.due + "T00:00:00") : Infinity
            const bd = b.due ? Date.parse(b.due + "T00:00:00") : Infinity
            if (ad !== bd) return ad - bd
            return a._i - b._i
        })
        displayItems = arr
    }

    function addItem(raw) {
        const parsed = DueDate.parse(raw)
        if (!parsed.text) return
        const next = items.slice()
        next.push({ text: parsed.text, done: false, due: parsed.due })
        items = next
        rebuildDisplay()
        save()
    }

    function toggleItem(index) {
        if (index < 0 || index >= items.length) return
        const next = items.slice()
        next[index] = Object.assign({}, next[index], { done: !next[index].done })
        items = next
        rebuildDisplay()
        save()
    }

    function deleteItem(index) {
        if (index < 0 || index >= items.length) return
        const next = items.slice()
        next.splice(index, 1)
        items = next
        rebuildDisplay()
        save()
    }

    function clearDone() {
        items = items.filter(it => !it.done)
        rebuildDisplay()
        save()
    }

    PanelWindow {
        id: win
        // Open on the focused monitor and stay there (no binding: focus
        // moving while open must not move the drawer)
        Component.onCompleted: screen = Root.BarLayout.focusedScreen()
        visible: todo.visible
        anchors { top: true; left: true; right: true; bottom: true }
        exclusiveZone: -1
        focusable: true
        color: "transparent"
        // Own namespace: no blur (must match the bar) and no compositor layer anim
        WlrLayershell.namespace: "qs-drawer"
        // Overlay layer so it also shows over fullscreen windows
        WlrLayershell.layer: WlrLayer.Overlay

        onVisibleChanged: if (visible) goo.open()

        // Click-away close
        MouseArea {
            anchors.fill: parent
            onClicked: todo.close()
        }

        Root.LiquidSurface {
            id: goo
            fullW: 520
            fullH: Math.min(560, inputField.height + 16 + todo.rowH * Math.max(1, card.suggestions.length || todo.items.length))
            onClosed: todo.visible = false
        }

        // Content only — the LiquidSurface is its surface
        Item {
            id: card
            x: goo.cardX
            y: goo.cardY
            width: goo.fullW
            height: goo.fullH - 1
            opacity: goo.contentOpacity
            clip: true

            // Dates for the @ being typed, in place of the tasks meanwhile
            readonly property var suggestions: DueDate.suggest(inputField.text)
            property int suggested: 0
            function complete(index) { inputField.text = DueDate.complete(inputField.text, suggestions[index].token) }

            MouseArea { anchors.fill: parent; onClicked: {} }

            Root.PanelField {
                id: inputField
                anchors { top: parent.top; left: parent.left; right: parent.right }
                focus: true
                icon: "\u{f0415}" // md-plus
                placeholder: "Add a task"
                onEscaped: todo.close()
                tabCompletes: true
                onTextChanged: card.suggested = 0
                onMoved: by => card.suggested = Math.max(0, Math.min(card.suggestions.length - 1, card.suggested + by))
                onCompleted: if (card.suggestions.length) card.complete(card.suggested)
                // Takes the suggestion too, once there is a task to go with it
                onAccepted: {
                    if (card.suggestions.length) card.complete(card.suggested)
                    if (/^\s*@\S*$/.test(text)) return
                    todo.addItem(text)
                    text = ""
                }

                Text {
                    visible: !inputField.text && !todo.items.some(it => it.done)
                    text: "@ sets a date"
                    color: Root.Theme.muted
                    font { pixelSize: Root.Theme.textSm; family: Root.Theme.fontUi }
                }
                Root.TextButton {
                    visible: todo.items.some(it => it.done)
                    text: "Clear done"
                    onClicked: todo.clearDone()
                }
            }

            // ── List ───────────────────────────────────────────────────────
            Item {
                id: listArea
                anchors {
                    top: inputField.bottom
                    left: parent.left
                    right: parent.right
                    bottom: parent.bottom
                }

                Text {
                    anchors.centerIn: parent
                    visible: todo.items.length === 0 && !card.suggestions.length
                    text: "Nothing to do"
                    font.family: Root.Theme.fontUi; font.pixelSize: Root.Theme.textMd
                    color: todo.cMuted
                }

                Column {
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
                    Repeater {
                        model: card.suggestions
                        Rectangle {
                            id: option
                            required property var modelData
                            required property int index
                            width: parent.width
                            height: todo.rowH
                            radius: Root.Theme.radiusMd
                            color: index === card.suggested ? Root.Theme.ink(0.08) : "transparent"

                            Text {
                                anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                                text: "@" + option.modelData.token
                                color: todo.cText
                                font { pixelSize: Root.Theme.textMd; family: Root.Theme.fontUi }
                            }
                            Text {
                                anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                                text: Qt.formatDate(new Date(option.modelData.due + "T00:00:00"), "ddd d MMM yyyy")
                                color: todo.cMuted
                                font { pixelSize: Root.Theme.textMd; family: Root.Theme.fontUi }
                            }
                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onPositionChanged: card.suggested = option.index
                                onClicked: card.complete(option.index)
                            }
                        }
                    }
                }

                ListView {
                    id: list
                    visible: !card.suggestions.length
                    anchors { fill: parent; topMargin: 8; bottomMargin: 8 }
                    clip: true
                    spacing: 0
                    model: todo.displayItems
                    boundsBehavior: Flickable.StopAtBounds
                    cacheBuffer: 0
                    reuseItems: true

                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AsNeeded
                        width: 2
                        anchors.right: parent.right
                        anchors.rightMargin: 3
                        opacity: list.moving ? 1.0 : 0.0
                        contentItem: Rectangle { radius: 1; color: Root.Theme.ink(0.18) }
                        background: Item {}
                    }

                    delegate: Item {
                        id: row
                        required property var modelData
                        required property int index
                        width: ListView.view.width
                        height: todo.rowH
                        readonly property alias hovered: hover.hovered
                        HoverHandler { id: hover }

                        Rectangle {
                            anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                            radius: Root.Theme.radiusMd
                            color: row.hovered ? Root.Theme.ink(0.045) : "transparent"
                            Behavior on color { ColorAnimation { duration: 120 } }
                        }

                        RowLayout {
                            anchors { fill: parent; leftMargin: 18; rightMargin: 14 }
                            spacing: 12

                            // Circular checkbox — outline open, fills white when done
                            Rectangle {
                                id: checkCircle
                                Layout.preferredWidth: 17
                                Layout.preferredHeight: 17
                                radius: width / 2
                                color: row.modelData.done ? Root.Theme.text : "transparent"
                                border.color: row.modelData.done ? Root.Theme.text
                                    : cbMa.containsMouse ? Root.Theme.ink(0.6) : Root.Theme.ink(0.28)
                                border.width: 1
                                Behavior on color { ColorAnimation { duration: 150 } }
                                Behavior on border.color { ColorAnimation { duration: 150 } }

                                Text {
                                    id: checkMark
                                    anchors.centerIn: parent
                                    text: "\u{f012c}"
                                    font.pixelSize: 9
                                    font.family: Root.Theme.fontIcon
                                    color: Root.Theme.panelSolid
                                    visible: row.modelData.done
                                    scale: row.modelData.done ? 1 : 0.4
                                    Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                }
                                MouseArea {
                                    id: cbMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: todo.toggleItem(row.modelData._i)
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: row.modelData.text
                                color: row.modelData.done ? todo.cMuted : todo.cText
                                font.pixelSize: Root.Theme.textMd
                                font.family: Root.Theme.fontUi
                                font.strikeout: row.modelData.done
                                elide: Text.ElideRight

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: todo.toggleItem(row.modelData._i)
                                }
                            }

                            Rectangle {
                                readonly property var info: todo.dueInfo(row.modelData.due)
                                visible: !!row.modelData.due
                                Layout.preferredHeight: 20
                                Layout.preferredWidth: dueLabel.implicitWidth + 16
                                radius: Root.Theme.radiusMd
                                color: row.modelData.done
                                    ? Root.Theme.ink(0.04)
                                    : Qt.rgba(info.color.r, info.color.g, info.color.b, 0.10)

                                Text {
                                    id: dueLabel
                                    anchors.centerIn: parent
                                    text: parent.info.label
                                    font.pixelSize: Root.Theme.textSm
                                    font.family: Root.Theme.fontUi
                                    color: row.modelData.done ? todo.cMuted : parent.info.color
                                }
                            }

                            Rectangle {
                                opacity: row.hovered ? 1 : 0
                                Layout.preferredWidth: 24
                                Layout.preferredHeight: 24
                                radius: 12
                                color: delMouse.containsMouse
                                    ? Qt.rgba(0.85, 0.48, 0.55, 0.14)
                                    : "transparent"

                                Text {
                                    anchors.centerIn: parent
                                    text: "\u{f0156}"
                                    font.pixelSize: Root.Theme.iconSize
                                    font.family: Root.Theme.fontIcon
                                    color: delMouse.containsMouse ? todo.cRed : todo.cMuted
                                }
                                MouseArea {
                                    id: delMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: todo.deleteItem(row.modelData._i)
                                }
                            }
                        }
                    }
                }
            }
        }

    }
}
