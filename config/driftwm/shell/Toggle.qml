import QtQuick

// A labelled on/off switch.
Item {
    id: t
    property string text
    property bool on: false
    signal toggled(bool v)
    width: parent ? parent.width : 200
    height: 28
    T { x: 2; text: t.text; anchors.verticalCenter: parent.verticalCenter }
    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: 2
        anchors.verticalCenter: parent.verticalCenter
        width: 32; height: 18; radius: 9
        color: t.on ? Theme.accent : Theme.c(0.14)
        Behavior on color { ColorAnimation { duration: Theme.dur(260); easing.type: Easing.OutCubic } }
        Rectangle {
            width: 12; height: 12; radius: 6
            y: 3; x: t.on ? 17 : 3
            color: t.on ? Theme.accentText : Theme.cream
            Behavior on x { NumberAnimation { duration: Theme.dur(280); easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: Theme.dur(260) } }
        }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: t.toggled(!t.on) }
}
