import QtQuick

// joined choices in one pill: | Light | Dark |
Rectangle {
    id: s
    property var spec: ({})
    readonly property var value: spec.get ? spec.get() : Ui.cfg[spec.k]
    width: row.implicitWidth + 6; height: 32; radius: 16
    color: Theme.c(0.055); border.width: 1; border.color: Theme.c(0.10)
    Row {
        id: row
        x: 3; y: 3
        Repeater {
            model: s.spec.opts || []
            Rectangle {
                id: o
                required property var modelData
                readonly property bool on: modelData[1] === s.value
                width: lb.implicitWidth + 26; height: 26; radius: 13
                color: on ? Theme.c(0.16) : om.containsMouse ? Theme.c(0.06) : "transparent"
                Behavior on color { ColorAnimation { duration: Theme.dur(200) } }
                T { id: lb; anchors.centerIn: parent; text: o.modelData[0]; opacity: o.on ? 1 : 0.6 }
                MouseArea {
                    id: om; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: { if (s.spec.set) s.spec.set(o.modelData[1]); else Ui.cfg[s.spec.k] = o.modelData[1] }
                }
            }
        }
    }
}
