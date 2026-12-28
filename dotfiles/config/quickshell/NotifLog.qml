pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import QtQuick

// This session's notifications, newest first, for the notification centre.
// Kept in the runtime dir: survives a reload of the bar, gone at logout.
Singleton {
    id: log

    // { time, app, summary, body, icon, critical, missed }; missed: came in
    // during do not disturb and not looked at yet
    property var entries: []
    readonly property int missed: entries.filter(e => e.missed).length
    // With the lengths cut in add(), always well under 10 MB
    readonly property int keep: 100

    function add(n, muted) {
        if (n.transient) return
        const e = {
            time: Date.now(),
            app: (n.appName || "").slice(0, 200),
            summary: (n.summary || "").slice(0, 500),
            body: plain((n.body || "").slice(0, 4000)),
            icon: iconOf(n).slice(0, 4000),
            critical: n.urgency === NotificationUrgency.Critical,
            missed: muted
        }
        // The same one again only moves up
        const rest = entries.filter(o => o.app !== e.app || o.summary !== e.summary || o.body !== e.body)
        save([e].concat(rest).slice(0, keep))
    }
    function remove(time) { save(entries.filter(e => e.time !== time)) }
    function clear() { save([]) }
    function markSeen() {
        if (missed > 0) save(entries.map(e => Object.assign({}, e, { missed: false })))
    }

    function save(list) {
        entries = list
        file.setText(JSON.stringify(list) + "\n")
    }

    // Bodies may carry markup; the centre shows plain text
    function plain(s) {
        return s.replace(/<br\s*\/?>/gi, "\n").replace(/<[^>]*>/g, "")
            .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").replace(/&#39;|&apos;/g, "'").replace(/&amp;/g, "&").trim()
    }
    function iconOf(n) {
        const given = n.appIcon || ""
        if (given.startsWith("file:")) return given
        if (given.startsWith("/")) return "file://" + given
        const entry = DesktopEntries.heuristicLookup(n.desktopEntry || n.appName || "")
        return (given && Quickshell.iconPath(given, true)) || (entry && Quickshell.iconPath(entry.icon, true)) || ""
    }

    FileView {
        id: file
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/qs-notifications.json"
        blockLoading: true
        atomicWrites: true
        printErrors: false
        onLoaded: {
            try { log.entries = JSON.parse(text() || "[]") }
            catch (e) { console.warn("notification log: ignoring unparsable", path, e) }
        }
    }
}
