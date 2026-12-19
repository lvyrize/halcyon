import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

// When you zoom out, every window gets a small label above it with its Super+number, icon and
// name, so the canvas reads like a map. The one you were in has the number lit up.
// Clicks go through to the windows underneath.
PanelWindow {
    id: zl
    required property var modelData
    screen: modelData
    // labels on any zoom-out, only on Super+Tab, or never (Settings → Zoom-out labels)
    readonly property string mode: Ui.cfg.spotLabels
    readonly property bool active: Spots.zoom < 0.9 && (mode === "always" || (mode === "tab" && Spots.overview))
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "drift-map"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}
    visible: active || fade.opacity > 0

    // canvas (Y up, camera in the middle of the screen) to screen pixels
    function sx(x) { return width / 2 + (x - Spots.camX) * Spots.zoom }
    function sy(y) { return height / 2 - (y - Spots.camY) * Spots.zoom }

    Item {
        id: fade
        anchors.fill: parent
        opacity: zl.active ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.dur(450); easing.type: Easing.InOutQuad } }

        Repeater {
            model: zl.visible ? Spots._wins.filter(w => !w.is_widget) : []
            Rectangle {
                id: lab
                required property var modelData
                readonly property string n: Spots.numOf(modelData)
                readonly property bool here: modelData.id === Spots._focus
                readonly property real lx: zl.sx(modelData.position[0] - modelData.size[0] / 2)
                readonly property real ty: zl.sy(modelData.position[1] + modelData.size[1] / 2)
                x: Math.max(8, Math.min(zl.width - width - 8, lx))
                y: Math.max(48, ty - height - 8)
                width: row.implicitWidth + 16
                height: 28
                radius: 14
                color: Theme.glass
                border.width: 1
                border.color: here ? Theme.c(0.35) : Theme.edge
                Row {
                    id: row
                    anchors.verticalCenter: parent.verticalCenter
                    x: lab.n ? 4 : 8
                    spacing: 6
                    Rectangle {
                        visible: lab.n !== ""
                        width: 20; height: 20; radius: 10
                        anchors.verticalCenter: parent.verticalCenter
                        color: lab.here ? Theme.accent : Theme.c(0.14)
                        Text {
                            anchors.centerIn: parent
                            text: lab.n
                            color: lab.here ? Theme.accentText : Theme.cream
                            font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Bold
                            renderType: Text.QtRendering
                        }
                    }
                    IconImage {
                        implicitSize: 16
                        anchors.verticalCenter: parent.verticalCenter
                        source: Launcher.appIcon(lab.modelData.app_id)
                        asynchronous: true
                    }
                    T {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Spots.names[lab.modelData.app_id] || Launcher.appName(lab.modelData.app_id)
                        bold: lab.here
                    }
                    T {
                        visible: lab.modelData.suspended
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Asleep"
                        dim: true
                        small: true
                    }
                }
            }
        }
    }
}
