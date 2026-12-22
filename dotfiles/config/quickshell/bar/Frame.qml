import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Shapes
import "../" as Root

// Thin frame round the whole screen in the bar's colour, one piece with the
// bar: the bar's hairline curves into it and runs on round the other three
// sides. With no bar on an edge (hidden, centred or being dragged) it closes
// all the way round. Click-through, and fullscreen windows cover it.
Scope {
    id: root

    required property var screen
    required property string edge
    // The bar is showing on `edge`
    required property bool barOn
    // Room to keep free on the bar's edge
    required property int barZone
    // The bar still holds its edge, even while it is being dragged
    required property bool barReserved

    PanelWindow {
        id: win
        screen: root.screen
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        mask: Region {}
        WlrLayershell.namespace: "qs-drawer"

        Shape {
            id: ring
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            // Worked out in the bar's frame: u along its edge, v away from it
            readonly property bool vertical: Root.BarLayout.isVertical(root.edge)
            readonly property bool far: root.edge === "bottom" || root.edge === "right"
            readonly property real len: vertical ? height : width
            readonly property real depth: vertical ? width : height
            function px(u, v) { return vertical ? (far ? width - v : v) : u }
            function py(u, v) { return vertical ? u : (far ? height - v : v) }

            readonly property real r: Root.Theme.barCorner
            readonly property real bw: Root.Theme.barBorderWidth
            // Middle of the hairline on the three plain sides, and on the bar's
            readonly property real c: Root.Theme.frameWidth - bw / 2
            property real t: root.barOn ? Root.Theme.barThickness - bw / 2 : c
            Behavior on t { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            // The bar fills its own strip, up to the hairline
            readonly property real v0: root.barOn ? t - bw / 2 : 0

            // Body: the screen with the inner rounded rectangle cut out
            ShapePath {
                strokeColor: "transparent"
                fillColor: Root.Theme.barBg
                fillRule: ShapePath.OddEvenFill
                startX: ring.px(0, ring.v0); startY: ring.py(0, ring.v0)
                PathLine { x: ring.px(ring.len, ring.v0); y: ring.py(ring.len, ring.v0) }
                PathLine { x: ring.px(ring.len, ring.depth); y: ring.py(ring.len, ring.depth) }
                PathLine { x: ring.px(0, ring.depth); y: ring.py(0, ring.depth) }
                PathLine { x: ring.px(0, ring.v0); y: ring.py(0, ring.v0) }
                PathMove { x: ring.px(ring.c + ring.r, ring.t); y: ring.py(ring.c + ring.r, ring.t) }
                PathQuad {
                    x: ring.px(ring.c, ring.t + ring.r); y: ring.py(ring.c, ring.t + ring.r)
                    controlX: ring.px(ring.c, ring.t); controlY: ring.py(ring.c, ring.t)
                }
                PathLine { x: ring.px(ring.c, ring.depth - ring.c - ring.r); y: ring.py(ring.c, ring.depth - ring.c - ring.r) }
                PathQuad {
                    x: ring.px(ring.c + ring.r, ring.depth - ring.c); y: ring.py(ring.c + ring.r, ring.depth - ring.c)
                    controlX: ring.px(ring.c, ring.depth - ring.c); controlY: ring.py(ring.c, ring.depth - ring.c)
                }
                PathLine { x: ring.px(ring.len - ring.c - ring.r, ring.depth - ring.c); y: ring.py(ring.len - ring.c - ring.r, ring.depth - ring.c) }
                PathQuad {
                    x: ring.px(ring.len - ring.c, ring.depth - ring.c - ring.r); y: ring.py(ring.len - ring.c, ring.depth - ring.c - ring.r)
                    controlX: ring.px(ring.len - ring.c, ring.depth - ring.c); controlY: ring.py(ring.len - ring.c, ring.depth - ring.c)
                }
                PathLine { x: ring.px(ring.len - ring.c, ring.t + ring.r); y: ring.py(ring.len - ring.c, ring.t + ring.r) }
                PathQuad {
                    x: ring.px(ring.len - ring.c - ring.r, ring.t); y: ring.py(ring.len - ring.c - ring.r, ring.t)
                    controlX: ring.px(ring.len - ring.c, ring.t); controlY: ring.py(ring.len - ring.c, ring.t)
                }
                PathLine { x: ring.px(ring.c + ring.r, ring.t); y: ring.py(ring.c + ring.r, ring.t) }
            }

            // Hairline. Left open along the bar, which draws that side itself
            // (Bar.qml: gaps for drawers, the music wave's rim)
            ShapePath {
                strokeColor: Root.Theme.barBorder
                strokeWidth: ring.bw
                fillColor: "transparent"
                startX: ring.px(ring.c + ring.r, ring.t); startY: ring.py(ring.c + ring.r, ring.t)
                PathQuad {
                    x: ring.px(ring.c, ring.t + ring.r); y: ring.py(ring.c, ring.t + ring.r)
                    controlX: ring.px(ring.c, ring.t); controlY: ring.py(ring.c, ring.t)
                }
                PathLine { x: ring.px(ring.c, ring.depth - ring.c - ring.r); y: ring.py(ring.c, ring.depth - ring.c - ring.r) }
                PathQuad {
                    x: ring.px(ring.c + ring.r, ring.depth - ring.c); y: ring.py(ring.c + ring.r, ring.depth - ring.c)
                    controlX: ring.px(ring.c, ring.depth - ring.c); controlY: ring.py(ring.c, ring.depth - ring.c)
                }
                PathLine { x: ring.px(ring.len - ring.c - ring.r, ring.depth - ring.c); y: ring.py(ring.len - ring.c - ring.r, ring.depth - ring.c) }
                PathQuad {
                    x: ring.px(ring.len - ring.c, ring.depth - ring.c - ring.r); y: ring.py(ring.len - ring.c, ring.depth - ring.c - ring.r)
                    controlX: ring.px(ring.len - ring.c, ring.depth - ring.c); controlY: ring.py(ring.len - ring.c, ring.depth - ring.c)
                }
                PathLine { x: ring.px(ring.len - ring.c, ring.t + ring.r); y: ring.py(ring.len - ring.c, ring.t + ring.r) }
                PathQuad {
                    x: ring.px(ring.len - ring.c - ring.r, ring.t); y: ring.py(ring.len - ring.c - ring.r, ring.t)
                    controlX: ring.px(ring.len - ring.c, ring.t); controlY: ring.py(ring.len - ring.c, ring.t)
                }
                PathLine {
                    readonly property real u: root.barOn ? ring.len - ring.c - ring.r : ring.c + ring.r
                    x: ring.px(u, ring.t); y: ring.py(u, ring.t)
                }
            }
        }
    }

    // Keep windows off the frame and the bar. Separate from what is drawn, so
    // the bar can span corner to corner whatever order the surfaces map in
    Variants {
        model: ["top", "bottom", "left", "right"]
        PanelWindow {
            required property string modelData
            screen: root.screen
            anchors {
                top: modelData !== "bottom"
                bottom: modelData !== "top"
                left: modelData !== "right"
                right: modelData !== "left"
            }
            implicitWidth: 1
            implicitHeight: 1
            exclusiveZone: root.barReserved && modelData === root.edge ? root.barZone : Root.Theme.frameWidth
            color: "transparent"
            mask: Region {}
            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.namespace: "qs-reserve"
        }
    }
}
