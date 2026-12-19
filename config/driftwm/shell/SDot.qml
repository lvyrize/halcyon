import QtQuick

// a round swatch or icon button, ringed when chosen
Item {
    id: d
    property color fill
    property bool on
    property string icon: ""
    signal hit()
    width: 30; height: 30
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    Rectangle { anchors.fill: parent; radius: 15; color: "transparent"; border.width: 2; border.color: d.on ? Theme.cream : "transparent" }
    Rectangle {
        anchors.centerIn: parent
        width: 22; height: 22; radius: 11
        color: d.icon ? Theme.c(0.08) : d.fill
        border.width: d.icon ? 1 : 0; border.color: Theme.c(0.15)
        scale: dm.containsMouse ? 1.15 : 1
        Behavior on scale { NumberAnimation { duration: Theme.dur(220); easing.type: Easing.OutCubic } }
        Icon { anchors.centerIn: parent; visible: d.icon !== ""; name: d.icon; size: 12 }
    }
    MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: d.hit() }
}
