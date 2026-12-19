import QtQuick

// A short list of audio devices to choose from, the one in use ticked.
// Opens and closes by sliding its height; set `open`.
Item {
    id: d
    property var nodes: []
    property var current: null
    property bool open: false
    signal picked(var node)

    function label(n) { return n ? (n.description || n.nickname || n.name) : "" }

    width: parent ? parent.width : 0
    height: open ? list.implicitHeight + 6 : 0
    clip: true
    visible: height > 0.5             // no gap in the column while closed
    opacity: open ? 1 : 0
    Behavior on height { NumberAnimation { duration: Theme.dur(320); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
    Behavior on opacity { NumberAnimation { duration: Theme.dur(220); easing.type: Easing.OutCubic } }

    Column {
        id: list
        y: 6
        width: parent.width
        spacing: 2
        Repeater {
            model: d.nodes
            Rectangle {
                id: row
                required property var modelData
                readonly property bool on: !!d.current && modelData.id === d.current.id
                width: list.width
                height: 30
                radius: 9
                color: on ? Theme.c(0.1) : ma.containsMouse ? Theme.c(0.06) : Theme.c(0)
                Behavior on color { ColorAnimation { duration: Theme.dur(200); easing.type: Easing.OutCubic } }
                Icon {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    name: "check"
                    size: 13
                    opacity: row.on ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.dur(200) } }
                }
                T {
                    x: 32
                    width: parent.width - 42
                    anchors.verticalCenter: parent.verticalCenter
                    text: d.label(row.modelData)
                    dim: !row.on
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: d.picked(row.modelData)
                }
            }
        }
    }
}
