import QtQuick
import "../" as Root

// Music wave on the bar and the frame's sides: the inner side (away from the screen edge) swells in
// the bar's colour with the cava bands, mirrored from the middle outwards with
// the bass in the centre, rimmed in the accent colour that glows over the loud
// bands. It sinks back into the bar when nothing plays.
// Sits under the pill, `room` px bigger on every side; the bar window keeps
// that room reserved so the wave never slips under windows.
// Drawn on the GPU (ripple.frag): the bands are smoothed once in Visualizer and
// each screen only hands them to its shader.
ShaderEffect {
    id: ripple

    required property string edge
    // Screen this bar is on, and where the pill starts along the edge
    // (screen px), to place the gaps left for open drawers/popouts
    property string screenName: ""
    property real alongOrigin: 0

    visible: Root.Visualizer.playing

    // ── Shader inputs ──────────────────────────────────────────────────
    readonly property vector2d itemSize: Qt.vector2d(width, height)
    // The frame's sides (Frame.qml) have less of it
    property real room: Root.Theme.barWaveRoom
    // Tallest swell, rim included, stays inside the room
    readonly property real maxDepth: room - 1
    readonly property real edgeId: ({ top: 0, bottom: 1, left: 2, right: 3, center: 4 })[edge] ?? 0
    // Keep clear of the curves at the bar's ends (Frame.qml draws those)
    property real inset: Root.Theme.frameWidth - rimWidth / 2 + Root.Theme.barCorner
    readonly property real feather: 28
    // Up to two drawers/popouts hanging off this screen's bar: (centre,
    // half width) along the pill; unused slots sit far off
    readonly property vector4d gaps: {
        const g = []
        for (const k in Root.State.holes) {
            const h = Root.State.holes[k]
            if (h.screen === screenName) g.push(h.c - alongOrigin, h.half)
        }
        while (g.length < 4) g.push(-1e5, 0)
        return Qt.vector4d(g[0], g[1], g[2], g[3])
    }
    // A drawer or popout hangs off this bar: the wave settles flat so
    // the drawer meets a straight edge
    property real innerQuiet: gaps.x > -1e4 ? 1 : 0
    Behavior on innerQuiet { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    readonly property var bands: Root.Visualizer.packed
    readonly property vector4d l0: bands[0] ?? Qt.vector4d(0, 0, 0, 0)
    readonly property vector4d l1: bands[1] ?? Qt.vector4d(0, 0, 0, 0)
    readonly property vector4d l2: bands[2] ?? Qt.vector4d(0, 0, 0, 0)
    readonly property vector4d l3: bands[3] ?? Qt.vector4d(0, 0, 0, 0)
    readonly property vector4d l4: bands[4] ?? Qt.vector4d(0, 0, 0, 0)
    readonly property vector4d l5: bands[5] ?? Qt.vector4d(0, 0, 0, 0)
    readonly property vector4d l6: bands[6] ?? Qt.vector4d(0, 0, 0, 0)
    readonly property vector4d l7: bands[7] ?? Qt.vector4d(0, 0, 0, 0)
    readonly property color fill: Root.Theme.barBg
    readonly property color rim: Root.Accent.color
    readonly property real rimWidth: Root.Theme.barBorderWidth
    // 0: body under the pill, 1: rim and glow over it (Bar.qml has one each)
    property real layerMode: 0

    vertexShader: Qt.resolvedUrl("ripple.vert.qsb")
    fragmentShader: Qt.resolvedUrl("ripple.frag.qsb")
}
