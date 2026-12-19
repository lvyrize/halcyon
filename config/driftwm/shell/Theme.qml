pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Colours come from theme.json (written by bin/theme.py: a preset or the wallpaper via matugen).
// "cream" is the foreground and "ink" the background, whatever the theme actually is.
Singleton {
    property color cream: th.fg
    property color ink: th.bg
    // highlights (active buttons, toggles, sliders); presets use the foreground, matugen its primary
    // Settings → Theme → Accent overrides it
    readonly property bool ownAccent: /^#[0-9a-fA-F]{6}$/.test(Ui.cfg.accent)
    property color accent: ownAccent ? Ui.cfg.accent : th.accent !== "" ? th.accent : th.fg
    property color accentText: ownAccent ? (0.2126 * accent.r + 0.7152 * accent.g + 0.0722 * accent.b > 0.55 ? "#101010" : "#f6f6f6")
                             : th.accentText !== "" ? th.accentText : th.bg
    // Settings → Theme → Animations: every duration in the shell goes through dur()
    readonly property real speed: ({ slow: 1.6, normal: 1, fast: 0.55, off: 0 })[Ui.cfg.animSpeed] ?? 1
    function dur(ms) { return Math.round(ms * speed) }
    readonly property bool light: th.light
    readonly property string name: th.name
    readonly property string iconDir: th.iconDir !== "" ? "file://" + th.iconDir : Quickshell.shellDir + "/icons"
    readonly property string font: Ui.cfg.font || "Iosevka NF"
    // Settings → Theme: the island's corners and how solid it is
    readonly property int radius: Math.max(4, Ui.cfg.radius)
    readonly property real solid: Math.max(0.4, Math.min(1, Ui.cfg.islandOpacity / 100))
    readonly property color island: Qt.rgba(ink.r, ink.g, ink.b, solid)
    // the glass every panel is made of: that same see-through ink, and a light edge
    readonly property color glass: island
    readonly property color edge: c(0.13)
    readonly property int barHeight: 38          // the dock strip; windows start 6px below it
    readonly property int morph: 550             // island grow/shrink time
    readonly property var curve: [0.32, 0.72, 0, 1, 1, 1]   // smooth, Apple-like, no overshoot
    function c(a) { return Qt.rgba(cream.r, cream.g, cream.b, a) }
    function k(a) { return Qt.rgba(ink.r, ink.g, ink.b, a) }

    Behavior on cream { ColorAnimation { duration: 600; easing.type: Easing.InOutQuad } }
    Behavior on ink { ColorAnimation { duration: 600; easing.type: Easing.InOutQuad } }
    Behavior on accent { ColorAnimation { duration: 600; easing.type: Easing.InOutQuad } }
    Behavior on accentText { ColorAnimation { duration: 600; easing.type: Easing.InOutQuad } }

    FileView {
        path: Quickshell.shellDir + "/theme.json"
        watchChanges: true
        onFileChanged: reload()
        JsonAdapter {
            id: th
            property string name: "cream"
            property string fg: "#fdf5c9"
            property string bg: "#0c0c0a"
            property string accent: ""
            property string accentText: ""
            property bool light: false
            property string iconDir: ""
        }
    }
}
