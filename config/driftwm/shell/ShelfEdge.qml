import QtQuick
import Quickshell
import Quickshell.Wayland

// A thin window along one screen edge, for the shelf: says where along the edge the pointer
// rests. Its own little surface (like serpantinum's edge triggers), so nothing full-screen sits
// over the desktop while the shelf is away. The top edge leaves the island's stretch alone;
// the left one also carries the top-left hot corner.
PanelWindow {
    id: e
    property string s: "left"                // left, right, top or bottom
    property real skipFrom: -1               // along the edge: a stretch that isn't part of it
    property real skipTo: -1
    property bool edgeOn: true
    property bool cornerOn: false
    signal moved(string side, real pos)
    signal cornerHit()
    readonly property bool vert: s === "left" || s === "right"
    readonly property real len: vert ? height : width
    readonly property bool hovered: a.containsMouse || b.containsMouse
    property real pos: -1                    // where the pointer is along it, while hovered

    anchors { top: s !== "bottom"; bottom: s !== "top"; left: s !== "right"; right: s !== "left" }
    implicitWidth: vert ? 2 : 0
    implicitHeight: vert ? 0 : 2
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "drift-shelf-edge"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {
        Region { item: e.edgeOn ? a : null }
        Region { item: e.edgeOn ? b : null }
        Region { item: e.cornerOn ? corner : null }
    }

    readonly property real endA: skipFrom >= 0 ? skipFrom : len - 6
    readonly property real startB: skipTo >= 0 ? skipTo : len - 6
    function put(m, from, to) {
        m.x = vert ? 0 : from; m.y = vert ? from : 0
        m.width = vert ? 2 : Math.max(0, to - from)
        m.height = vert ? Math.max(0, to - from) : 2
    }
    function report(m, mx, my) {
        pos = vert ? my + m.y : mx + m.x
        moved(s, pos)
    }
    MouseArea {
        id: a
        hoverEnabled: true
        onEntered: e.report(a, mouseX, mouseY)
        onPositionChanged: m => e.report(a, m.x, m.y)
        onExited: if (!e.hovered) e.pos = -1
        Component.onCompleted: e.put(a, 6, e.endA)
    }
    MouseArea {
        id: b
        hoverEnabled: true
        onEntered: e.report(b, mouseX, mouseY)
        onPositionChanged: m => e.report(b, m.x, m.y)
        onExited: if (!e.hovered) e.pos = -1
        Component.onCompleted: e.put(b, e.startB, e.len - 6)
    }
    onEndAChanged: put(a, 6, endA)
    onStartBChanged: put(b, startB, len - 6)
    onLenChanged: { put(a, 6, endA); put(b, startB, len - 6) }

    // the top-left corner: zoom out over everything (again: back)
    MouseArea {
        id: corner
        width: 2; height: 3
        hoverEnabled: true
        onContainsMouseChanged: if (containsMouse) cornerT.restart(); else cornerT.stop()
        Timer { id: cornerT; interval: 90; onTriggered: e.cornerHit() }
    }
}
