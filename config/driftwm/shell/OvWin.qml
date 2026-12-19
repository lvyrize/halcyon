import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

// One window in the Hyprland overview: a live picture of it, dragged to another workspace to
// move it there, clicked to go to it.
Item {
    id: w
    required property var tl            // HyprlandToplevel
    required property var ov            // the Overview
    readonly property var ipc: tl.lastIpcObject || ({})
    readonly property int ws: ipc.workspace ? ipc.workspace.id : 0
    readonly property real k: ov.k
    readonly property real homeX: ov.cardX(ws) + ((ipc.at ? ipc.at[0] : 0) - ov.monX) * k
    readonly property real homeY: ov.cardY + ((ipc.at ? ipc.at[1] : 0) - ov.monY) * k
    visible: ws >= 1 && ws <= ov.count && !!ipc.size
    x: homeX; y: homeY
    width: (ipc.size ? ipc.size[0] : 0) * k
    height: (ipc.size ? ipc.size[1] : 0) * k
    z: ma.drag.active ? 50 : ipc.floating ? 20 : 10
    Behavior on x { enabled: !ma.drag.active; NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutCubic } }
    Behavior on y { enabled: !ma.drag.active; NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutCubic } }
    scale: ma.drag.active ? 1.05 : 1
    Behavior on scale { NumberAnimation { duration: Theme.dur(180); easing.type: Easing.OutCubic } }

    ClippingRectangle {
        anchors.fill: parent
        radius: 8
        color: Theme.c(0.08)
        border.width: 1
        border.color: ma.containsMouse || ma.drag.active ? Theme.cream : Theme.c(0.12)
        ScreencopyView {
            id: shot
            anchors.fill: parent
            captureSource: w.tl.wayland
            live: true
        }
        IconImage {
            visible: !shot.hasContent
            anchors.centerIn: parent
            implicitSize: Math.min(48, parent.height * 0.5)
            source: Launcher.appIcon(w.ipc.class || "")
        }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.PointingHandCursor
        drag.target: w
        drag.threshold: 6
        onReleased: {
            if (!drag.active) return
            const n = w.ov.wsAt(w.x + w.width / 2, w.y + w.height / 2)
            if (n && n !== w.ws) w.ov.move(w.tl, n)
            w.x = Qt.binding(() => w.homeX); w.y = Qt.binding(() => w.homeY)
        }
        onClicked: w.ov.pickWindow(w.tl, w.ws)
    }
}
