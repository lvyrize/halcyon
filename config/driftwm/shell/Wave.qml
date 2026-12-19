import QtQuick

// Little animated waveform for "now playing". Stepped by a 30 Hz timer instead of
// running animations, so the bar redraws 30 times a second while music plays, not 240.
Row {
    id: w
    property bool playing: true
    property int barHeight: 16
    property real t: 0                  // ms of waveform played; holds still when paused
    spacing: 2.5
    height: barHeight
    // the real thing (cava), when asked for in Settings and it's sending
    readonly property bool live: Ui.cfg.visualizer && Cava.levels.length > 0
    readonly property bool active: w.playing && w.visible
    Timer {
        interval: 33
        repeat: true
        running: w.active && !w.live
        onTriggered: w.t += interval
    }
    Repeater {
        model: [1100, 900, 1300, 1000, 1200, 950, 1250, 1050, 1150].slice(0, Math.max(3, Math.min(9, Ui.cfg.waveBars)))
        Rectangle {
            required property int modelData
            required property int index
            // 0..1 through this bar's own up-and-down, each bar a little behind the last
            readonly property real ph: (((w.t - index * 130) % modelData) + modelData) % modelData / modelData
            width: 3
            radius: 1.5
            color: Theme.accent
            anchors.verticalCenter: parent.verticalCenter
            height: w.barHeight * (0.25 + 0.75 * (w.live ? (Cava.levels[index] || 0) : 0.5 - 0.5 * Math.cos(2 * Math.PI * ph)))
        }
    }
}
