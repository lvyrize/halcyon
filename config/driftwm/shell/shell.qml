//@ pragma UseQApplication
// drift shell: island bar + panels + notifications for driftwm
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris

ShellRoot {
    id: root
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
    // Settings → Theme → Effects: what falls (or twinkles) under the island
    readonly property string effect: {
        const e = Ui.cfg.effect
        if (e !== "weather") return e === "none" ? "" : e
        const i = Weather.icon, m = new Date().getMonth()
        return i === "cloud-snow" ? "snow" : /rain|drizzle|lightning/.test(i) ? "rain"
             : i === "moon" ? "stars" : m >= 8 && m <= 10 ? "leaves" : ""
    }
    // Super+Tab on Hyprland: every workspace side by side
    LazyLoader {
        active: Spots.hyprOv
        Overview { screen: Quickshell.screens[0] }
    }
    LazyLoader {
        active: Ui.cfg.widgets !== ""
        Widgets { screen: Quickshell.screens[0] }
    }
    LazyLoader {
        active: root.effect !== ""
        Effects { screen: Quickshell.screens[0]; kind: root.effect }
    }
    LazyLoader {
        active: Ui.launcher
        LauncherWin {}
    }
    // Hyprland draws no wallpaper of its own (driftwm does); on plain Hyprland it's yours
    LazyLoader {
        active: Ui.hypr && !Ui.plain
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
        function spot(d: int): void { Spots.step(d) }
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
        // open the shelf on map, note, timer, calc or system
        function shelfTab(name: string): void { Shelf.openTab(name) }
        // bring the shelf out at an edge: left, right, top or bottom (wide: with its panel open)
        function shelfAt(side: string, wide: bool): void { Shelf.outAt(side, wide) }
        function overview(): void { Spots.toggleOverview() }
        // change a setting from a script: set clockSeconds true, set radius 20, set terminal foot
        function set(key: string, value: string): string {
            if (!(key in Ui.cfg) || typeof Ui.cfg[key] === "function") return "no such setting: " + key
            const old = Ui.cfg[key]
            Ui.cfg[key] = typeof old === "boolean" ? value === "true" || value === "on" || value === "1"
                        : typeof old === "number" ? Number(value) : value
            return key + " = " + Ui.cfg[key]
        }
        function get(key: string): string { return key in Ui.cfg ? String(Ui.cfg[key]) : "no such setting: " + key }
        // open Settings, on a tab if given (general, theme, island, launcher, ntf, idle…)
        function settings(tab: string): void { Ui.toggle(tab ? "settings:" + tab : "settings") }
    }

    // Settings → Idle: lock, screen off and suspend after a while without input. Not while
    // Stay awake is on, not while music plays (if asked), and not while something is fullscreen
    // or an app asks to stay awake (videos, calls; if asked)
    readonly property bool awake: Ui.cfg.caffeine || (Ui.cfg.idleMedia && Mpris.players.values.some(p => p.isPlaying))
    IdleMonitor {
        enabled: Ui.cfg.lockAfter > 0 && !root.awake
        timeout: Math.max(1, Ui.cfg.lockAfter) * 60
        respectInhibitors: Ui.cfg.idleRespect
        onIsIdleChanged: if (isIdle && !Spots.fullscreen) Ui.lock()
    }
    IdleMonitor {
        enabled: Ui.hypr && Ui.cfg.screenOffAfter > 0 && !root.awake
        timeout: Math.max(1, Ui.cfg.screenOffAfter) * 60
        respectInhibitors: Ui.cfg.idleRespect
        onIsIdleChanged: {
            if (isIdle && !Spots.fullscreen) Ui.hdsp('hl.dsp.dpms({ action = "off" })', "dpms off")
            else if (!isIdle) Ui.hdsp('hl.dsp.dpms({ action = "on" })', "dpms on")
        }
    }
    IdleMonitor {
        enabled: Ui.cfg.suspendAfter > 0 && !root.awake
        timeout: Math.max(1, Ui.cfg.suspendAfter) * 60
        respectInhibitors: Ui.cfg.idleRespect
        onIsIdleChanged: if (isIdle && !Spots.fullscreen) Ui.power("suspend")
    }

    // start the background services right away
    Component.onCompleted: [Notifs.dnd, Sys.cpu, Weather.temp, Spots.current, Eq.on, ScreenTime.dirty, Rotate.every]
}
