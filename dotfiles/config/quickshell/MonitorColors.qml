pragma Singleton

import Quickshell
import QtQuick
import "." as Root

// A colour per monitor for its workspaces (bar/widgets/Workspaces.qml,
// bar/popouts/WorkspaceTag.qml).
// The laptop panel is the text colour of the bar, the other monitors blue, green, … sorted by name.
Singleton {
    readonly property var order: {
        const names = Quickshell.screens.map(s => s.name)
        const panel = names.filter(n => n.startsWith("eDP"))
        return panel.concat(names.filter(n => !n.startsWith("eDP")).sort())
    }
    readonly property var palette: [Root.Theme.barText, "#5b9cff", "#6fdc8c", "#ffa657", "#f778ba"]

    function of(name) {
        const i = order.indexOf(name)
        return palette[Math.max(0, i) % palette.length]
    }
}
