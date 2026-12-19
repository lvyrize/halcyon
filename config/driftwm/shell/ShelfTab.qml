import QtQuick

// One tab on the shelf's rail: an icon; the chosen one (and a running timer) grows to show
// its name, written along the rail.
Rectangle {
    id: t
    property string icon
    property string label
    property bool active: false
    property bool showLabel: active
    property string side: "left"
    signal clicked()
    readonly property bool vert: side === "left" || side === "right"
    readonly property alias hovered: ma.containsMouse

    property real lw: showLabel ? lab.implicitWidth + 7 : 0
    Behavior on lw { NumberAnimation { duration: Theme.dur(320); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
    width: vert ? 30 : 30 + lw
    height: vert ? 30 + lw : 30
    radius: 10
    color: active ? Theme.accent : ma.containsMouse ? Theme.c(0.13) : showLabel ? Theme.c(0.08) : "transparent"
    scale: ma.pressed ? 0.94 : 1
    Behavior on color { ColorAnimation { duration: Theme.dur(220); easing.type: Easing.OutCubic } }
    Behavior on scale { NumberAnimation { duration: Theme.dur(140) } }

    // laid out across, then turned to run along a side rail
    Item {
        anchors.centerIn: parent
        width: 30 + t.lw
        height: 30
        rotation: t.vert ? (t.side === "left" ? -90 : 90) : 0
        clip: true
        Row {
            anchors.centerIn: parent
            spacing: 6
            Icon { name: t.icon; size: 14; dark: t.active; anchors.verticalCenter: parent.verticalCenter }
            Text {
                id: lab
                visible: t.lw > 2
                opacity: t.showLabel ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.dur(200) } }
                text: t.label
                color: t.active ? Theme.accentText : Theme.cream
                font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Bold
                font.features: { "tnum": 1 }
                renderType: Text.QtRendering
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: t.clicked()
    }
}
