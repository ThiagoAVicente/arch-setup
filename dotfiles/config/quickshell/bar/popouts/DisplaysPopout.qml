pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import "../.." as Root

// Displays: extend (and which side the other screen is on) / mirror / one
// screen only (Root.Displays), and the
// workspace number drawer on unfocused monitors (bar/popouts/WorkspaceTag.qml).
// Same drawer surface and placement as BluetoothPopout.
PanelWindow {
    id: root

    required property bool isOpen
    required property bool anchorLeft
    // Owner of popoutSurface/popoutScreen, shared by all bar popouts
    required property var hub

    signal closeRequested()

    // Lazily created already open, so the first open has no change signal
    Component.onCompleted: if (isOpen) isOpenChanged()
    onIsOpenChanged: {
        if (isOpen) {
            shown = true
            // Switching popouts on the same screen: grow out of the open one
            const prev = hub.popoutSurface
            const swap = prev && prev !== goo && hub.popoutSurfaceScreen === root.screen
                && prev.revealH > 0
            goo.fromW = swap ? Math.round(prev.revealW) : 0
            goo.fromH = swap ? Math.round(prev.revealH) : 0
            if (swap) prev.handOff(goo.fullW, goo.fullH)
            hub.popoutSurface = goo
            hub.popoutSurfaceScreen = root.screen
            goo.open()
        } else {
            goo.close()
        }
    }

    // Stays mapped while the surface drains back into the bar
    property bool shown: false
    visible: shown
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "qs-drawer"
    WlrLayershell.layer: WlrLayer.Overlay

    readonly property string barEdge: Root.BarLayout.dockEdgeOf(screen?.name ?? "")
    readonly property bool barVertical: Root.BarLayout.isVertical(barEdge)
    readonly property int endInset: Root.Theme.frameWidth + Root.Theme.barThickness / 2
    anchors {
        top: barEdge === "top"
        bottom: barVertical || barEdge === "bottom"
        left: barVertical ? barEdge === "left" : anchorLeft
        right: barVertical ? barEdge === "right" : !anchorLeft
    }
    margins.left: !barVertical && anchorLeft ? endInset : 0
    margins.right: !barVertical && !anchorLeft ? endInset : 0
    margins.bottom: barVertical ? endInset : 0

    implicitWidth: barVertical ? goo.topY + goo.fullW + 72 : goo.fullW + 40
    implicitHeight: barVertical ? goo.fullH + 40 : goo.topY + goo.fullH + 72
    mask: Region { item: card }

    Root.LiquidSurface {
        id: goo
        alongOffset: root.barVertical
            ? (root.screen?.height ?? 0) - root.endInset - root.implicitHeight
            : root.anchorLeft ? root.endInset : (root.screen?.width ?? 0) - root.endInset - root.implicitWidth
        fullW: 260
        fullH: card.height + 1
        onClosed: root.shown = false
    }

    Item {
        id: card

        x: goo.cardX
        y: goo.cardY
        width: goo.fullW
        height: mainCol.implicitHeight + 20
        opacity: goo.contentOpacity

        ColumnLayout {
            id: mainCol
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
            spacing: 4

            Text {
                Layout.topMargin: 4
                Layout.bottomMargin: 4
                text: "Displays"
                color: Root.Theme.text; font.family: Root.Theme.fontUi
                font.pixelSize: Root.Theme.textMd; font.weight: Font.Medium
            }

            Repeater {
                model: [
                    { mode: "extend",   icon: "󰍺", label: "Extend" },
                    { mode: "mirror",   icon: "󰆏", label: "Mirror" },
                    { mode: "laptop",   icon: "󰌢", label: "Laptop only" },
                    { mode: "external", icon: "󰍹", label: "External only" }
                ]
                delegate: ModeRow {
                    required property var modelData
                    Layout.fillWidth: true
                    iconText: modelData.icon
                    label: modelData.label
                    selected: Root.Displays.mode === modelData.mode
                    onClicked: Root.Displays.setMode(modelData.mode)
                }
            }

            // Extend: which side of the laptop the other monitor sits on
            RowLayout {
                visible: Root.Displays.mode === "extend"
                Layout.fillWidth: true; Layout.topMargin: 2
                spacing: 4

                Text {
                    Layout.fillWidth: true
                    Layout.leftMargin: 10
                    text: "Other screen"
                    color: Root.Theme.muted; font.family: Root.Theme.fontUi; font.pixelSize: Root.Theme.textSm
                }

                Repeater {
                    model: [
                        { side: "left",  icon: "󰁍" },
                        { side: "above", icon: "󰁝" },
                        { side: "below", icon: "󰁅" },
                        { side: "right", icon: "󰁔" }
                    ]
                    delegate: Item {
                        id: sideBtn
                        required property var modelData
                        readonly property bool selected: Root.Displays.side === modelData.side
                        implicitWidth: 28; implicitHeight: 26

                        Rectangle {
                            anchors.fill: parent; radius: Root.Theme.radiusMd
                            color: sideBtn.selected ? Root.Theme.text
                                : sideMa.containsMouse ? Root.Theme.surface2 : "transparent"
                            Behavior on color { ColorAnimation { duration: 150 } }
                        }
                        Text {
                            anchors.centerIn: parent
                            text: sideBtn.modelData.icon
                            color: sideBtn.selected ? Root.Theme.bg : Root.Theme.subtext
                            font.family: Root.Theme.fontIcon; font.pixelSize: Root.Theme.iconSize
                        }
                        MouseArea {
                            id: sideMa; anchors.fill: parent; hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Root.Displays.setSide(sideBtn.modelData.side)
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true; Layout.topMargin: 4; Layout.bottomMargin: 4
                implicitHeight: 1; color: Root.Theme.surface2
            }

            RowLayout {
                Layout.fillWidth: true

                Text {
                    Layout.fillWidth: true
                    text: "Workspace numbers"
                    color: Root.Theme.subtext; font.family: Root.Theme.fontUi; font.pixelSize: Root.Theme.textMd
                }

                Toggle {
                    isChecked: Root.State.workspaceTags
                    onToggled: on => Root.State.workspaceTags = on
                }
            }

            Item { implicitHeight: 4 }
        }
    }

    // ── Inline components ──────────────────────────────────────────────
    component ModeRow: Item {
        id: modeRow
        property string iconText: ""
        property string label: ""
        property bool selected: false
        signal clicked()

        implicitHeight: 34

        Rectangle {
            anchors.fill: parent; radius: Root.Theme.radiusMd
            color: rowMa.pressed ? Root.Theme.overlay
                : rowMa.containsMouse ? Root.Theme.surface2
                : modeRow.selected ? Qt.rgba(0.537, 0.706, 0.980, 0.12) : "transparent"
            border.width: modeRow.selected ? 1 : 0
            border.color: Root.Theme.text
            Behavior on color { ColorAnimation { duration: 150 } }

            RowLayout {
                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                spacing: 10

                Text {
                    text: modeRow.iconText
                    color: modeRow.selected ? Root.Theme.text : Root.Theme.subtext
                    font.family: Root.Theme.fontIcon; font.pixelSize: Root.Theme.iconSize
                }

                Text {
                    Layout.fillWidth: true
                    text: modeRow.label
                    color: modeRow.selected ? Root.Theme.text : Root.Theme.subtext
                    font.family: Root.Theme.fontUi; font.pixelSize: Root.Theme.textMd
                    font.weight: modeRow.selected ? Font.Medium : Font.Normal
                }

                Text {
                    visible: modeRow.selected
                    text: "󰄬"
                    color: Root.Theme.text
                    font.family: Root.Theme.fontIcon; font.pixelSize: Root.Theme.iconSize
                }
            }
        }

        MouseArea {
            id: rowMa; anchors.fill: parent; hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: modeRow.clicked()
        }
    }

    component Toggle: Item {
        id: tog
        property bool isChecked: false
        signal toggled(bool on)

        implicitWidth: 42; implicitHeight: 22

        Rectangle {
            anchors.fill: parent; radius: 11
            color: tog.isChecked ? Root.Theme.text : Root.Theme.surface2
            Behavior on color { ColorAnimation { duration: 200 } }

            Rectangle {
                width: 16; height: 16; radius: Root.Theme.radiusMd
                anchors.verticalCenter: parent.verticalCenter
                x: tog.isChecked ? parent.width - width - 3 : 3
                color: Root.Theme.text
                Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
            }
        }

        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
            onClicked: tog.toggled(!tog.isChecked) }
    }
}
