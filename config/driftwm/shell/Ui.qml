pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// Panel state + persistent settings (settings.json).
Singleton {
    id: root
    property string panel: ""          // "", vol, sys, cal, ntf, tray, settings, run, clip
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

    function toggle(p) {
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
        else if (a === "logout") Quickshell.execDetached(["driftwm", "msg", "action", "quit"])
        else if (a === "reboot") Quickshell.execDetached(["systemctl", "reboot"])
        else if (a === "poweroff") Quickshell.execDetached(["systemctl", "poweroff"])
    }

    function setSides(v) { cfg.sides = v }
    function set(k, v) { cfg[k] = v }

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
        }
    }
}
