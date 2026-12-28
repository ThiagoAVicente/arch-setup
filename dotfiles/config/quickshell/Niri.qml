pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// niri's workspaces and windows, kept current from its IPC event stream.
// Workspaces belong to one output each and are numbered per output (idx);
// id stays the same while idx shifts as workspaces come and go.
Singleton {
    id: niri

    property var workspaces: []
    // Window id -> window
    property var windows: ({})
    property bool overviewOpen: false
    // Screen shares and recordings: { stream_id, kind, target, ... }
    property var casts: []

    readonly property string focusedOutput: workspaces.find(w => w.is_focused)?.output ?? ""

    function workspacesOn(output) {
        return workspaces.filter(w => w.output === output).sort((a, b) => a.idx - b.idx)
    }

    function activeOn(output) {
        return workspaces.find(w => w.output === output && w.is_active) ?? null
    }

    // The window in front fills the whole screen, bar included. niri has no
    // fullscreen flag in its IPC; a maximized window stops short of the bar.
    function fullscreenOn(screen) {
        const size = windows[activeOn(screen?.name ?? "")?.active_window_id]?.layout?.tile_size
        return !!size && size[0] >= screen.width && size[1] >= screen.height
    }

    // idx only addresses the focused output, so focus the output first
    function focusWorkspace(ws) {
        Quickshell.execDetached(["sh", "-c",
            "niri msg action focus-monitor \"$1\" && niri msg action focus-workspace \"$2\"",
            "sh", ws.output, String(ws.idx)])
    }

    function handle(event) {
        const kind = Object.keys(event)[0]
        const e = event[kind]
        switch (kind) {
        case "WorkspacesChanged":
            workspaces = e.workspaces
            break
        case "WorkspaceActivated": {
            const output = workspaces.find(w => w.id === e.id)?.output
            workspaces = workspaces.map(w => Object.assign({}, w, {
                is_active: w.output === output ? w.id === e.id : w.is_active,
                is_focused: e.focused ? w.id === e.id : w.is_focused
            }))
            break
        }
        case "WorkspaceActiveWindowChanged":
            workspaces = workspaces.map(w => w.id === e.workspace_id
                ? Object.assign({}, w, { active_window_id: e.active_window_id }) : w)
            break
        case "WindowsChanged":
            windows = e.windows.reduce((all, w) => { all[w.id] = w; return all }, {})
            break
        case "WindowOpenedOrChanged":
            windows = Object.assign({}, windows, { [e.window.id]: e.window })
            break
        case "OverviewOpenedOrClosed":
            overviewOpen = e.is_open
            break
        case "CastsChanged":
            casts = e.casts
            break
        case "CastStartedOrChanged":
            casts = casts.filter(c => c.stream_id !== e.cast.stream_id).concat([e.cast])
            break
        case "CastStopped":
            casts = casts.filter(c => c.stream_id !== e.stream_id)
            break
        case "WindowClosed": {
            const next = Object.assign({}, windows)
            delete next[e.id]
            windows = next
            break
        }
        case "WindowLayoutsChanged": {
            const next = Object.assign({}, windows)
            for (const [id, layout] of e.changes)
                if (next[id]) next[id] = Object.assign({}, next[id], { layout })
            windows = next
            break
        }
        }
    }

    Process {
        id: stream
        running: true
        command: ["niri", "msg", "-j", "event-stream"]
        stdout: SplitParser {
            onRead: line => {
                try { niri.handle(JSON.parse(line)) }
                catch (e) { console.warn("niri: bad event", e, line.slice(0, 200)) }
            }
        }
        // The stream opens with the full state, so reconnecting is enough
        onExited: retry.start()
    }
    Timer { id: retry; interval: 2000; onTriggered: stream.running = true }
}
