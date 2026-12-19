import QtQuick
import QtQuick.Effects

// Settings → Theme: a tile for each colour theme, drawn in its own colours, and one that takes
// them from the wallpaper (matugen).
Flow {
    id: f
    // [key, label, foreground, background]: the same list as bin/theme.py
    readonly property var presets: [
        ["cream", "Cream", "#fdf5c9", "#0c0c0a"], ["paper", "Paper", "#16150f", "#fdf5c9"],
        ["mono", "Mono", "#f0f0f0", "#0a0a0a"], ["sage", "Sage", "#d9e6c6", "#0e120c"],
        ["gruvbox", "Gruvbox", "#ebdbb2", "#1d2021"], ["nord", "Nord", "#e5e9f0", "#2b303b"],
        ["rose", "Rosé", "#e0def4", "#191724"]
    ].concat(Ui.plain ? [] : [["wallpaper", "From wallpaper", "", ""]])
    readonly property real tileW: Math.floor((width - 3 * spacing) / 4)
    width: parent ? parent.width : 600
    spacing: 12

    Repeater {
        model: f.presets
        Item {
            id: t
            required property var modelData
            readonly property bool on: Ui.cfg.theme === modelData[0]
            readonly property bool wall: modelData[0] === "wallpaper"
            readonly property color fg: wall ? Theme.cream : modelData[2]
            readonly property color bg: wall ? Theme.ink : modelData[3]
            width: f.tileW; height: 112
            RectangularShadow {
                anchors.fill: box
                radius: box.radius; blur: 24; offset.y: 8
                color: Qt.rgba(0, 0, 0, tm.containsMouse || t.on ? 0.5 : 0.3)
                scale: box.scale
            }
            Rectangle {
                id: box
                scale: tm.pressed ? 0.97 : tm.containsMouse ? 1.035 : 1
                Behavior on scale { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutCubic } }
                width: parent.width; height: 86; radius: 18
                color: t.bg
                border.width: t.on ? 2 : 1
                border.color: t.on ? Theme.accent : tm.containsMouse ? Theme.c(0.3) : Theme.c(0.10)
                Behavior on border.color { ColorAnimation { duration: Theme.dur(200) } }
                // a tiny island hanging from the top, and two lines of "text"
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width * 0.46; height: 14
                    bottomLeftRadius: 7; bottomRightRadius: 7
                    color: Qt.darker(t.bg, t.wall ? 1 : 1.25)
                    border.width: 1; border.color: Qt.rgba(t.fg.r, t.fg.g, t.fg.b, 0.14)
                    Rectangle { anchors.centerIn: parent; width: 18; height: 4; radius: 2; color: t.fg }
                }
                Column {
                    x: 16; y: 34
                    spacing: 7
                    Rectangle { width: box.width * 0.52; height: 6; radius: 3; color: t.fg }
                    Rectangle { width: box.width * 0.34; height: 6; radius: 3; color: Qt.rgba(t.fg.r, t.fg.g, t.fg.b, 0.45) }
                }
                Icon { visible: t.wall; name: "sparkles"; size: 18; anchors.right: parent.right; anchors.rightMargin: 16; y: 34 }
                Row {
                    visible: !t.wall
                    anchors.right: parent.right; anchors.rightMargin: 14; y: 34
                    spacing: 5
                    Rectangle { width: 12; height: 12; radius: 6; color: t.fg }
                    Rectangle { width: 12; height: 12; radius: 6; color: t.bg; border.width: 1; border.color: Qt.rgba(t.fg.r, t.fg.g, t.fg.b, 0.4) }
                }
            }
            T {
                anchors.horizontalCenter: parent.horizontalCenter
                y: box.height + 8
                text: t.modelData[1]
                bold: t.on
                opacity: t.on ? 1 : 0.7
            }
            MouseArea { id: tm; anchors.fill: box; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Ui.setTheme(t.modelData[0]) }
        }
    }
}
