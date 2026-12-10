import QtQuick

Item {
    id: h
    property string title
    property string sub: ""
    default property alias buttons: btns.data
    width: parent ? parent.width : 0
    height: 30
    T {
        anchors.verticalCenter: parent.verticalCenter
        text: h.title
        bold: true
        font.pixelSize: 15
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Ui.panel = "" }
    }
    T {
        visible: h.sub !== ""
        anchors.right: btns.left
        anchors.rightMargin: btns.children.length ? 8 : 0
        anchors.verticalCenter: parent.verticalCenter
        dim: true
        small: true
        text: h.sub
    }
    Row {
        id: btns
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4
    }
}
