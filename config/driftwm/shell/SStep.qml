import QtQuick

// < value > with a unit; min, max, step; 0 can read as a word (zero: "Never")
Rectangle {
    id: s
    property var spec: ({})
    readonly property real value: spec.get ? spec.get() : Ui.cfg[spec.k]
    function set(v) { v = Math.max(spec.min, Math.min(spec.max, v)); if (spec.set) spec.set(v); else Ui.cfg[spec.k] = v }
    width: 136; height: 32; radius: 16
    color: Theme.c(0.055); border.width: 1; border.color: Theme.c(0.10)
    SPill { x: 3; y: 3; height: 26; icon: "chevron-left"; color: Theme.c(0.08); onClicked: s.set(s.value - (s.spec.step || 1)) }
    T {
        anchors.centerIn: parent; bold: true; font.features: { "tnum": 1 }
        text: s.value === 0 && s.spec.zero ? s.spec.zero : s.value + (s.spec.unit || "")
    }
    SPill { anchors.right: parent.right; anchors.rightMargin: 3; y: 3; height: 26; icon: "chevron-right"; color: Theme.c(0.08); onClicked: s.set(s.value + (s.spec.step || 1)) }
    MouseArea {
        anchors.fill: parent; anchors.leftMargin: 32; anchors.rightMargin: 32
        onWheel: w => s.set(s.value + (w.angleDelta.y > 0 ? 1 : -1) * (s.spec.step || 1))
    }
}
