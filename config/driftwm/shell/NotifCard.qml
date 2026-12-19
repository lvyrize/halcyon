import QtQuick

Rectangle {
    id: nc
    required property var modelData
    readonly property var n: modelData
    width: ListView.view ? ListView.view.width : 0
    implicitHeight: col.implicitHeight + 18
    height: implicitHeight
    radius: 12
    color: ma.containsMouse ? Theme.c(0.09) : Theme.c(0.05)
    Behavior on color { ColorAnimation { duration: Theme.dur(200) } }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: e => {
            if (e.button === Qt.RightButton) { if (Ui.cfg.rightClickClose) nc.n.dismiss(); return }
            Notifs.open(nc.n); Ui.panel = ""
        }
    }
    Avatar { id: av; x: 10; y: 9; label: nc.n ? nc.n.appName : "" }
    Column {
        id: col
        x: 47
        y: 9
        width: nc.width - 47 - 30
        spacing: 2
        Row {
            spacing: 6
            width: parent.width
            T { text: nc.n ? nc.n.appName : ""; bold: true; width: Math.min(implicitWidth, parent.width - 70) }
            T { text: "· " + Notifs.ago(nc.n); dim: true; small: true; anchors.baseline: parent.children[0].baseline }
        }
        T { visible: text !== ""; width: parent.width; text: nc.n ? nc.n.summary : "" }
        T {
            visible: text !== ""
            width: parent.width
            text: nc.n ? nc.n.body.replace(/<[^>]*>/g, "") : ""
            dim: true
            wrapMode: Text.Wrap
            maximumLineCount: 2
        }
    }
    Icon {
        anchors.right: parent.right
        anchors.rightMargin: 10
        y: 11
        name: "x"
        size: 13
        opacity: xm.containsMouse ? 0.9 : 0.35
        Behavior on opacity { NumberAnimation { duration: Theme.dur(200) } }
        MouseArea {
            id: xm
            anchors.fill: parent
            anchors.margins: -6
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: nc.n.dismiss()
        }
    }
}
