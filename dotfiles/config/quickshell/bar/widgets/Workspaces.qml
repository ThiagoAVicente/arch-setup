import Quickshell
import QtQuick
import "../.." as Root

// This monitor's niri workspaces as a strip of marks, in the monitor's colour
// (MonitorColors.qml). niri adds and removes them as needed and always keeps
// an empty one at the end. With more than one monitor a line in the same
// colour runs along the strip.
//   shown       → long lit pill
//   has windows → solid dot
//   empty       → faint small dot
// Right after a switch the shown workspace carries its number for a moment,
// then settles back. Hovering numbers every mark.
// Root is a Grid positioner so it sizes itself from its children and the bar
// can read its implicitWidth/implicitHeight directly via the positioner bounds.
Grid {
    id: root
    spacing: 4
    // The key line sits above the strip, or beside it on a vertical bar
    columns: root.vertical ? 2 : 1
    verticalItemAlignment: Grid.AlignVCenter
    horizontalItemAlignment: Grid.AlignHCenter

    property bool vertical: false

    // Monitor this bar sits on
    readonly property string thisMonitor: QsWindow.window?.screen?.name ?? ""
    // Whether this monitor has focus: its current workspace pill is lit only then
    readonly property bool monitorFocused: Root.Niri.focusedOutput === thisMonitor
    readonly property color tint: Root.MonitorColors.of(thisMonitor)
    readonly property var spaces: Root.Niri.workspacesOn(thisMonitor)

    HoverHandler { id: hover }

    // Flash the number when this monitor changes workspace
    readonly property int hereId: Root.Niri.activeOn(thisMonitor)?.id ?? -1
    property bool flashing: false
    onHereIdChanged: { flashing = true; flashTimer.restart() }
    Timer { id: flashTimer; interval: 1500; onTriggered: root.flashing = false }

    // This monitor's colour, only worth showing with more than one monitor
    Rectangle {
        visible: Root.MonitorColors.order.length > 1
        width: root.vertical ? 2 : strip.width
        height: root.vertical ? strip.height : 2
        radius: 1
        color: root.tint
        opacity: root.monitorFocused ? 0.9 : 0.5
        Behavior on opacity { NumberAnimation { duration: 200 } }
    }

    Grid {
        id: strip
        spacing: 6
        // One row, or one column on a vertical bar
        columns: root.vertical ? 1 : Math.max(1, root.spaces.length)
        verticalItemAlignment: Grid.AlignVCenter
        horizontalItemAlignment: Grid.AlignHCenter

        Repeater {
            // Ids, so a mark survives its workspace being renumbered
            model: ScriptModel { values: root.spaces.map(w => w.id) }

            Item {
                id: slot
                required property int modelData
                readonly property var workspace: root.spaces.find(w => w.id === modelData) ?? null
                readonly property bool isHere: workspace?.is_active ?? false
                readonly property bool hasWindows: (workspace?.active_window_id ?? null) !== null
                readonly property bool showNumber: hover.hovered || (root.flashing && isHere)

                // Long side runs along the bar
                readonly property real len: isHere ? 28 : showNumber ? 16 : hasWindows ? 7 : 5
                readonly property real thick: showNumber ? 16 : isHere ? 8 : hasWindows ? 7 : 5
                width: root.vertical ? thick : len
                height: root.vertical ? len : thick

                Behavior on width  { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
                Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }

                // Soft halo under the shown workspace, the one lit element on the bar
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width + 8
                    height: parent.height + 8
                    radius: Math.min(width, height) / 2
                    color: Qt.rgba(root.tint.r, root.tint.g, root.tint.b, 0.1)
                    opacity: slot.isHere && root.monitorFocused ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: Math.min(width, height) / 2

                    color: {
                        const t = root.tint
                        if (slot.isHere) return Qt.rgba(t.r, t.g, t.b, root.monitorFocused ? 1 : 0.5)
                        if (slot.hasWindows) return Qt.rgba(t.r, t.g, t.b, slot.showNumber ? 0.32 : 0.7)
                        return Qt.rgba(Root.Theme.barText.r, Root.Theme.barText.g, Root.Theme.barText.b, slot.showNumber ? 0.1 : 0.22)
                    }

                    Behavior on color { ColorAnimation { duration: 200 } }
                }

                Text {
                    anchors.centerIn: parent
                    text: slot.workspace?.idx ?? ""
                    font.family: Root.Theme.fontUi
                    font.pixelSize: Root.Theme.textSm
                    font.weight: Font.Bold
                    color: slot.isHere ? Root.Theme.barInverse
                        : slot.hasWindows ? Root.Theme.barText : Root.Theme.barMuted
                    opacity: slot.showNumber ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 150 } }
                }

                MouseArea {
                    anchors.centerIn: parent
                    width: parent.width + 6
                    height: parent.height + 6
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (slot.workspace) Root.Niri.focusWorkspace(slot.workspace)
                }
            }
        }
    }
}
