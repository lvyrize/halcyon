import QtQuick
import Quickshell.Widgets

// One row in the launcher or the clipboard: an app's own icon, a Lucide icon or a picture,
// a title and a dim line under it. `current` is the row Enter will pick.
Rectangle {
    id: r
    property string icon: "circle"
    property string appIcon: ""
    property string image: ""
    property string title: ""
    property string sub: ""
    property string hint: ""
    property bool current: false
    signal picked()
    signal rightClicked()
    signal hovered()

    width: parent ? parent.width : 0
    height: image !== "" ? 56 : 44
    radius: 12
    color: current ? Theme.c(0.1) : Theme.c(0)
    Behavior on color { ColorAnimation { duration: Theme.dur(180); easing.type: Easing.OutCubic } }

    Item {
        id: lead
        x: 9
        width: r.image !== "" ? 64 : 28
        height: r.image !== "" ? 40 : 28
        anchors.verticalCenter: parent.verticalCenter
        IconImage {
            visible: r.appIcon !== "" && r.image === ""
            anchors.centerIn: parent
            implicitSize: 26
            source: r.appIcon
            asynchronous: true
        }
        Rectangle {
            visible: r.appIcon === "" && r.image === ""
            anchors.fill: parent
            radius: 9
            color: Theme.c(0.08)
            Icon { anchors.centerIn: parent; name: r.icon; size: 14 }
        }
        RoundImage {
            visible: r.image !== ""
            anchors.fill: parent
            radius: 8
            source: r.image
        }
    }
    Column {
        x: lead.x + lead.width + 11
        width: parent.width - x - (hintT.visible ? hintT.width + 22 : 12)
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1
        T { width: parent.width; text: r.title }
        T { visible: r.sub !== ""; width: parent.width; text: r.sub; small: true; dim: true }
    }
    T {
        id: hintT
        visible: r.current && r.hint !== ""
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: r.hint
        small: true
        dim: true
    }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onEntered: r.hovered()
        onClicked: m => m.button === Qt.RightButton ? r.rightClicked() : r.picked()
    }
}
