import Quickshell
import Quickshell.Wayland
import QtQuick
import "." as Root

// Darkens the wallpaper while niri's overview is open, so the windows stand
// out. The layer rule on qs-dim (niri/config.kdl) puts it behind them; mapped
// on each opening, as the newest surface there lies over the wallpaper.
Variants {
    model: Quickshell.screens

    PanelWindow {
        required property var modelData
        screen: modelData
        visible: Root.Niri.overviewOpen || shade.opacity > 0
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        mask: Region {}
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "qs-dim"

        Rectangle {
            id: shade
            anchors.fill: parent
            color: "black"
            opacity: Root.Niri.overviewOpen ? 0.6 : 0
            Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        }
    }
}
