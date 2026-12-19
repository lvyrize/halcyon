import QtQuick

// Thin slider. Set `value` (0..1), listen to moved(v).
Item {
    id: s
    property real value: 0
    property bool interactive: true
    property bool wheel: true          // false inside lists that scroll, so scrolling past doesn't change it
    readonly property real v: Math.max(0, Math.min(1, value))
    signal moved(real v)
    implicitHeight: 16

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 6
        radius: 3
        color: Theme.c(0.15)
        Rectangle {
            height: parent.height
            radius: 3
            color: Theme.accent
            width: s.v * parent.width
            Behavior on width { enabled: !ma.pressed; NumberAnimation { duration: Theme.dur(220); easing.type: Easing.OutCubic } }
        }
    }
    Rectangle {
        visible: s.interactive
        width: 16; height: 16; radius: 8
        color: Theme.accent
        border.width: 3
        border.color: Theme.ink
        anchors.verticalCenter: parent.verticalCenter
        x: s.v * s.width - 8
        Behavior on x { enabled: !ma.pressed; NumberAnimation { duration: Theme.dur(220); easing.type: Easing.OutCubic } }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        anchors.topMargin: -4
        anchors.bottomMargin: -4
        enabled: s.interactive
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        function set(mx) { s.moved(Math.max(0, Math.min(1, mx / s.width))) }
        onPressed: m => set(m.x)
        onPositionChanged: m => { if (pressed) set(m.x) }
        onWheel: w => { if (!s.wheel) { w.accepted = false; return } s.moved(Math.max(0, Math.min(1, s.v + (w.angleDelta.y > 0 ? 0.05 : -0.05)))) }
    }
}
