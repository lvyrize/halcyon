import QtQuick
import Quickshell
import Quickshell.Wayland

// Settings → Theme → Effects: snow, rain, leaves or stars around the island, or whichever fits
// the weather outside. A small click-through window under the island, stepped by one 30 Hz
// timer, on the desktop layer (behind windows and the island); it sleeps while something is fullscreen.
PanelWindow {
    id: s
    property string kind: "snow"
    anchors.top: true
    implicitWidth: 680
    implicitHeight: 340
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom          // on the desktop: under windows, the island and its panels
    WlrLayershell.namespace: "drift-effects"
    mask: Region {}
    visible: !Spots.fullscreen
    property real t: 0
    Timer { interval: 33; repeat: true; running: s.visible; onTriggered: s.t += 0.033 }

    Repeater {
        model: s.kind === "stars" ? 34 : s.kind === "rain" ? 40 : 26
        Rectangle {
            required property int index
            // each one its own size, speed, sway and start, from its number
            readonly property real a: (index * 0.618034) % 1
            readonly property real b: (index * 0.414214 + 0.3) % 1
            readonly property real speed: s.kind === "rain" ? 320 + a * 160 : s.kind === "leaves" ? 22 + a * 22 : 26 + a * 34
            readonly property real life: (s.height - 20) / speed
            readonly property real age: (s.t + b * life) % life
            readonly property real k: age / life                    // 0 at the island, 1 at the bottom
            readonly property real twinkle: 0.5 + 0.5 * Math.sin(s.t * (1.2 + a * 2) + index * 2.3)

            width: s.kind === "rain" ? 1.5 : s.kind === "leaves" ? 5 + a * 3 : s.kind === "stars" ? 2 + Math.round(a * 2) : 2 + Math.round(a * 3)
            height: s.kind === "rain" ? 10 + a * 8 : s.kind === "leaves" ? width * 0.6 : width
            radius: s.kind === "rain" ? 1 : s.kind === "leaves" ? height / 2 : width / 2
            color: s.kind === "leaves" ? ["#d98b3a", "#c45c2a", "#e0b04a", "#a8502a"][index % 4] : Theme.cream
            rotation: s.kind === "rain" ? 12 : s.kind === "leaves" ? s.t * (60 + a * 80) + index * 40 : 0

            x: s.kind === "stars" ? 30 + a * (s.width - 60)
             : s.width / 2 + (b - 0.5) * (300 + k * 300) + (s.kind === "rain" ? -age * speed * 0.2 : Math.sin(s.t * (0.8 + a) + index) * (s.kind === "leaves" ? 26 : 10))
            y: s.kind === "stars" ? 30 + b * (s.height - 80) : 22 + age * speed
            opacity: s.kind === "stars" ? (0.15 + 0.75 * twinkle) * (1 - b * 0.6)
                   : Math.min(1, k * 6) * (1 - k) * (s.kind === "rain" ? 0.4 : 0.45 + a * 0.45)
        }
    }
}
