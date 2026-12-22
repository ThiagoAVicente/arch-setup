import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import "." as Root

// Show desktop: the wallpaper faded in over the windows on every monitor.
// niri can't minimize, so the windows stay where they are underneath. Any
// workspace or window change (an app opened, focus moved) brings them back.
Scope {
    id: desktop

    property bool shown: false
    // A drawer is open and needs the keyboard
    property bool yieldKeyboard: false
    function toggle() { shown = !shown }

    Connections {
        target: Root.Niri
        function onWorkspacesChanged() { desktop.shown = false }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData

            // Stays mapped until faded out
            visible: desktop.shown || cover.opacity > 0
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            WlrLayershell.namespace: "qs-drawer"
            WlrLayershell.layer: WlrLayer.Overlay
            // Keys must not reach the hidden windows
            WlrLayershell.keyboardFocus: desktop.shown && !desktop.yieldKeyboard
                ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            // Leave the bar and the frame out, unless a fullscreen window covers
            // them anyway
            readonly property bool fullscreen: Root.Niri.fullscreenOn(modelData)
            readonly property bool overBar: Root.State.barHidden || Root.BarLayout.isCentered(modelData.name) || fullscreen
            readonly property int frame: fullscreen || Root.State.barHidden ? 0 : Root.Theme.frameWidth
            readonly property string barEdge: overBar ? "" : Root.BarLayout.edgeOf(modelData.name)
            readonly property int barDepth: Root.Theme.barThickness + Root.Theme.barWaveRoom
            exclusionMode: ExclusionMode.Ignore
            margins {
                top: barEdge === "top" ? barDepth : frame
                bottom: barEdge === "bottom" ? barDepth : frame
                left: barEdge === "left" ? barDepth : frame
                right: barEdge === "right" ? barDepth : frame
            }

            ClippingRectangle {
                id: cover
                anchors.fill: parent
                color: "transparent"
                radius: win.frame > 0 ? Root.Theme.barCorner : 0
                focus: true
                opacity: desktop.shown ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                Keys.onEscapePressed: desktop.shown = false

                // Lined up with the real wallpaper: sized to the whole screen
                Image {
                    x: -win.margins.left
                    y: -win.margins.top
                    width: win.modelData.width
                    height: win.modelData.height
                    source: win.visible && Root.Accent.wallpaper ? "file://" + Root.Accent.wallpaper : ""
                    sourceSize: Qt.size(width, height)
                    fillMode: Image.PreserveAspectCrop
                }
                MouseArea { anchors.fill: parent; onClicked: desktop.shown = false }
            }
        }
    }
}
