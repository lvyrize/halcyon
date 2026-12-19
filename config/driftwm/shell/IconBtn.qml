import QtQuick

// Compact rounded-square button (serpantinum style)
Rectangle {
    id: b
    property string icon
    property bool on: false
    property int size: 28
    property string tip: ""
    property bool tipUp: false
    readonly property alias hovered: ma.containsMouse
    signal clicked()
    width: size
    height: size
    radius: 9
    color: on ? Theme.accent : ma.containsMouse ? Theme.c(0.15) : Theme.c(0.07)
    scale: ma.pressed ? 0.96 : ma.containsMouse ? 1.04 : 1
    Behavior on color { ColorAnimation { duration: Theme.dur(220); easing.type: Easing.OutCubic } }
    Behavior on scale { NumberAnimation { duration: Theme.dur(250); easing.type: Easing.OutCubic } }
    Icon { anchors.centerIn: parent; name: b.icon; dark: b.on; size: 14; visible: b.icon !== "" }
    // tooltip
    Rectangle {
        visible: b.tip !== "" && opacity > 0
        opacity: ma.containsMouse ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.dur(200); easing.type: Easing.OutCubic } }
        anchors.horizontalCenter: parent.horizontalCenter
        y: b.tipUp ? -height - 8 : b.height + 8
        width: tipText.implicitWidth + 16
        height: 20
        radius: 8
        color: Theme.ink
        border.width: 1
        border.color: Theme.c(0.2)
        scale: 1 / b.scale
        T { id: tipText; anchors.centerIn: parent; text: b.tip; small: true }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: b.clicked()
    }
}
