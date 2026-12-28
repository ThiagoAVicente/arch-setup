pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Clipboard history. ~/scripts/clipboard.py keeps the entries (in memory, gone
// at logout); this runs its watcher and mirrors the list, newest first.
Singleton {
    id: store

    // { id, path, image, size, text }
    property var entries: []
    readonly property string script: Quickshell.env("HOME") + "/scripts/clipboard.py"

    function copy(id) { run(["copy", id]) }
    function remove(id) {
        entries = entries.filter(e => e.id !== id)
        run(["delete", id])
    }
    function clear() {
        entries = []
        run(["clear"])
    }
    function run(args) { Quickshell.execDetached([script].concat(args)) }

    Process {
        id: watcher
        running: true
        command: [store.script, "watch"]
        stdout: SplitParser { onRead: lister.running = true }
        onExited: retry.start()
    }
    Timer { id: retry; interval: 5000; onTriggered: watcher.running = true }

    Process {
        id: lister
        running: true
        command: [store.script, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { store.entries = JSON.parse(text) }
                catch (e) { console.warn("clipboard: bad list", e) }
            }
        }
    }
}
