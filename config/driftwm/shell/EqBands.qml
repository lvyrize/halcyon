import QtQuick

// The equalizer's ten bands: drag a bar up or down (±12 dB), double-click to zero it.
Row {
    id: e
    readonly property real colW: (width - 9 * spacing) / 10
    spacing: 4
    height: 118
    Repeater {
        model: Eq.freqs.length
        Item {
            id: band
            required property int index
            readonly property real g: Eq.gains[index]
            readonly property real k: (g + 12) / 24          // 0 bottom, 1 top
            width: e.colW; height: e.height
            T {
                anchors.horizontalCenter: parent.horizontalCenter
                text: (band.g > 0 ? "+" : "") + band.g
                small: true; dim: !bm.containsMouse && !bm.pressed
                opacity: bm.containsMouse || bm.pressed || band.g !== 0 ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.dur(200) } }
            }
            Rectangle {
                id: track
                y: 18; height: parent.height - 38
                width: 6; radius: 3
                anchors.horizontalCenter: parent.horizontalCenter
                color: Theme.c(0.10)
                // filled from the 0 dB line to the gain
                Rectangle {
                    width: parent.width; radius: 3
                    color: Theme.accent
                    y: Math.min(track.height / 2, track.height * (1 - band.k))
                    height: Math.max(2, Math.abs(track.height * (1 - band.k) - track.height / 2))
                }
                Rectangle {
                    width: 14; height: 14; radius: 7
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: track.height * (1 - band.k) - 7
                    color: Theme.cream
                    border.width: 3; border.color: Theme.accent
                    scale: bm.pressed ? 1.2 : bm.containsMouse ? 1.1 : 1
                    Behavior on scale { NumberAnimation { duration: Theme.dur(160) } }
                }
            }
            T {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                text: Eq.labels[band.index]; small: true; dim: true
            }
            MouseArea {
                id: bm
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                function at(y) { return Math.max(-12, Math.min(12, (1 - (y - track.y) / track.height) * 24 - 12)) }
                onPressed: m => Eq.setGain(band.index, at(m.y))
                onPositionChanged: m => { if (pressed) Eq.setGain(band.index, at(m.y)) }
                onDoubleClicked: Eq.setGain(band.index, 0)
                onWheel: w => Eq.setGain(band.index, band.g + (w.angleDelta.y > 0 ? 1 : -1))
            }
        }
    }
}
