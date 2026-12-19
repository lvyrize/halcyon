import QtQuick
import Quickshell
import Quickshell.Io

// profile picture: Select (a file chooser), Default, and the picture itself
Row {
    id: a
    property var spec: ({})
    spacing: 10
    Column {
        spacing: 6
        anchors.verticalCenter: parent.verticalCenter
        SPill { icon: "folder-open"; text: "Select"; onClicked: pick.running = true }
        SPill { text: "Default"; anchors.right: parent.right; onClicked: Ui.cfg.avatar = "" }
    }
    Rectangle {
        width: 64; height: 64; radius: 18
        color: Theme.c(0.08)
        border.width: 1; border.color: Theme.c(0.10)
        RoundImage { anchors.fill: parent; radius: 18; source: Ui.cfg.avatar ? "file://" + Ui.cfg.avatar : ""; visible: Ui.cfg.avatar !== "" }
        Icon { anchors.centerIn: parent; name: "user"; size: 24; visible: Ui.cfg.avatar === ""; opacity: 0.4 }
    }
    Process {
        id: pick
        command: ["zenity", "--file-selection", "--title=Profile picture", "--file-filter=Pictures | *.png *.jpg *.jpeg *.webp *.gif"]
        stdout: StdioCollector { onStreamFinished: { const p = text.trim(); if (p) Ui.cfg.avatar = p } }
    }
}
