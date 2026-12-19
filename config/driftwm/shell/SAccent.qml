import QtQuick
import Quickshell
import Quickshell.Io

// Settings → Theme → Accent: the theme's own, a swatch, or a colour picked out of the wallpaper.
Row {
    id: a
    property var spec: ({})
    property string wall: ""
    spacing: 8
    readonly property var swatches: ["#f5c2e7", "#cba6f7", "#89b4fa", "#94e2d5", "#a6e3a1", "#f9e2af", "#fab387", "#f38ba8"]

    Process {
        id: fromWall
        command: ["sh", "-c", 'f=$(head -1 "$HOME/.cache/driftwm-walls/current" 2>/dev/null); [ -f "$f" ] || f=$(swww query 2>/dev/null | sed -n "s/.*image: //p" | head -1); [ -f "$f" ] && magick "$f" -resize 64x64 -colorspace HSL -channel G -fx "G>0.25?G:0" +channel -colorspace sRGB -resize 1x1\\! -modulate 115,260 -format "#%[hex:p{0,0}]" info: | cut -c1-7']
        stdout: StdioCollector { onStreamFinished: { const c = text.trim().toLowerCase(); if (/^#[0-9a-f]{6}$/.test(c)) Ui.cfg.accent = c } }
    }

    SDot { icon: "palette"; on: !Theme.ownAccent; onHit: Ui.cfg.accent = "" }
    Repeater {
        model: a.swatches
        SDot { required property string modelData; fill: modelData; on: Ui.cfg.accent === modelData; onHit: Ui.cfg.accent = modelData }
    }
    SDot { icon: "image"; on: Theme.ownAccent && !a.swatches.includes(Ui.cfg.accent); onHit: fromWall.running = true }
}
