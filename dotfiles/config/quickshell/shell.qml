// Not QSG_RENDER_LOOP=basic: one shared render thread saved ~60MB with the
// NVIDIA driver, but a bar dropped on a new edge stayed blank until hovered
// jemalloc (quickshell is linked with it): hand freed memory back to the
// system within a second, one arena
//@ pragma Env MALLOC_CONF=narenas:1,dirty_decay_ms:1000,muzzy_decay_ms:0,tcache:false
// The EGL driver (NVIDIA or Mesa, whichever GPU drives the screens) is picked
// by ~/scripts/qs-start.sh
import Quickshell
import Quickshell.Io
import QtQuick
import "." as Root

ShellRoot {
    id: shell

    Bar { id: bar }
    Dim {}
    Desktop { id: desktop; yieldKeyboard: shell.activeModal !== "" }

    // Warm the app index and icon theme at startup. DesktopEntries scans
    // lazily on first access; without this the launcher's first open pays
    // ~200ms of scanning (and rebuilds its list once per entry found).
    Component.onCompleted: {
        DesktopEntries.applications
        Root.ClipStore.entries // starts the clipboard watcher
        Quickshell.iconPath("application-x-executable")
    }
    NotificationManager {}
    OSD {}

    // All modals lazy-unload to free memory. Only one open at a time:
    // opening another swaps it in, which unloads (closes) the previous one.
    property string activeModal: ""
    // Drawers grow out of the bar; swapping one for another morphs the
    // surface from the old size instead of dripping from scratch
    property int morphW: 0
    property int morphH: 0
    // Outgoing drawer kept loaded until the incoming one is on screen
    property string handoffModal: ""
    function drawerLoader(name) {
        return ({ launcher: launcherLoader, todo: todoLoader, wallpaper: wallpaperLoader, quick: quickLoader,
            clipboard: clipboardLoader, notifications: notificationsLoader })[name] ?? null
    }
    function toggleModal(name) {
        if (name === handoffModal) return
        if (activeModal !== name) {
            const out = drawerLoader(activeModal)?.item
            const swap = out && drawerLoader(name) && out.surface
            morphW = swap ? Math.round(out.surface.revealW) : 0
            morphH = swap ? Math.round(out.surface.revealH) : 0
            handoffModal = swap ? activeModal : ""
            if (bar.openPopout !== "lyrics") bar.openPopout = ""
            activeModal = name
            return
        }
        closeModal()
    }
    function closeModal() {
        // Let drawers play their exit animation
        const item = drawerLoader(activeModal)?.item
        if (item && item.close) item.close()
        else activeModal = ""
    }
    // One thing open at a time: a bar popout closes the drawer or menu, and
    // the other way round above. The lyrics stay up next to either
    Connections {
        target: bar
        function onOpenPopoutChanged() {
            if (bar.openPopout && bar.openPopout !== "lyrics") shell.closeModal()
        }
    }
    function seedMorph(item) {
        if (item.surface) {
            const out = drawerLoader(handoffModal)?.item
            // Only morph in place; at another spot or monitor the old drawer
            // drains on its screen while the new one drips on the other
            const same = out && out.surface && out.surface.screen === item.surface.screen
                && out.surface.centerX === item.surface.centerX
            item.surface.fromW = same ? morphW : 0
            item.surface.fromH = same ? morphH : 0
            if (same) out.surface.handOff(item.surface.fullW, item.surface.fullH)
            else if (out && out.close) out.close()
        }
        morphW = morphH = 0
    }
    // Guarded so an outgoing modal's teardown can't clear the incoming one
    function modalClosed(name) {
        if (activeModal === name) activeModal = ""
        if (handoffModal === name) handoffModal = ""
    }

    Loader {
        id: launcherLoader
        active: shell.activeModal === "launcher" || shell.handoffModal === "launcher"
        sourceComponent: Launcher {
            onVisibleChanged: if (!visible) shell.modalClosed("launcher")
        }
        onLoaded: if (item) { shell.seedMorph(item); item.toggle() }
    }
    Loader {
        id: wallpaperLoader
        active: shell.activeModal === "wallpaper" || shell.handoffModal === "wallpaper"
        sourceComponent: WallpaperSelector {
            onVisibleChanged: if (!visible) shell.modalClosed("wallpaper")
        }
        onLoaded: if (item) { shell.seedMorph(item); item.toggle() }
    }
    Loader {
        id: powerMenuLoader
        active: shell.activeModal === "powermenu"
        sourceComponent: PowerMenu {
            onVisibleChanged: if (!visible) shell.modalClosed("powermenu")
        }
        onLoaded: if (item) item.toggle()
    }
    Loader {
        id: todoLoader
        active: shell.activeModal === "todo" || shell.handoffModal === "todo"
        sourceComponent: Todo {
            onVisibleChanged: if (!visible) shell.modalClosed("todo")
        }
        onLoaded: if (item) { shell.seedMorph(item); item.toggle() }
    }

    Loader {
        id: quickLoader
        active: shell.activeModal === "quick" || shell.handoffModal === "quick"
        sourceComponent: QuickAccess {
            onVisibleChanged: if (!visible) shell.modalClosed("quick")
        }
        onLoaded: if (item) { shell.seedMorph(item); item.toggle() }
    }

    Loader {
        id: clipboardLoader
        active: shell.activeModal === "clipboard" || shell.handoffModal === "clipboard"
        sourceComponent: Clipboard {
            onVisibleChanged: if (!visible) shell.modalClosed("clipboard")
        }
        onLoaded: if (item) { shell.seedMorph(item); item.toggle() }
    }
    Loader {
        id: notificationsLoader
        active: shell.activeModal === "notifications" || shell.handoffModal === "notifications"
        sourceComponent: NotificationCentre {
            onVisibleChanged: if (!visible) shell.modalClosed("notifications")
        }
        onLoaded: if (item) { shell.seedMorph(item); item.toggle() }
    }
    Loader {
        id: keysLoader
        active: shell.activeModal === "keys"
        sourceComponent: Keybinds {
            onVisibleChanged: if (!visible) shell.modalClosed("keys")
        }
        onLoaded: if (item) item.toggle()
    }
    Connections {
        target: Root.State
        function onDrawerRequested(name) { shell.toggleModal(name) }
    }

    Process {
        id: ipcServer
        running: true
        // Per-user runtime dir (0700) instead of world-writable /tmp
        command: ["sh", "-c", "s=\"${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/qs.sock\"; rm -f \"$s\"; exec nc -lkU \"$s\""]
        stdout: SplitParser {
            onRead: data => {
                const cmd = data.trim()
                if (["launcher", "wallpaper", "powermenu", "todo", "quick", "clipboard", "notifications", "keys"].includes(cmd)) shell.toggleModal(cmd)
                else if (cmd === "bar") bar.toggleBar()
                else if (cmd === "desktop") desktop.toggle()
                else if (cmd === "colors") bar.togglePopout("colors", Root.BarLayout.focusedScreen())
                else if (cmd === "recording") Root.Recording.refresh()
            }
        }
    }
}
