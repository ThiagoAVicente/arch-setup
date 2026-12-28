import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import "." as Root

Scope {
    id: launcher
    property bool visible: false
    property int selectedIndex: 0

    // Height follows the results, up to eight of them
    readonly property int searchH: 52
    readonly property int rowH: 48
    readonly property int fullH: searchH + 17 + rowH * Math.max(1, Math.min(8, filteredApps.length))

    function toggle() {
        visible = !visible
        if (visible) {
            searchField.text = ""
            selectedIndex = 0
            searchField.forceActiveFocus()
            // Wayland grants keyboard focus async — retry until the field has it
            focusRetry.attempts = 0
            focusRetry.start()
        } else {
            focusRetry.stop()
        }
    }

    property string searchQuery: ""

    readonly property var allApps: {
        const src = DesktopEntries.applications.values
        const list = []
        for (let i = 0; i < src.length; i++) {
            const e = src[i]
            if (e.noDisplay) continue
            list.push({
                name: e.name || "",
                comment: e.comment || e.genericName || "",
                iconPath: Quickshell.iconPath(e.icon, "application-x-executable"),
                entry: e
            })
        }
        list.sort((a, b) => a.name.localeCompare(b.name))
        return list
    }

    readonly property var filteredApps: {
        const q = searchQuery.toLowerCase()
        if (!q) return allApps.slice(0, 50)
        return allApps.filter(a =>
            a.name.toLowerCase().includes(q) ||
            a.comment.toLowerCase().includes(q)
        ).slice(0, 50)
    }

    function filterApps(query) {
        searchQuery = query
        selectedIndex = 0
    }
    function select(index) {
        selectedIndex = Math.max(0, Math.min(filteredApps.length - 1, index))
        appList.positionViewAtIndex(selectedIndex, ListView.Contain)
    }

    // Reverse of the open wave: content out, surface drains back into the bar
    // Drawer surface, read by shell.qml to morph into the next drawer
    readonly property alias surface: goo

    function close() {
        if (!visible || goo.closing) return
        focusRetry.stop()
        goo.close()
    }

    function launchApp(app) {
        if (!app) return
        if (app.entry) app.entry.execute()
        visible = false
    }

    PanelWindow {
        id: win
        // Open on the focused monitor and stay there (no binding: focus
        // moving while open must not move the drawer)
        Component.onCompleted: screen = Root.BarLayout.focusedScreen()
        visible: launcher.visible
        anchors { top: true; left: true; right: true; bottom: true }
        exclusiveZone: -1
        focusable: true
        color: "transparent"
        // Own namespace: no blur (must match the bar) and no compositor layer anim
        WlrLayershell.namespace: "qs-drawer"
        // Overlay layer so it also shows over fullscreen windows
        WlrLayershell.layer: WlrLayer.Overlay

        onVisibleChanged: if (visible) goo.open()

        Timer {
            id: focusRetry
            property int attempts: 0
            interval: 60; repeat: false
            onTriggered: {
                attempts++
                searchField.forceActiveFocus()
                if (!searchField.activeFocus && attempts < 6) focusRetry.start()
            }
        }

        // Click-away close
        MouseArea {
            anchors.fill: parent
            onClicked: launcher.close()
        }

        Root.LiquidSurface {
            id: goo
            fullW: 580
            fullH: launcher.fullH
            onClosed: launcher.visible = false
        }

        // ── Card ───────────────────────────────────────────────────────────
        // Content only — the Shape above is its surface
        Item {
            id: card
            x: goo.cardX
            y: goo.cardY
            width: goo.fullW
            height: goo.fullH - 1
            opacity: goo.contentOpacity
            clip: true

            MouseArea { anchors.fill: parent; onClicked: {} }

            RowLayout {
                id: searchRow
                anchors { top: parent.top; left: parent.left; right: parent.right; leftMargin: 20; rightMargin: 20 }
                height: launcher.searchH
                spacing: 12

                Text {
                    text: "\u{f0349}"
                    color: Root.Theme.muted
                    font { pixelSize: Root.Theme.iconSize; family: Root.Theme.fontIcon }
                }
                TextInput {
                    id: searchField
                    Layout.fillWidth: true
                    clip: true
                    focus: true
                    color: Root.Theme.text
                    selectionColor: Root.Theme.ink(0.25)
                    font { pixelSize: Root.Theme.textLg; family: Root.Theme.fontUi }

                    onTextChanged: { launcher.filterApps(text); appList.positionViewAtBeginning() }
                    Component.onCompleted: forceActiveFocus()

                    Keys.onEscapePressed: launcher.close()
                    Keys.onReturnPressed: launcher.launchApp(launcher.filteredApps[launcher.selectedIndex])
                    Keys.onEnterPressed: launcher.launchApp(launcher.filteredApps[launcher.selectedIndex])
                    Keys.onUpPressed: launcher.select(launcher.selectedIndex - 1)
                    Keys.onDownPressed: launcher.select(launcher.selectedIndex + 1)
                    Keys.onTabPressed: launcher.select((launcher.selectedIndex + 1) % Math.max(1, launcher.filteredApps.length))

                    Text {
                        visible: !searchField.text
                        text: "Search apps"
                        color: Root.Theme.muted
                        font: searchField.font
                    }
                }
            }
            Rectangle {
                id: line
                anchors { top: searchRow.bottom; left: parent.left; right: parent.right }
                height: 1
                color: Root.Theme.ink(0.06)
            }

            ListView {
                id: appList
                anchors { top: line.bottom; left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8 }
                clip: true
                model: launcher.filteredApps
                boundsBehavior: Flickable.StopAtBounds
                cacheBuffer: 0
                reuseItems: true

                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool isSelected: index === launcher.selectedIndex
                    width: ListView.view.width
                    height: launcher.rowH
                    radius: Root.Theme.radiusMd
                    color: isSelected ? Root.Theme.ink(0.08) : "transparent"

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        // Moved, not entered: a list sliding under a still pointer keeps its selection
                        onPositionChanged: launcher.selectedIndex = row.index
                        onClicked: launcher.launchApp(row.modelData)
                    }
                    Image {
                        id: icon
                        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                        width: 28; height: 28
                        sourceSize: Qt.size(56, 56)
                        source: row.modelData.iconPath || ""
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                    }
                    Text {
                        visible: icon.status !== Image.Ready && icon.status !== Image.Loading
                        anchors.centerIn: icon
                        text: "\u{f08c6}"
                        color: Root.Theme.muted
                        font { pixelSize: Root.Theme.textXl; family: Root.Theme.fontIcon }
                    }
                    Column {
                        anchors { left: icon.right; right: parent.right; leftMargin: 14; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        spacing: 2
                        Text {
                            width: parent.width
                            text: row.modelData.name
                            elide: Text.ElideRight
                            color: Root.Theme.text
                            font { pixelSize: Root.Theme.textMd; family: Root.Theme.fontUi; weight: Font.Medium }
                        }
                        Text {
                            width: parent.width
                            visible: text !== ""
                            text: row.modelData.comment
                            elide: Text.ElideRight
                            color: Root.Theme.muted
                            font { pixelSize: Root.Theme.textSm; family: Root.Theme.fontUi }
                        }
                    }
                }
            }
            Text {
                anchors.centerIn: appList
                visible: launcher.filteredApps.length === 0
                text: "No apps found"
                color: Root.Theme.muted
                font { pixelSize: Root.Theme.textMd; family: Root.Theme.fontUi }
            }
        }
    }
}
