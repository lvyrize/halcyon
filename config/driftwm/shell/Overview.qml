import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets

// Super+Tab on Hyprland: zoom out to every workspace side by side, like driftwm's canvas.
// Drag a window onto another workspace to move it, click one to go there, scroll or drag the
// background to slide along. Super+Tab or Esc zooms back in.
PanelWindow {
    id: ov
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "drift-overview"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    readonly property var me: ov                       // for the windows (their own "ov" hides the id)
    readonly property real k: 0.27                     // a workspace's size when zoomed out
    readonly property real cw: width * k
    readonly property real ch: height * k
    readonly property real gap: 44
    readonly property real cardY: (height - ch) / 2
    function cardX(n) { return (n - 1) * (cw + gap) }
    readonly property var mon: Hyprland.focusedMonitor ? Hyprland.focusedMonitor.lastIpcObject || {} : {}
    readonly property real monX: mon.x || 0
    readonly property real monY: mon.y || 0
    readonly property int active: Spots.activeWs || 1
    // every workspace with something on it, and one empty one past the last to drop into
    readonly property int count: {
        let m = active
        for (const t of Hyprland.toplevels.values) { const w = t.lastIpcObject && t.lastIpcObject.workspace; if (w && w.id > m && w.id <= 9) m = w.id }
        return Math.min(9, Math.max(2, m + 1))
    }
    function wsAt(x, y) {
        if (y < cardY - gap || y > cardY + ch + gap) return 0
        const n = Math.floor(x / (cw + gap)) + 1
        return n >= 1 && n <= count && x - cardX(n) <= cw ? n : 0
    }

    // t: 0 = zoomed in on a workspace (what the screen looks like), 1 = everything
    property real t: 0
    property real viewX: cardX(active) + cw / 2     // the overview point in the middle of the screen
    readonly property real z: 1 / k + (1 - 1 / k) * t
    property int goWs: 0
    property var goWin: null
    property bool closing: false

    function move(tl, n) {
        Ui.hdsp('hl.dsp.window.move({ workspace = ' + n + ', window = "address:0x' + tl.address + '", follow = false })',
                "movetoworkspacesilent " + n + ",address:0x" + tl.address)
        refresh.restart()
    }
    function pickWindow(tl, n) { goWin = tl; close(n) }
    function close(n) {
        if (closing) return
        closing = true
        goWs = n || active
        slide.to = cardX(goWs) + cw / 2
        zoomIn.start()
    }
    function finish() {
        if (goWs !== active) Spots.workspace(goWs)
        if (goWin) Ui.hdsp('hl.dsp.focus({ window = "address:0x' + goWin.address + '" })', "focuswindow address:0x" + goWin.address)
        Spots.hyprOv = false
    }
    Connections { target: Spots; function onOvClose() { ov.close(ov.active) } }

    Component.onCompleted: { Hyprland.refreshToplevels(); Hyprland.refreshMonitors(); zoomOut.start() }
    Timer { id: refresh; interval: 120; onTriggered: Hyprland.refreshToplevels() }
    Connections { target: Hyprland; function onRawEvent(e) { refresh.restart() } }

    NumberAnimation { id: zoomOut; target: ov; property: "t"; from: 0; to: 1; duration: Theme.dur(420); easing.type: Easing.OutCubic }
    ParallelAnimation {
        id: zoomIn
        NumberAnimation { target: ov; property: "t"; to: 0; duration: Theme.dur(380); easing.type: Easing.InOutCubic }
        NumberAnimation { id: slide; target: ov; property: "viewX"; duration: Theme.dur(380); easing.type: Easing.InOutCubic }
        onFinished: ov.finish()
    }

    // the wallpaper once, for every workspace
    property string wall: ""
    Process {
        running: true
        command: ["sh", "-c", 'f=$(head -1 "$HOME/.cache/driftwm-walls/current" 2>/dev/null); [ -f "$f" ] || f=$(swww query 2>/dev/null | sed -n "s/.*image: //p" | head -1); [ -f "$f" ] || f=$(hyprctl hyprpaper listactive 2>/dev/null | sed -n "s/.* = //p" | head -1); case "$f" in *.png|*.jpg|*.jpeg|*.webp|*.PNG|*.JPG) echo "$f";; esac']
        stdout: StdioCollector { onStreamFinished: ov.wall = text.trim() }
    }

    Item {
        id: stage
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: ov.close(ov.active)
        Keys.onLeftPressed: ov.viewX = Math.max(ov.cw / 2, ov.viewX - ov.cw - ov.gap)
        Keys.onRightPressed: ov.viewX = Math.min(ov.cardX(ov.count) + ov.cw / 2, ov.viewX + ov.cw + ov.gap)
        Keys.onReturnPressed: ov.close(ov.wsAt(ov.viewX, ov.cardY + ov.ch / 2) || ov.active)
        Behavior on opacity { NumberAnimation { duration: Theme.dur(200) } }

        // backdrop: the wallpaper, blurred, under a dark veil (as in the picker and Settings)
        Item {
            anchors.fill: parent
            opacity: ov.t
            Rectangle { anchors.fill: parent; color: Theme.ink }
            Image {
                id: bgWall
                anchors.fill: parent; anchors.margins: -60
                source: ov.wall ? "file://" + ov.wall : ""
                sourceSize.width: 640
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: false
            }
            MultiEffect { anchors.fill: bgWall; source: bgWall; blurEnabled: true; blur: 1; blurMax: 64; saturation: 0.2; opacity: 0.85 }
            Rectangle { anchors.fill: parent; color: Theme.k(0.45) }
        }

        // drag or scroll the background to slide along
        MouseArea {
            anchors.fill: parent
            property real lastX: 0
            onPressed: m => lastX = m.x
            onPositionChanged: m => { ov.viewX -= (m.x - lastX) / ov.z; lastX = m.x }
            onWheel: w => {
                const d = w.angleDelta.y !== 0 ? -w.angleDelta.y : w.angleDelta.x
                ov.viewX = Math.max(ov.cw / 2, Math.min(ov.cardX(ov.count) + ov.cw / 2, ov.viewX + d / 120 * (ov.cw + ov.gap) * 0.5))
            }
            onClicked: ov.close(ov.active)
        }

        Item {
            id: strip
            transformOrigin: Item.TopLeft
            scale: ov.z
            x: ov.width / 2 - ov.viewX * ov.z
            y: ov.height / 2 - (ov.height / 2) * ov.z
            width: ov.cardX(ov.count) + ov.cw; height: ov.height

            Repeater {
                model: ov.count
                Item {
                    id: card
                    required property int index
                    readonly property int n: index + 1
                    x: ov.cardX(n); y: ov.cardY
                    width: ov.cw; height: ov.ch
                    ClippingRectangle {
                        anchors.fill: parent
                        radius: 16 * ov.t / ov.z
                        color: Theme.ink
                        Image {
                            anchors.fill: parent
                            source: ov.wall ? "file://" + ov.wall : ""
                            sourceSize.width: 960
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                    }
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -3 / ov.z
                        radius: 16 * ov.t / ov.z + 3 / ov.z
                        color: "transparent"
                        border.width: 2 / ov.z
                        border.color: Theme.cream
                        opacity: (card.n === ov.active ? 0.9 : cm.containsMouse ? 0.35 : 0) * ov.t
                        Behavior on opacity { NumberAnimation { duration: Theme.dur(200) } }
                    }
                    T {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: parent.height + 12
                        text: card.n
                        font.pixelSize: 14
                        dim: card.n !== ov.active
                        opacity: ov.t
                    }
                    MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; onClicked: ov.close(card.n) }
                }
            }
            Repeater {
                model: Hyprland.toplevels
                OvWin { required property var modelData; tl: modelData; ov: me }
            }
        }
    }
}
