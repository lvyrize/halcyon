import QtQuick
import Quickshell
import Quickshell.Io

// settings.json: every setting the shell has. The dock (Ui.cfg) and the Settings window
// (settings.qml) each keep one of these; a change written by either reaches the other.
FileView {
    id: f
    property alias data: a
    path: Quickshell.shellDir + "/settings.json"
    watchChanges: true
    onFileChanged: reload()
    onAdapterUpdated: writeAdapter()
    onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }

    JsonAdapter {
        id: a
        // ---- general ----
        property bool clock24: true
        property bool clockSeconds: false
        property string clockDate: "hover"        // the date in the dock: hover, always, never
        property string avatar: ""                // profile picture on the lock screen
        property string weatherCity: ""           // empty: found from your connection
        property string weatherUnit: "metric"     // metric or imperial
        property int weatherEvery: 30             // minutes between weather updates

        // ---- theme ----
        property string theme: "cream"
        property string leftButtons: "tray,vol"          // the island's buttons, by name (IslandBtns.qml)
        property string rightButtons: "settings,ntf"
        property bool eqOn: false                        // the sound panel's equalizer
        property string eq: "0,0,0,0,0,0,0,0,0,0"        // its ten gains, dB
        property string chips: ""                        // beside the clock: weather, cpu, gpu, mem, temp, net
        property string accent: ""                // "" follows the theme, else #rrggbb
        property string animSpeed: "normal"       // slow, normal, fast, off
        property string themeMode: "dark"
        property string themeScheme: "scheme-tonal-spot"
        property string font: "Iosevka NF"
        property int radius: 16                   // the island's corners (panels add a little)
        property int islandOpacity: 78            // percent: how solid the glass is
        property string soundPack: "off"                 // off, freedesktop, ocean (Sfx.qml)
        property int soundVolume: 60
        property bool sfx_volume: true
        property bool sfx_shot: true
        property bool sfx_lock: true
        property bool sfx_unlock: true
        property bool screenTime: true                   // count time per app (ScreenTime.qml)
        property string widgets: ""                      // clock, weather, music, calendar (Widgets.qml)
        property string widgetCorner: "topleft"
        property int rotateEvery: 0                      // minutes between wallpapers, 0 = off (the picker's shuffle)
        property string rotateFolder: ""                 // "" = all of ~/Pictures/Wallpapers
        property string effect: "none"            // none, snow, rain, leaves, stars, weather
        property string asciiSize: "fine"         // ASCII wallpaper letters: fine, small, medium, large

        // ---- island ----
        property bool sides: true
        property int islandWidth: 270
        property bool scrollVolume: true
        property bool dockMusic: true
        property bool trackTitle: true
        property int titleSeconds: 4
        property int waveBars: 5
        property string musicExtra: ""            // more music apps (desktop ids), comma separated
        property string musicOff: ""              // built-in music apps you switched off
        property bool wsPill: true                // Hyprland: dots when you switch workspace
        property int wsTime: 1400                 // ms the dots stay
        property int wsDots: 8

        // ---- launcher ----
        property int launcherWidth: 620
        property int launcherRows: 6
        property string terminal: "kitty"
        property bool smartSort: true
        property string webSearch: "duckduckgo"   // none, duckduckgo, google, startpage, brave

        // ---- on-screen display ----
        property bool osdVolume: true
        property bool osdCaps: true
        property bool osdNum: false
        property int osdTime: 1600

        // ---- notifications ----
        property bool dnd: false
        property bool toasts: true                // pop new ones out of the island
        property bool rightClickClose: true
        property int toutLow: 4                   // seconds; 0 = until clicked
        property int toutNormal: 5
        property int toutCritical: 0
        property bool overrideTimeouts: false
        property bool ntfSound: false
        property string ntfSoundFile: "/usr/share/sounds/freedesktop/stereo/message.oga"

        // ---- screenshot ----
        property string shotDir: ""               // empty: Pictures/Screenshots
        property bool shotRelease: true           // a photo is taken when you let go
        property string ocrLang: "eng"
        property bool shotPreview: true

        // ---- lock and idle ----
        property int lockAfter: 10                // minutes idle before the screen locks, 0 = never
        property bool lockMusic: true             // what's playing, on the lock screen
        property int screenOffAfter: 0            // Hyprland only
        property int suspendAfter: 0
        property bool idleRespect: true           // apps that ask to stay awake (videos) win
        property bool idleMedia: true             // music playing keeps it awake
        property bool caffeine: false             // stay awake, whatever

        // ---- shelf ----
        property bool shelf: true                 // the shelf out of the screen edges
        property bool hotCorner: true             // the top-left corner zooms out over everything
        property string spotLabels: "always"      // label windows when zoomed out: always, tab, never

        // ---- windows ----
        property string wm: "drift"               // which one the Halcyon session starts: drift or hypr
    }
}
