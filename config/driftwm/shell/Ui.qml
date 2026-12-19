pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Mpris

// Panel state + persistent settings (settings.json).
Singleton {
    id: root
    property string panel: ""          // "", vol, sys, cal, ntf, tray, settings, run, clip, switch, spots
    property int calOffset: 0
    readonly property bool sides: cfg.sides
    readonly property alias cfg: cfgFile.data

    // settings, read anywhere as Ui.cfg.<name>
    readonly property bool clock24: cfg.clock24
    readonly property bool dockMusic: cfg.dockMusic
    readonly property bool trackTitle: cfg.trackTitle
    readonly property bool scrollVolume: cfg.scrollVolume

    // The dock only follows music players. Browsers (TikTok, YouTube) and video players also
    // report as media players; leaving them out keeps the island from jumping around.
    // Add an app here by a word from its name.
    readonly property var musicApps: [
        "sonora", "spotify", "spotube", "tidal", "cider", "youtube music", "youtube-music", "deezer", "qobuz",
        "plexamp", "feishin", "supersonic", "sublime-music", "nuclear", "amberol", "rhythmbox", "elisa",
        "strawberry", "lollypop", "clementine", "quodlibet", "audacious", "deadbeef", "g4music", "gapless",
        "harmonoid", "tauon", "musikcube", "euphonica", "termusic", "ncspot", "cmus", "mpd", "kew"
    ]
    readonly property var musicExtra: cfg.musicExtra.split(",").map(m => m.trim().toLowerCase()).filter(m => m)
    readonly property var musicOff: cfg.musicOff.split(",").map(m => m.trim().toLowerCase()).filter(m => m)
    function isMusic(p) {
        const id = [p.identity, p.desktopEntry, p.dbusName].join(" ").toLowerCase()
        return !musicOff.some(m => id.includes(m)) && musicApps.concat(musicExtra).some(m => id.includes(m))
    }
    readonly property var players: Mpris.players.values.filter(p => isMusic(p))
    readonly property var player: players.find(p => p.isPlaying) || players[0] || null
    function playPause() { if (player) player.togglePlaying() }

    property bool launcher: false      // the launcher card (Super+R)
    property string launcherText: ""   // what to have typed in it when it opens
    property int launcherTab: 0        // which tab it opens on: apps, windows, emoji, files
    signal launcherBye()               // fade the open launcher out
    function launch(tab, text) {
        panel = ""
        if (launcher && launcherTab === tab && !text) { launcherBye(); return }
        launcherTab = tab; launcherText = text || ""
        launcher = true
    }
    function toggle(p) {
        // Settings is its own window (settings.qml), started and closed by bin/settings.sh
        if (p === "settings" || p.startsWith("settings:")) {
            panel = ""
            Quickshell.execDetached([Quickshell.shellDir + "/bin/settings.sh"].concat(p.includes(":") ? [p.split(":")[1]] : []))
            return
        }
        if (p === "run") { if (launcher) launcherBye(); else launch(0, ""); return }
        if (p === "cal") calOffset = 0
        panel = panel === p ? "" : p
    }
    // a screenshot was taken (bin/shot.sh): the dock shows a preview
    signal shotTaken(string path)

    function lock() { Quickshell.execDetached([Quickshell.shellDir + "/bin/lock.sh"]) }
    function power(a) {
        panel = ""
        if (a === "lock") lock()
        else if (a === "suspend") Quickshell.execDetached([Quickshell.shellDir + "/bin/lock.sh", "--suspend"])
        else if (a === "logout") {
            if (hypr) hdsp("hl.dsp.exit()", "exit")
            else Quickshell.execDetached(["driftwm", "msg", "action", "quit"])
        }
        else if (a === "reboot") Quickshell.execDetached(["systemctl", "reboot"])
        else if (a === "poweroff") Quickshell.execDetached(["systemctl", "poweroff"])
    }

    function setSides(v) { cfg.sides = v }

    // run a command the way the compositor runs its own, so the app gets the session's
    // environment (not the shell's software renderer)
    function exec(cmd) {
        if (hypr) hdsp("hl.dsp.exec_cmd(" + lua(cmd) + ")", "exec " + cmd)
        else Quickshell.execDetached(["driftwm", "msg", "action", "exec " + cmd])
    }
    function lua(s) { return '"' + String(s).replace(/\\/g, "\\\\").replace(/"/g, '\\"').replace(/\n/g, "\\n") + '"' }
    function set(k, v) { cfg[k] = v }

    // Windows: driftwm's canvas or Hyprland. `hypr` is what's running right now. Switching
    // (bin/switch.sh) closes this compositor and opens the other with the same apps; only the
    // Halcyon login session can do that, because its bin/session.sh starts the other.
    // (both, because a Hyprland login can leave its signature behind in systemd's environment)
    readonly property bool hypr: (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || "") !== ""
                                 && Quickshell.env("XDG_CURRENT_DESKTOP") === "Hyprland"
    readonly property bool canSwitch: (Quickshell.env("HALCYON_SESSION") || "") !== ""
    // Hyprland on its own (install-island.sh), not the Halcyon session: the wallpaper,
    // the window borders and the Drift/Hyprland switch belong to the user's own setup there
    readonly property bool plain: hypr && !canSwitch && serpSwitch === ""
    // your own Hyprland, taking turns with serpantinum: serpantinum-mods/scripts/shell-mode.sh
    // starts the island with ISLAND_SERP set to itself, so Settings can switch back
    readonly property string serpSwitch: hypr ? (Quickshell.env("ISLAND_SERP") || "") : ""
    function toSerpantinum() { panel = ""; Quickshell.execDetached([serpSwitch, "serpantinum"]) }

    // Hyprland 0.57 takes Lua in `dispatch` (hl.dsp.focus(...)), older ones the classic words
    // (focuswindow ...). Which one, from `hyprctl version`; until that answers, guess Lua.
    property bool hyprLua: true
    function hdsp(luaCmd, classic) { Hyprland.dispatch(hyprLua ? luaCmd : classic) }
    Process {
        running: root.hypr
        command: ["hyprctl", "-j", "version"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = /"tag"\s*:\s*"v?(\d+)\.(\d+)/.exec(text) || /"version"\s*:\s*"v?(\d+)\.(\d+)/.exec(text)
                if (m) root.hyprLua = Number(m[1]) > 0 || Number(m[2]) >= 57
            }
        }
    }
    function setWm(m) {
        if ((m === "hypr") === hypr || !canSwitch) return
        Quickshell.execDetached([Quickshell.shellDir + "/bin/switch.sh", m])
    }

    // theme: a preset name, or "wallpaper" (matugen)
    function setTheme(name, mode, scheme) {
        cfg.theme = name
        if (mode) cfg.themeMode = mode
        if (scheme) cfg.themeScheme = scheme
        Quickshell.execDetached([Quickshell.shellDir + "/bin/theme.py", cfg.theme, cfg.themeMode, cfg.themeScheme])
    }

    Cfg { id: cfgFile }
}
