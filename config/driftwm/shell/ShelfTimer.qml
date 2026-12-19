import QtQuick
import Quickshell
import Quickshell.Widgets

// The shelf's Timer: focus for a while (keeps going while the shelf is away).
Column {
    spacing: 16
    // the ring (scroll on it: a minute more or less)
    Item {
        width: 210; height: 210
        anchors.horizontalCenter: parent.horizontalCenter
        Canvas {
            id: ring
            anchors.fill: parent
            readonly property real p: Shelf.left / Math.max(1, Shelf.total)
            readonly property color fg: Theme.accent
            readonly property color bg: Theme.c(0.08)
            onPChanged: requestPaint()
            onFgChanged: requestPaint()
            onPaint: {
                const g = getContext("2d"), c = width / 2, r = c - 8
                g.reset()
                g.lineWidth = 8; g.lineCap = "round"
                g.strokeStyle = bg
                g.beginPath(); g.arc(c, c, r, 0, Math.PI * 2); g.stroke()
                if (p > 0) {
                    g.strokeStyle = fg
                    g.beginPath(); g.arc(c, c, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * p); g.stroke()
                }
            }
        }
        Column {
            anchors.centerIn: parent
            spacing: 2
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Shelf.clock
                color: Theme.cream
                font.family: Theme.font; font.pixelSize: 46; font.weight: Font.DemiBold
                font.features: { "tnum": 1 }
                renderType: Text.QtRendering
            }
            T {
                anchors.horizontalCenter: parent.horizontalCenter
                dim: true
                text: Shelf.running ? "Focus" : Shelf.left < Shelf.total ? "Paused" : "Ready"
            }
        }
        // scroll on it for a minute more or less
        MouseArea {
            anchors.fill: parent
            onWheel: w => Shelf.add(w.angleDelta.y > 0 ? 1 : -1)
        }
    }
    // how long
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 6
        Repeater {
            model: [5, 15, 25, 50]
            SidePill {
                required property int modelData
                implicitHeight: 32; radius: 11
                text: modelData + " min"
                on: !Shelf.running && Shelf.total === modelData * 60
                onClicked: Shelf.setMinutes(modelData)
            }
        }
    }
    // go / pause, and reset
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 10
        Rectangle {
            width: 132; height: 44; radius: 15
            color: goMa.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent
            scale: goMa.pressed ? 0.97 : 1
            Behavior on scale { NumberAnimation { duration: Theme.dur(140) } }
            Row {
                anchors.centerIn: parent
                spacing: 8
                Icon { name: Shelf.running ? "pause" : "play"; size: 15; dark: true; anchors.verticalCenter: parent.verticalCenter }
                Text {
                    text: Shelf.running ? "Pause" : Shelf.left < Shelf.total ? "Go on" : "Start"
                    color: Theme.accentText
                    font.family: Theme.font; font.pixelSize: 14; font.weight: Font.Bold
                    renderType: Text.QtRendering
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            MouseArea { id: goMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Shelf.running ? Shelf.pause() : Shelf.start() }
        }
        IconBtn { size: 44; icon: "rotate-ccw"; tip: "Reset"; onClicked: Shelf.reset() }
    }
}
