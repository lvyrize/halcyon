import QtQuick
import Quickshell
import Quickshell.Widgets

// The shelf's Map: the whole canvas, small. Click a window to go to it, empty space to fly there.
Column {
    id: mp
    spacing: 12
    // on Hyprland: the workspace you're on (there's no canvas to fly around)
    readonly property var wins: Spots._wins.filter(w => !w.is_widget && w.onScreen !== false)
    readonly property real sw_: Quickshell.screens[0] ? Quickshell.screens[0].width : 1920
    readonly property real sh_: Quickshell.screens[0] ? Quickshell.screens[0].height : 1080
    // what you see now, in canvas units (y up, the camera is the middle)
    readonly property var view: ({ x: Spots.camX, y: Spots.camY, w: sw_ / Spots.zoom, h: sh_ / Spots.zoom })
    readonly property var b: {
        let x0 = view.x - view.w / 2, x1 = view.x + view.w / 2, y0 = view.y - view.h / 2, y1 = view.y + view.h / 2
        for (const w of wins) {
            x0 = Math.min(x0, w.position[0] - w.size[0] / 2); x1 = Math.max(x1, w.position[0] + w.size[0] / 2)
            y0 = Math.min(y0, w.position[1] - w.size[1] / 2); y1 = Math.max(y1, w.position[1] + w.size[1] / 2)
        }
        const px = (x1 - x0) * 0.06 + 200, py = (y1 - y0) * 0.06 + 200
        return { x0: x0 - px, x1: x1 + px, y0: y0 - py, y1: y1 + py }
    }
    readonly property real k: Math.min(box.width / (b.x1 - b.x0), box.height / (b.y1 - b.y0))
    readonly property real ox: (box.width - (b.x1 - b.x0) * k) / 2
    readonly property real oy: (box.height - (b.y1 - b.y0) * k) / 2
    function sx(x) { return ox + (x - b.x0) * k }
    function sy(y) { return oy + (b.y1 - y) * k }
    property var hot: null
    property var shown: null             // the last window pointed at, kept while its label fades
    onHotChanged: if (hot) shown = hot

    Rectangle {
        id: box
        width: parent.width; height: 250
        radius: 16
        color: Theme.c(0.035)
        border.width: 1; border.color: Theme.c(0.07)
        clip: true

        // a faint grid, so moving feels like moving
        Repeater {
            model: 7
            Rectangle { required property int index; x: (index + 1) * box.width / 8; width: 1; height: box.height; color: Theme.c(0.03) }
        }
        Repeater {
            model: 4
            Rectangle { required property int index; y: (index + 1) * box.height / 5; height: 1; width: box.width; color: Theme.c(0.03) }
        }

        // click empty canvas: fly there
        MouseArea {
            anchors.fill: parent
            enabled: !Ui.hypr
            cursorShape: Qt.CrossCursor
            onClicked: m => Quickshell.execDetached(["driftwm", "msg", "camera",
                String(Math.round(mp.b.x0 + (m.x - mp.ox) / mp.k)), String(Math.round(mp.b.y1 - (m.y - mp.oy) / mp.k))])
        }

        Repeater {
            model: mp.wins
            Rectangle {
                id: wr
                required property var modelData
                readonly property bool focused: modelData.id === Spots._focus
                x: mp.sx(modelData.position[0] - modelData.size[0] / 2)
                y: mp.sy(modelData.position[1] + modelData.size[1] / 2)
                width: Math.max(6, modelData.size[0] * mp.k)
                height: Math.max(5, modelData.size[1] * mp.k)
                radius: Math.min(5, width / 4)
                color: focused ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.28) : wma.containsMouse ? Theme.c(0.2) : Theme.c(0.11)
                border.width: focused || wma.containsMouse ? 1.5 : 1
                border.color: focused ? Theme.accent : Theme.c(wma.containsMouse ? 0.5 : 0.16)
                Behavior on x { NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutCubic } }
                Behavior on y { NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: Theme.dur(180) } }
                IconImage {
                    anchors.centerIn: parent
                    implicitSize: Math.min(22, Math.floor(Math.min(parent.width, parent.height) * 0.6))
                    visible: implicitSize >= 9
                    source: Launcher.appIcon(wr.modelData.app_id)
                    asynchronous: true
                }
                MouseArea {
                    id: wma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onContainsMouseChanged: mp.hot = containsMouse ? wr.modelData : (mp.hot === wr.modelData ? null : mp.hot)
                    onClicked: Spots.show(wr.modelData)
                }
            }
        }

        // where you are
        Rectangle {
            x: mp.sx(mp.view.x - mp.view.w / 2)
            y: mp.sy(mp.view.y + mp.view.h / 2)
            width: mp.view.w * mp.k
            height: mp.view.h * mp.k
            radius: 4
            color: Theme.c(0.04)
            border.width: 1.5
            border.color: Theme.c(0.55)
            Behavior on x { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutCubic } }
            Behavior on width { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutCubic } }
            Behavior on height { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutCubic } }
            T { x: 5; y: -height - 3; small: true; dim: true; text: "You"; visible: parent.y > 16 }
        }
        // what the pointer is on
        Rectangle {
            x: 8; y: box.height - height - 8
            width: Math.min(box.width - 16, hotT.implicitWidth + 20); height: 26; radius: 9
            color: Theme.ink
            border.width: 1; border.color: Theme.c(0.12)
            opacity: mp.hot ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.dur(140) } }
            T {
                id: hotT
                x: 10; anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 20
                elide: Text.ElideRight
                small: true
                text: { const h = mp.shown
                        return h ? Launcher.appName(h.app_id) + (Spots.numOf(h) ? "  ·  Super+" + Spots.numOf(h) : "") + (h.title ? "  ·  " + h.title : "") : "" }
            }
        }
    }

    // your numbered apps, one click away
    Flow {
        width: parent.width
        spacing: 6
        Repeater {
            model: Object.keys(Spots.nums).map(a => ({ app: a, n: Spots.nums[a] })).sort((x, y) => x.n - y.n)
            Rectangle {
                id: ap
                required property var modelData
                readonly property bool here: Spots.current === modelData.n
                width: 48; height: 48; radius: 14
                color: here ? Theme.c(0.12) : apa.containsMouse ? Theme.c(0.09) : Theme.c(0.05)
                border.width: 1; border.color: here ? Theme.c(0.25) : Theme.c(0.06)
                Behavior on color { ColorAnimation { duration: Theme.dur(180) } }
                IconImage { anchors.centerIn: parent; implicitSize: 26; source: Launcher.appIcon(ap.modelData.app); asynchronous: true }
                Rectangle {
                    x: parent.width - 15; y: -3
                    width: 18; height: 18; radius: 9
                    color: ap.here ? Theme.accent : Theme.ink
                    border.width: 1; border.color: Theme.c(0.2)
                    Text {
                        anchors.centerIn: parent
                        text: ap.modelData.n
                        color: ap.here ? Theme.accentText : Theme.cream
                        font.family: Theme.font; font.pixelSize: 10; font.weight: Font.Bold
                        renderType: Text.QtRendering
                    }
                }
                MouseArea { id: apa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Spots.go(ap.modelData.n) }
            }
        }
    }

    Row {
        spacing: 6
        SidePill { visible: !Ui.hypr; implicitHeight: 32; radius: 11; icon: "maximize-2"; text: "See everything"; onClicked: Spots.toggleOverview() }
        SidePill {
            implicitHeight: 32; radius: 11; icon: "crosshair"; text: "Back to my window"
            onClicked: { const w = mp.wins.find(w => w.id === Spots._focus); if (w) Spots.show(w) }
        }
    }
}
