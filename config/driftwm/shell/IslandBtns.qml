pragma Singleton
import QtQuick
import Quickshell

// Every button the island can have beside the clock: its icon, its name in Settings, and the
// panel it opens (if any). The island shows the ones in settings.json leftButtons/rightButtons.
Singleton {
    readonly property var all: ({
        tray: { icon: "layout-grid", name: "Apps", panel: "tray" },
        vol: { icon: "volume-2", name: "Sound", panel: "vol" },
        settings: { icon: "settings", name: "Settings" },
        ntf: { icon: "bell", name: "Notifications", panel: "ntf" },
        cal: { icon: "calendar", name: "Calendar", panel: "cal" },
        sys: { icon: "activity", name: "System", panel: "sys" },
        clip: { icon: "clipboard", name: "Clipboard", panel: "clip" },
        run: { icon: "search", name: "Launcher" },
        shot: { icon: "camera", name: "Screenshot" },
        shelf: { icon: "sticky-note", name: "Shelf" },
        play: { icon: "play", name: "Play/pause" },
        dnd: { icon: "moon", name: "Do not disturb" },
        walls: { icon: "image", name: "Wallpapers" },
        lock: { icon: "lock", name: "Lock" }
    })
    function run(k) {
        const b = all[k]
        if (!b) return
        if (b.panel) { Ui.toggle(b.panel); return }
        if (k === "settings") Ui.toggle("settings")
        else if (k === "run") Ui.toggle("run")
        else if (k === "shot") Snap.begin()
        else if (k === "shelf") Shelf.toggle()
        else if (k === "play") Ui.playPause()
        else if (k === "dnd") Notifs.setDnd(!Notifs.dnd)
        else if (k === "walls") Quickshell.execDetached([Quickshell.shellDir + "/bin/walls-toggle.sh"])
        else if (k === "lock") Ui.lock()
    }
}
