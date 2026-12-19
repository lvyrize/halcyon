import QtQuick

// One line in the sidebar: icon, name, maybe a chevron. The chosen one sits in a soft pill.
Rectangle {
    id: r
    property string icon
    property string text
    property bool on: false
    property int chevron: -1          // -1 none, 0 closed, 1 open
    // where the row sits in the sidebar list, for the sliding highlight
    property real gx: 0
    property real gy: 0
    signal clicked()
    onOnChanged: if (on) SetUi.navSel = r
    Component.onCompleted: if (on) SetUi.navSel = r
    height: 40
    radius: 20
    color: !on && ma.containsMouse ? Theme.c(0.05) : Theme.c(0)
    Behavior on color { ColorAnimation { duration: Theme.dur(220); easing.type: Easing.OutCubic } }
    Icon { x: 16; anchors.verticalCenter: parent.verticalCenter; name: r.icon; size: 16; opacity: r.on ? 1 : 0.8 }
    T { x: 46; anchors.verticalCenter: parent.verticalCenter; text: r.text; width: parent.width - 80; opacity: r.on ? 1 : 0.85 }
    Icon {
        visible: r.chevron >= 0
        anchors.right: parent.right; anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        name: "chevron-right"; size: 13; opacity: 0.7
        rotation: r.chevron === 1 ? -90 : 90
        Behavior on rotation { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutCubic } }
    }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: r.clicked() }
}
