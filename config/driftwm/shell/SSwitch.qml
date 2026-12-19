import QtQuick

// on/off pill
Item {
    id: s
    property var spec: ({})
    readonly property bool on: !!(spec.get ? spec.get() : Ui.cfg[spec.k])
    function set(v) { if (spec.set) spec.set(v); else Ui.cfg[spec.k] = v }
    width: 42; height: 24
    Rectangle {
        anchors.fill: parent
        radius: 12
        color: s.on ? Theme.accent : Theme.c(0.10)
        border.width: 1
        border.color: s.on ? Theme.accent : Theme.c(0.12)
        Behavior on color { ColorAnimation { duration: Theme.dur(260); easing.type: Easing.OutCubic } }
        Rectangle {
            width: sm.pressed ? 21 : 16; height: 16; radius: 8
            y: 4; x: s.on ? parent.width - width - 4 : 4
            Behavior on width { NumberAnimation { duration: Theme.dur(200); easing.type: Easing.OutCubic } }
            color: s.on ? Theme.accentText : Theme.c(0.6)
            Behavior on x { NumberAnimation { duration: Theme.dur(300); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
            Behavior on color { ColorAnimation { duration: Theme.dur(260) } }
        }
    }
    MouseArea { id: sm; anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: s.set(!s.on) }
}
