import QtQuick
import "../" as Root

// The music wave on every side of the frame (Frame.qml) the bar isn't on
Item {
    id: waves

    // The bar's edge, whether it shows there, and how much further in than the
    // frame its inner side lies
    required property string edge
    required property bool barOn
    required property real barInset
    property real layerMode: 0

    Repeater {
        model: ["top", "bottom", "left", "right"].filter(s => !waves.barOn || s !== waves.edge)
        MusicRipple {
            required property string modelData
            readonly property bool upright: Root.BarLayout.isVertical(modelData)
            // The bar's corners start further in: leaving that out puts the
            // same curve at both ends
            readonly property real trim: upright !== Root.BarLayout.isVertical(waves.edge) ? waves.barInset : 0
            readonly property real thick: Root.Theme.frameWidth
            edge: modelData
            layerMode: waves.layerMode
            // Within niri's 10px gap, so it stays off the windows
            room: 10
            width: (upright ? thick : waves.width - trim) + 2 * room
            height: (upright ? waves.height - trim : thick) + 2 * room
            x: (modelData === "right" ? waves.width - thick : !upright && waves.edge === "left" ? trim : 0) - room
            y: (modelData === "bottom" ? waves.height - thick : upright && waves.edge === "top" ? trim : 0) - room
        }
    }
}
