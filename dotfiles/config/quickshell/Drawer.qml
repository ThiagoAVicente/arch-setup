import Quickshell
import Quickshell.Wayland
import QtQuick
import "." as Root

// Drawer out of the bar on the focused monitor: window, surface, focus and
// closing. `body` fills the card; it gets the keyboard and may have a
// `focusTarget` to hand it to.
Scope {
    id: drawer

    property bool visible: false
    property int cardW: 580
    property int cardH: 520
    // Bar button to open under, if any: called with the focused screen, may
    // return one on another. Without it the drawer opens mid-edge
    property var buttonFor: screen => null
    required property Component body
    // Read by shell.qml to morph into the next drawer
    readonly property alias surface: goo

    function toggle() { visible = !visible }
    function close() {
        if (visible && !goo.closing) goo.close()
    }

    PanelWindow {
        // No binding: focus moving while open must not move the drawer
        Component.onCompleted: {
            const focused = Root.BarLayout.focusedScreen()
            const button = drawer.buttonFor(focused)
            screen = button?.barScreen ?? focused
            // A centred bar is no edge to hang from
            if (!button || Root.BarLayout.isCentered(screen.name)) return
            // The bar's window runs the whole edge, so its coordinates are the screen's
            const at = button.mapToItem(null, button.width / 2, button.height / 2)
            const vertical = Root.BarLayout.isVertical(Root.BarLayout.dockEdgeOf(screen.name))
            const half = (vertical ? drawer.cardH : drawer.cardW) / 2 + 30
            const length = vertical ? screen.height : screen.width
            goo.centerX = Math.round(Math.max(half, Math.min(length - half, vertical ? at.y : at.x)))
        }
        visible: drawer.visible
        anchors { top: true; left: true; right: true; bottom: true }
        exclusiveZone: -1
        focusable: true
        color: "transparent"
        WlrLayershell.namespace: "qs-drawer"
        // Also over fullscreen windows
        WlrLayershell.layer: WlrLayer.Overlay

        onVisibleChanged: if (visible) { goo.open(); focusRetry.tries = 0; focusRetry.start() }

        // Wayland grants keyboard focus async: ask until the target has it
        Timer {
            id: focusRetry
            property int tries: 0
            interval: 60
            onTriggered: {
                const target = content.item?.focusTarget ?? content.item
                target?.forceActiveFocus()
                if (!target?.activeFocus && ++tries < 6) start()
            }
        }

        MouseArea { anchors.fill: parent; onClicked: drawer.close() }

        Root.LiquidSurface {
            id: goo
            fullW: drawer.cardW
            fullH: drawer.cardH
            onClosed: drawer.visible = false
        }

        Item {
            x: goo.cardX
            y: goo.cardY
            width: goo.fullW
            height: goo.fullH - 1
            opacity: goo.contentOpacity
            clip: true

            MouseArea { anchors.fill: parent }
            Loader {
                id: content
                anchors.fill: parent
                focus: true
                sourceComponent: drawer.body
                Keys.onEscapePressed: drawer.close()
            }
        }
    }
}
