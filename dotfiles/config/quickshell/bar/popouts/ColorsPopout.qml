pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Wayland
import QtQuick
import Quickshell.Io
import QtQuick.Layouts
import "../.." as Root

// Bar colours for the current wallpaper (Root.Accent): text, background, and
// the outline with the music wave. Pick one, then drag, type, paste or take it
// from the screen. Same drawer surface and placement as DisplaysPopout.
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
            load()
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

    // ── Colour being edited: "text", "bg" or "accent" ──────────────────
    property string kind: "text"
    onKindChanged: load()
    property real hue: 0
    property real sat: 0
    property real val: 0
    readonly property string hex: String(Qt.hsva(hue, sat, val, 1))

    function colorOf(k) {
        const c = k === "text" ? Root.Theme.barText : k === "bg" ? Root.Theme.barBg : Root.Accent.color
        return Qt.rgba(c.r, c.g, c.b, 1)
    }
    function load() {
        const c = colorOf(kind)
        // Greys have no hue: leave the slider where it is
        if (c.hsvHue >= 0) hue = c.hsvHue
        sat = c.hsvSaturation
        val = c.hsvValue
    }
    // While dragging; saved on release
    function show() { Root.Accent.preview(kind, hex) }
    // Typed, pasted or picked; shakes the field if it isn't a colour
    function use(text) {
        if (Root.Accent.apply(kind, text)) load()
        else shake.restart()
    }
    Connections {
        target: Root.Accent
        // After Accent has switched to the new wallpaper's colours
        function onWallpaperChanged() { Qt.callLater(root.load) }
    }
    Process {
        id: paste
        command: ["wl-paste", "--no-newline", "--type", "text"]
        stdout: StdioCollector { id: clip }
        onExited: root.use(clip.text)
    }
    Process {
        id: picker
        command: [Quickshell.env("HOME") + "/scripts/pick-color.sh"]
        stdout: StdioCollector { onStreamFinished: if (text.trim()) root.use(text) }
    }

    // Stays mapped while the surface drains back into the bar
    property bool shown: false
    visible: shown
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "qs-drawer"
    WlrLayershell.layer: WlrLayer.Overlay
    // Keyboard only once the hex field is clicked
    WlrLayershell.keyboardFocus: isOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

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
                text: "Bar colours"
                color: Root.Theme.text; font.family: Root.Theme.fontUi
                font.pixelSize: Root.Theme.textMd; font.weight: Font.Medium
            }
            Text {
                Layout.fillWidth: true
                Layout.bottomMargin: 4
                text: "Saved for " + (Root.Accent.wallpaper.split("/").pop() || "every wallpaper")
                color: Root.Theme.muted; font.family: Root.Theme.fontUi; font.pixelSize: Root.Theme.textSm
                elide: Text.ElideMiddle
            }

            Repeater {
                model: [
                    { kind: "text",   label: "Text and icons" },
                    { kind: "bg",     label: "Background" },
                    { kind: "accent", label: "Music and outline" }
                ]
                delegate: Rectangle {
                    id: kindRow
                    required property var modelData
                    readonly property bool selected: root.kind === modelData.kind
                    Layout.fillWidth: true
                    implicitHeight: 32
                    radius: Root.Theme.radiusMd
                    color: selected ? Root.Theme.selected : rowMa.containsMouse ? Root.Theme.hover : "transparent"
                    Behavior on color { ColorAnimation { duration: 150 } }

                    RowLayout {
                        anchors { fill: parent; leftMargin: 8; rightMargin: 10 }
                        spacing: 10
                        Rectangle {
                            implicitWidth: 18; implicitHeight: 18; radius: 9
                            color: root.colorOf(kindRow.modelData.kind)
                            border.width: 1; border.color: Root.Theme.border
                        }
                        Text {
                            Layout.fillWidth: true
                            text: kindRow.modelData.label
                            color: kindRow.selected ? Root.Theme.text : Root.Theme.subtext
                            font.family: Root.Theme.fontUi; font.pixelSize: Root.Theme.textMd
                        }
                    }
                    MouseArea {
                        id: rowMa; anchors.fill: parent; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.kind = kindRow.modelData.kind
                    }
                }
            }

            // Saturation across, brightness up
            Rectangle {
                id: field
                Layout.fillWidth: true; Layout.topMargin: 6
                implicitHeight: 120
                radius: Root.Theme.radiusMd
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "#ffffff" }
                    GradientStop { position: 1; color: Qt.hsva(root.hue, 1, 1, 1) }
                }
                Rectangle {
                    anchors.fill: parent; radius: parent.radius
                    gradient: Gradient {
                        GradientStop { position: 0; color: "#00000000" }
                        GradientStop { position: 1; color: "#ff000000" }
                    }
                }
                Knob { x: root.sat * field.width - width / 2; y: (1 - root.val) * field.height - height / 2 }
                Dragger {
                    onMoved: (fx, fy) => { root.sat = fx; root.val = 1 - fy; root.show() }
                    onReleased: root.use(root.hex)
                }
            }

            // Hue
            Rectangle {
                id: strip
                Layout.fillWidth: true; Layout.topMargin: 6; Layout.bottomMargin: 6
                implicitHeight: 12
                radius: Root.Theme.radiusSm
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0;     color: "#ff0000" }
                    GradientStop { position: 1 / 6; color: "#ffff00" }
                    GradientStop { position: 2 / 6; color: "#00ff00" }
                    GradientStop { position: 3 / 6; color: "#00ffff" }
                    GradientStop { position: 4 / 6; color: "#0000ff" }
                    GradientStop { position: 5 / 6; color: "#ff00ff" }
                    GradientStop { position: 1;     color: "#ff0000" }
                }
                Knob { x: root.hue * strip.width - width / 2; anchors.verticalCenter: parent.verticalCenter }
                Dragger {
                    onMoved: fx => { root.hue = fx; root.show() }
                    onReleased: root.use(root.hex)
                }
            }

            RowLayout {
                Layout.fillWidth: true; Layout.bottomMargin: 4
                spacing: 4

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 28; radius: Root.Theme.radiusMd
                    color: Root.Theme.hover
                    border.width: 1
                    border.color: shake.running ? Root.Theme.critical
                        : hexInput.activeFocus ? Root.Theme.borderStrong : Root.Theme.hairline
                    transform: Translate { id: nudge }

                    TextInput {
                        id: hexInput
                        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                        verticalAlignment: TextInput.AlignVCenter
                        color: Root.Theme.text
                        selectionColor: Root.Theme.selectedBorder
                        font.family: Root.Theme.fontMono; font.pixelSize: Root.Theme.textMd
                        selectByMouse: true
                        maximumLength: 9
                        text: root.hex
                        // Typing breaks the binding above; put it back once done
                        function follow() { text = Qt.binding(() => root.hex) }
                        onActiveFocusChanged: if (activeFocus) selectAll(); else follow()
                        onAccepted: { root.use(text); follow() }
                        Keys.onEscapePressed: root.closeRequested()
                    }
                }
                IconButton { icon: "󰆒"; onClicked: if (!paste.running) paste.running = true }
                IconButton { icon: "󰈊"; onClicked: if (!picker.running) picker.running = true }
                IconButton { icon: "󰑓"; onClicked: { Root.Accent.reset(root.kind); root.load() } }
            }
        }
    }

    SequentialAnimation {
        id: shake
        NumberAnimation { target: nudge; property: "x"; to: -3; duration: 50 }
        NumberAnimation { target: nudge; property: "x"; to: 3; duration: 70 }
        NumberAnimation { target: nudge; property: "x"; to: -2; duration: 60 }
        NumberAnimation { target: nudge; property: "x"; to: 0; duration: 50 }
    }

    // ── Inline components ──────────────────────────────────────────────
    component Knob: Rectangle {
        width: 14; height: 14; radius: 7
        color: "transparent"
        border.width: 2; border.color: "#ffffff"
        Rectangle {
            anchors.fill: parent; anchors.margins: -1; radius: Root.Theme.radiusMd
            color: "transparent"; border.width: 1; border.color: "#80000000"
        }
    }

    // Reports the pointer as 0..1 across its parent
    component Dragger: MouseArea {
        id: dragger
        signal moved(real fx, real fy)
        anchors.fill: parent
        preventStealing: true
        cursorShape: Qt.CrossCursor
        function report(m) {
            moved(Math.max(0, Math.min(1, m.x / width)), Math.max(0, Math.min(1, m.y / height)))
        }
        onPressed: m => report(m)
        onPositionChanged: m => report(m)
    }

    component IconButton: Rectangle {
        id: iconBtn
        property string icon: ""
        signal clicked()
        implicitWidth: 28; implicitHeight: 28; radius: Root.Theme.radiusMd
        color: iconMa.pressed ? Root.Theme.hoverStrong : iconMa.containsMouse ? Root.Theme.hover : "transparent"
        Text {
            anchors.centerIn: parent
            text: iconBtn.icon
            color: iconMa.containsMouse ? Root.Theme.text : Root.Theme.subtext
            font.family: Root.Theme.fontIcon; font.pixelSize: Root.Theme.iconSize
        }
        MouseArea {
            id: iconMa; anchors.fill: parent; hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: iconBtn.clicked()
        }
    }
}
