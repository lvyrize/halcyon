import QtQuick
import Quickshell

// pick a sound and hear it
Row {
    id: s
    property var spec: ({})
    spacing: 8
    SPill { icon: "play"; anchors.verticalCenter: parent.verticalCenter; onClicked: Quickshell.execDetached(["pw-play", Ui.cfg.ntfSoundFile]) }
    SDrop {
        anchors.verticalCenter: parent.verticalCenter
        spec: ({ k: "ntfSoundFile", w: 230, opts: () => SetUi.sounds, set: v => { Ui.cfg.ntfSoundFile = v; Quickshell.execDetached(["pw-play", v]) } })
    }
}
