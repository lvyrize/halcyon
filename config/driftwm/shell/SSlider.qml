import QtQuick

// a thin track with a knob; min, max, unit
Item {
    id: s
    property var spec: ({})
    readonly property real value: spec.get ? spec.get() : Ui.cfg[spec.k]
    readonly property real frac: (value - spec.min) / (spec.max - spec.min)
    function setAt(x) {
        const v = Math.round(spec.min + Math.max(0, Math.min(1, x / track.width)) * (spec.max - spec.min))
        if (spec.set) spec.set(v); else Ui.cfg[spec.k] = v
    }
    width: 230; height: 32
    T { id: lb; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 44; horizontalAlignment: Text.AlignRight; text: Math.round(s.value) + (s.spec.unit || ""); dim: true }
    Rectangle {
        id: track
        width: parent.width - 54; height: 8; radius: 4
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.c(0.10)
        Rectangle { width: Math.max(8, parent.width * s.frac); height: parent.height; radius: 4; color: Theme.accent }
        Rectangle {
            width: 18; height: 18; radius: 9
            x: parent.width * s.frac - 9; anchors.verticalCenter: parent.verticalCenter
            color: Theme.cream; border.width: 3; border.color: Theme.accent
        }
        MouseArea {
            anchors.fill: parent; anchors.margins: -10
            cursorShape: Qt.PointingHandCursor
            onPressed: m => s.setAt(m.x - 10)
            onPositionChanged: m => { if (pressed) s.setAt(m.x - 10) }
        }
    }
}
