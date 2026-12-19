import QtQuick
import Quickshell
import Quickshell.Wayland

// Settings → Widgets: cards on the desktop, under every window, stacked in one corner.
PanelWindow {
    id: w
    readonly property string corner: Ui.cfg.widgetCorner
    readonly property var list: String(Ui.cfg.widgets || "").split(",").filter(k => k)
    anchors.top: corner.startsWith("top")
    anchors.bottom: corner.startsWith("bottom")
    anchors.left: corner.endsWith("left")
    anchors.right: corner.endsWith("right")
    margins.top: 70; margins.bottom: 28; margins.left: 28; margins.right: 28
    implicitWidth: 260
    implicitHeight: Math.max(1, col.implicitHeight)
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "drift-widgets"
    Column {
        id: col
        spacing: 12
        Repeater {
            model: w.list
            Loader {
                required property string modelData
                source: ({ clock: "WClock.qml", weather: "WWeather.qml", music: "WMusic.qml", calendar: "WCal.qml" })[modelData] || ""
            }
        }
    }
}
