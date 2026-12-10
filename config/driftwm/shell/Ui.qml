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
    readonly property alias cfg: cfg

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
    function isMusic(p) {
        const id = [p.identity, p.desktopEntry, p.dbusName].join(" ").toLowerCase()
        return musicApps.some(m => id.includes(m))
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
            if (hypr) Hyprland.dispatch("hl.dsp.exit()")
            else Quickshell.execDetached(["driftwm", "msg", "action", "quit"])
        }
        else if (a === "reboot") Quickshell.execDetached(["systemctl", "reboot"])
        else if (a === "poweroff") Quickshell.execDetached(["systemctl", "poweroff"])
    }

    function setSides(v) { cfg.sides = v }

    // run a command the way the compositor runs its own, so the app gets the session's
    // environment (not the shell's software renderer)
    function exec(cmd) {
        if (hypr) Hyprland.dispatch("hl.dsp.exec_cmd(" + lua(cmd) + ")")
        else Quickshell.execDetached(["driftwm", "msg", "action", "exec " + cmd])
    }
    function lua(s) { return '"' + String(s).replace(/\\/g, "\\\\").replace(/"/g, '\\"').replace(/\n/g, "\\n") + '"' }
    function set(k, v) { cfg[k] = v }

    // Windows: driftwm's canvas or Hyprland. `hypr` is what's running right now. Switching
    // (bin/switch.sh) closes this compositor and opens the other with the same apps; only the
    // driftwm-dotfiles login session can do that, because its bin/session.sh starts the other.
    // (both, because a Hyprland login can leave its signature behind in systemd's environment)
    readonly property bool hypr: (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || "") !== ""
                                 && Quickshell.env("XDG_CURRENT_DESKTOP") === "Hyprland"
    readonly property bool canSwitch: (Quickshell.env("DRIFTWM_DOTFILES_SESSION") || "") !== ""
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

    FileView {
        path: Quickshell.shellDir + "/settings.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }
        JsonAdapter {
            id: cfg
            property bool sides: true
            property string theme: "cream"
            property string themeMode: "dark"
            property string themeScheme: "scheme-tonal-spot"
            property bool clock24: true
            property bool dockMusic: true
            property bool trackTitle: true
            property bool scrollVolume: true
            property string asciiSize: "fine"     // ASCII wallpaper letters: fine, small, medium, large
            property int lockAfter: 10            // minutes idle before the screen locks, 0 = never
            property string spotLabels: "always"  // label windows when zoomed out: always, tab (Super+Tab only), never
            property bool shelf: true             // the shelf out of the left screen edge
            property bool hotCorner: true         // the top-left corner zooms out over everything
            property string wm: "drift"           // which one the driftwm-dotfiles session starts: drift or hypr
        }
    }
}
