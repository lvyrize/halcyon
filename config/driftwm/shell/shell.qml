//@ pragma UseQApplication
//@ pragma Env QT_QUICK_BACKEND=software
// drift shell: island bar + panels + notifications for driftwm
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    // the shelf out of any screen edge, and the top-left hot corner
    ShelfWin { screen: Quickshell.screens[0] }
    Variants {
        model: Quickshell.screens
        Bar {}
    }
    Variants {
        model: Quickshell.screens
        ZoomLabels {}
    }
    // the launcher (Super+R), only while it's open
    LazyLoader {
        active: Ui.launcher
        LauncherWin {}
    }
    // Hyprland draws no wallpaper of its own (driftwm does)
    LazyLoader {
        active: Ui.hypr
        Wallpaper {}
    }
    // the capture tool (Super+Shift+S), only while it's open
    LazyLoader {
        active: Snap.open
        SnapOverlay {}
    }

    // qs -p ~/.config/driftwm/shell ipc call island open ntf
    IpcHandler {
        target: "island"
        function open(p: string): void { Ui.toggle(p) }
        // open the launcher with something typed, e.g. find "=" for a sum
        function find(q: string): void { Ui.launch(0, q) }
        // open the launcher on a tab: apps, windows, emoji or files (Super+. is emoji)
        function tab(name: string): void { Ui.launch(Math.max(0, ["apps", "windows", "emoji", "files"].indexOf(name)), "") }
        function close(): void { Ui.panel = "" }
        function sides(): void { Ui.setSides(!Ui.sides) }
        // bin/shot.sh calls this with the saved picture
        function shot(path: string): void { Ui.shotTaken(path) }
        // Super+Shift+S: freeze the screen and pick a photo or a recording (again: stop recording)
        function snap(): void { Snap.begin() }
        // Super+1-9 goes to that app, Super+Shift+1-9 pins the app you're in to it
        function app(n: string): void { Spots.go(n) }
        function pin(n: string): void { Spots.pin(n) }
        // open an app by the id its windows have (bin/reopen.py, after switching)
        function openApp(id: string): void { Launcher.openApp(id) }
        // Windows: drift (driftwm's canvas) or hypr (Hyprland); restarts your apps
        function wm(m: string): void { if (m === "drift" || m === "hypr") Ui.setWm(m) }
        // Super+Space: music only, never the browser
        function playpause(): void { Ui.playPause() }
        // Alt+Tab / Alt+Shift+Tab
        function next(): void { Switcher.step(1) }
        function prev(): void { Switcher.step(-1) }
        // Super+Tab: zoom out over everything, and back
        // Super+D: the shelf (map, note, timer)
        function shelf(): void { Shelf.toggle() }
        // start a focus timer of that many minutes (0 stops it)
        function timer(min: int): void { if (min > 0) { Shelf.setMinutes(min); Shelf.start() } else Shelf.reset() }
        // open the shelf on map, note or timer
        function shelfTab(name: string): void { Shelf.tab = Math.max(0, ["map", "note", "timer"].indexOf(name)); Shelf.open = true }
        function overview(): void { Spots.toggleOverview() }
    }

    // lock after a while without input (Settings → Lock after); not while something is fullscreen,
    // and not while an app asks to stay awake (videos)
    IdleMonitor {
        enabled: Ui.cfg.lockAfter > 0
        timeout: Math.max(1, Ui.cfg.lockAfter) * 60
        respectInhibitors: true
        onIsIdleChanged: if (isIdle && !Spots.fullscreen) Ui.lock()
    }

    // start the background services right away
    Component.onCompleted: [Notifs.dnd, Sys.cpu, Weather.temp, Spots.current]
}
