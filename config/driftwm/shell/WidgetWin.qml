import QtQuick
import Quickshell
import Quickshell.Wayland

// One desktop widget in its own small window, so the compositor frosts exactly its card.
PanelWindow {
    id: w
    required property string kind
    required property real offset         // distance from the corner's edge, past the cards before it
    readonly property string corner: Ui.cfg.widgetCorner
    signal sized(real h)
    anchors.top: corner.startsWith("top")
    anchors.bottom: corner.startsWith("bottom")
    anchors.left: corner.endsWith("left")
    anchors.right: corner.endsWith("right")
    margins.top: 70 + offset; margins.bottom: 28 + offset; margins.left: 28; margins.right: 28
    implicitWidth: 260
    implicitHeight: Math.max(1, card.item ? card.item.implicitHeight : 1)
    onImplicitHeightChanged: sized(implicitHeight)
    visible: kind !== "music" || !!Ui.player       // the music card only while something plays
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "drift-widgets"
    Loader {
        id: card
        source: ({ clock: "WClock.qml", weather: "WWeather.qml", music: "WMusic.qml", calendar: "WCal.qml" })[w.kind] || ""
    }
}
