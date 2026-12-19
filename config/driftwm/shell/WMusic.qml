import QtQuick

WCard {
    id: c
    readonly property var p: Ui.player
    visible: !!p
    Row {
        spacing: 14
        RoundImage { width: 64; height: 64; radius: 14; source: c.p ? c.p.trackArtUrl : "" }
        Column {
            width: 260 - 36 - 64 - 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            T { width: parent.width; text: c.p ? c.p.trackTitle : ""; bold: true; elide: Text.ElideRight }
            T { width: parent.width; text: c.p ? c.p.trackArtist : ""; dim: true; small: true; elide: Text.ElideRight }
            Row {
                topPadding: 4
                spacing: 4
                IconBtn { icon: "skip-back"; onClicked: c.p.previous() }
                IconBtn { icon: c.p && c.p.isPlaying ? "pause" : "play"; onClicked: c.p.togglePlaying() }
                IconBtn { icon: "skip-forward"; onClicked: c.p.next() }
            }
        }
    }
}
