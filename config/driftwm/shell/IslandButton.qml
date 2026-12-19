import QtQuick

// One of the island's side buttons (Settings → Island → Buttons); IslandBtns says what it does.
Item {
    id: ib
    property string key
    property var bar          // the island window: volume, mute, scroll
    property bool playing
    readonly property var b: IslandBtns.all[key]
    width: sp.width; height: sp.height
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    SidePill {
        id: sp
        icon: ib.key === "vol" ? (ib.bar.muted ? "volume-x" : ib.bar.vol < 0.34 ? "volume-1" : "volume-2")
            : ib.key === "ntf" ? (Notifs.dnd ? "bell-off" : "bell")
            : ib.key === "dnd" ? (Notifs.dnd ? "bell-off" : "moon")
            : ib.key === "play" ? (ib.playing ? "pause" : "play")
            : ib.b.icon
        on: ib.b.panel ? (Ui.panel === ib.b.panel || (ib.key === "tray" && Ui.panel === "sys")) : ib.key === "dnd" && Notifs.dnd
        onClicked: IslandBtns.run(ib.key)
        onRightClicked: if (ib.key === "vol" && ib.bar.sink) ib.bar.sink.audio.muted = !ib.bar.muted
        onScrolled: dy => ib.bar.nudge(dy > 0 ? 0.05 : -0.05)
    }
    Rectangle {   // unread dot
        visible: ib.key === "ntf"
        width: 5; height: 5; radius: 2.5
        x: sp.width - 9; y: 4
        color: sp.on ? Theme.accentText : Theme.accent
        opacity: Notifs.count > 0 ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.dur(300) } }
    }
}
