import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import Quickshell.Services.SystemTray

// A dock-style island hanging from the top edge (like serpantinum's dock):
// apps | time or music | status, with panels and toasts dropping down under it.
PanelWindow {
    id: win
    required property var modelData
    screen: modelData

    anchors { top: true; left: true; right: true }
    implicitHeight: 640
    exclusiveZone: Theme.barHeight
    color: "transparent"
    WlrLayershell.namespace: "drift-shell"
    WlrLayershell.layer: WlrLayer.Top
    // the clipboard and Alt+Tab take the keyboard right away, so you can type straight in
    WlrLayershell.keyboardFocus: ["clip", "switch"].includes(Ui.panel) ? WlrKeyboardFocus.Exclusive
                               : Ui.panel !== "" ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    readonly property int gap: 6
    readonly property int barH: 32
    // ---------- data ----------
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    // apps playing (Quickshell calls a playback stream a sink: it takes the app's sound in)
    readonly property var streams: Pipewire.nodes.values.filter(n => n.isStream && n.isSink && n.audio)
    // apps recording: the screen recorder's replay buffer is always there and isn't one
    readonly property var recorders: Pipewire.nodes.values.filter(n => n.isStream && !n.isSink && n.audio && !/^gsr-/.test(n.name))
    readonly property var sinks: Pipewire.nodes.values.filter(n => !n.isStream && n.isSink && n.audio)
    readonly property var sources: Pipewire.nodes.values.filter(n => !n.isStream && !n.isSink && n.audio)
    readonly property var player: Ui.player   // music apps only, see Ui.musicApps
    readonly property real vol: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false
    readonly property bool sidesShown: Ui.sides || dockHover.hovered || Ui.panel !== ""
    property bool armed: false

    function setVol(v) { if (sink && sink.audio) { sink.audio.muted = false; sink.audio.volume = Math.max(0, Math.min(1, v)) } }
    function nudge(d) { if (Ui.scrollVolume) setVol(vol + d) }
    function fmt(s) { s = Math.max(0, Math.floor(s)); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0") }
    function appName(n) { const p = n.properties || {}; return p["application.name"] || p["application.process.binary"] || n.description || n.nickname || n.name || "App" }
    // open something through driftwm, so it gets the session's environment rather than the shell's
    function launch(args) { Ui.exec(args.map(Launcher.quote).join(" ")) }
    function osd() {
        if (!armed || Ui.panel === "vol" || island.flash === "toast" || island.flash === "shot") return
        island.flash = "osd"; tt.interval = 1600; tt.restart()
    }
    // Super+number messages: pinned, nothing on that number, opening…
    function spotFlash() {
        if (!armed || Ui.panel !== "" || island.flash === "shot" || !Spots.note) return
        island.flash = "spot"; tt.interval = 2200; tt.restart()
    }
    Connections { target: Spots; function onSaid() { win.spotFlash() } }

    // mic: virtual sources (Easy Effects) have no native controls, use wpctl for those
    readonly property bool micNative: !!(source && source.audio)
    property real micPolled: 0
    property bool micPolledMuted: false
    readonly property real micVol: micNative ? source.audio.volume : micPolled
    readonly property bool micMuted: micNative ? source.audio.muted : micPolledMuted
    function setMic(v) {
        if (micNative) { source.audio.muted = false; source.audio.volume = v }
        else { micPolled = v; Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SOURCE@", v.toFixed(2)]) }
    }
    Process {
        id: micGet
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SOURCE@"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.match(/([0-9.]+)/)
                if (m) win.micPolled = +m[1]
                win.micPolledMuted = text.includes("MUTED")
            }
        }
    }
    Timer { running: Ui.panel === "vol" && !win.micNative; interval: 2000; repeat: true; triggeredOnStart: true; onTriggered: micGet.running = true }

    PwObjectTracker { objects: [win.sink, win.source].concat(win.streams, win.recorders).filter(o => o) }
    SystemClock { id: clock; precision: SystemClock.Seconds }
    Timer { interval: 2500; running: true; onTriggered: win.armed = true }
    Timer { id: tt; onTriggered: island.flash = "" }
    Timer {
        running: island.mode === "player" && win.player && win.player.isPlaying
        interval: 1000; repeat: true
        onTriggered: win.player.positionChanged()
    }
    Connections {
        target: win.sink ? win.sink.audio : null
        function onVolumeChanged() { win.osd() }
        function onMutedChanged() { win.osd() }
    }
    Connections {
        target: Spots
        function onCurrentChanged() {}
    }
    Connections {
        target: Notifs
        function onArrived(n) {
            if (Ui.panel === "ntf") return
            island.toast = n; island.flash = "toast"; tt.interval = 5000; tt.restart()
        }
    }
    Connections {
        target: Ui
        function onShotTaken(p) {
            island.shot = p
            island.shotThumb = "file://" + Quickshell.env("HOME") + "/.cache/driftwm-shell/shot.png?" + Date.now()
            if (Ui.panel !== "") Ui.panel = ""
            island.flash = "shot"; tt.interval = 6000; tt.restart()
        }
    }


    readonly property int dockH: Theme.barHeight   // the dock strip, flush with the top edge
    readonly property int fr: 16               // concave corner where the dock meets the edge

    mask: Region { item: Ui.panel !== "" ? catcher : island }
    MouseArea {
        id: catcher
        anchors.fill: parent
        enabled: Ui.panel !== ""
        onClicked: Ui.panel = ""
    }

    // ================= the dock =================
    // concave corners flaring into the screen edge, like serpantinum's dock
    Fillet { width: win.fr; height: win.fr; x: island.x - win.fr; y: 0 }
    Fillet { flip: true; width: win.fr; height: win.fr; x: island.x + island.width; y: 0 }

    Rectangle {
        id: island
        property string flash: ""      // toast | osd | spot | shot
        property var toast: null
        property string shot: ""       // the last screenshot, and its small preview
        property string shotThumb: ""
        property bool expanded: false  // music: strip only, or the full player below
        readonly property bool playing: !!(win.player && win.player.isPlaying)
        readonly property string mode: Ui.panel ? Ui.panel
                                     : flash !== "" ? flash
                                     : Snap.recording ? "rec"
                                     : playing ? (expanded ? "player" : "media") : "idle"
        // what drops down under the strip (nothing for idle / media)
        readonly property var page: ({ player: pPlayer, osd: pOsd, toast: pToast, spot: pSpot, shot: pShot, rec: pRec,
                                       vol: pVol, sys: pSys, tray: pTray, settings: pSet, cal: pCal, ntf: pNtf,
                                       clip: pClip, switch: pSwitch })[mode] || null
        readonly property real want: ({ player: 440, osd: 300, toast: 420, spot: Math.min(520, spotRow.implicitWidth + 30), shot: 420, rec: 300,
                                        vol: 360, sys: 360, tray: 360, settings: 380, cal: 360, ntf: 380,
                                        clip: 460,
                                        switch: Math.max(320, Switcher.list.length * 62 + 40) })[mode] || 0
        readonly property bool big: page !== null
        onPlayingChanged: if (!playing) expanded = false

        width: Math.max(strip.implicitWidth, want)
        height: win.dockH + (page ? page.height + 2 : 0)
        x: Math.round((win.width - width) / 2)
        y: 0
        color: Theme.ink
        clip: true
        bottomLeftRadius: big ? 24 : 16
        bottomRightRadius: big ? 24 : 16
        focus: Ui.panel !== ""
        Keys.onEscapePressed: Ui.panel = ""
        HoverHandler { id: dockHover }

        Behavior on width { NumberAnimation { duration: 620; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
        Behavior on height { NumberAnimation { duration: 620; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
        Behavior on bottomLeftRadius { NumberAnimation { duration: 620; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
        Behavior on bottomRightRadius { NumberAnimation { duration: 620; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }

        Connections {
            target: Ui
            function onPanelChanged() {
                if (Ui.panel === "music") { Ui.panel = ""; island.expanded = true; return }
                if (Ui.panel !== "") { island.flash = ""; island.forceActiveFocus() }
            }
        }

        // a faint edge, so it reads on dark windows too (starts where the flared corners end)
        Item {
            y: win.fr; width: parent.width; height: parent.height - win.fr
            clip: true
            z: 5
            Rectangle {
                y: -win.fr - 2
                width: parent.width; height: parent.height + win.fr + 2
                color: "transparent"
                bottomLeftRadius: island.bottomLeftRadius
                bottomRightRadius: island.bottomRightRadius
                border.width: 1
                border.color: Theme.c(0.09)
            }
        }

        // clicks on the dropped-down part
        MouseArea {
            anchors.fill: parent
            cursorShape: island.mode === "toast" || island.mode === "osd" || island.mode === "spot" ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: {
                const m = island.mode
                if (m === "toast") { island.flash = ""; Notifs.open(island.toast) }
                else if (m === "osd") Ui.toggle("vol")
                else if (m === "spot") island.flash = ""
            }
            // scroll = volume only on the bare dock and the OSD; inside a panel a scroll is a scroll
            onWheel: w => { if (Ui.panel === "") win.nudge(w.angleDelta.y > 0 ? 0.05 : -0.05) }
        }

        // ---------- the strip: apps | the clock (dead centre) | bell ----------
        Item {
            id: strip
            width: parent.width
            height: win.dockH
            implicitWidth: Math.max(270, mid.width + 2 * 54 + 2 * 8 + 16)

            Row {
                x: 8
                spacing: 2
                anchors.verticalCenter: parent.verticalCenter
                SidePill {
                    icon: "layout-grid"
                    on: Ui.panel === "tray" || Ui.panel === "sys"
                    onClicked: Ui.toggle("tray")
                    onScrolled: dy => win.nudge(dy > 0 ? 0.05 : -0.05)
                }
                SidePill {
                    icon: win.muted ? "volume-x" : win.vol < 0.34 ? "volume-1" : "volume-2"
                    on: Ui.panel === "vol"
                    onClicked: Ui.toggle("vol")
                    onRightClicked: if (win.sink) win.sink.audio.muted = !win.muted
                    onScrolled: dy => win.nudge(dy > 0 ? 0.05 : -0.05)
                }
            }

            // middle: date · time; while music plays: cover, time, wave;
            // on a new track the title shows for a few seconds
            Item {
                id: mid
                z: 1
                readonly property bool media: island.playing && Ui.dockMusic
                property bool titleShown: false
                readonly property string track: win.player ? win.player.trackTitle || "" : ""
                onTrackChanged: if (media && Ui.trackTitle && track !== "") { titleShown = true; titleTimer.restart() }
                onMediaChanged: if (!media) titleShown = false
                Timer { id: titleTimer; interval: 4000; onTriggered: mid.titleShown = false }

                readonly property Item cur: !media ? restRow : titleShown ? titleRow : playRow
                width: cur.implicitWidth + 20
                height: 28
                clip: true
                anchors.centerIn: parent
                Behavior on width { NumberAnimation { duration: 620; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }

                Rectangle {
                    anchors.fill: parent
                    radius: 14
                    color: (Ui.panel === "cal" && !mid.media) || island.mode === "player" ? Theme.c(0.1) : mma.containsMouse ? Theme.c(0.07) : Theme.c(0)
                    Behavior on color { ColorAnimation { duration: 260; easing.type: Easing.OutCubic } }
                }
                MouseArea {
                    id: mma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (!mid.media) Ui.toggle("cal")
                        else if (Ui.panel !== "") { Ui.panel = ""; island.expanded = true }
                        else island.expanded = !island.expanded
                    }
                    onWheel: w => win.nudge(w.angleDelta.y > 0 ? 0.05 : -0.05)
                }

                // at rest: the time; hovering swaps it for the date
                Item {
                    id: restRow
                    readonly property real wsW: wsDots.visible ? wsDots.width + 12 : 0
                    implicitWidth: wsW + clockFace.width + (Shelf.running ? focusChip.width + 10 : 0)
                    implicitHeight: 20
                    anchors.centerIn: parent
                    opacity: mid.cur === restRow ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 380; easing.type: Easing.InOutQuad } }
                    // Hyprland: a dot for each workspace with windows, a short bar for yours
                    Row {
                        id: wsDots
                        visible: Ui.hypr && Spots.workspaces.length > 0
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4
                        Repeater {
                            model: Spots.workspaces
                            Item {
                                id: wd
                                required property int modelData
                                readonly property bool here: modelData === Spots.activeWs
                                width: here ? 16 : 6; height: 14
                                Behavior on width { NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width; height: 6; radius: 3
                                    color: wd.here ? Theme.cream : wdMa.containsMouse ? Theme.c(0.6) : Theme.c(0.3)
                                    Behavior on color { ColorAnimation { duration: 200 } }
                                }
                                MouseArea { id: wdMa; anchors.fill: parent; anchors.margins: -2; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Spots.workspace(wd.modelData) }
                            }
                        }
                    }
                    TimeDate { id: clockFace; x: restRow.wsW; anchors.verticalCenter: parent.verticalCenter; hover: mma.containsMouse; now: clock.date }
                    // the shelf's focus timer, while it runs
                    Rectangle {
                        id: focusChip
                        x: restRow.wsW + clockFace.width + 10
                        anchors.verticalCenter: parent.verticalCenter
                        visible: Shelf.running
                        width: chipRow.implicitWidth + 16; height: 20; radius: 10
                        color: chipMa.containsMouse ? Theme.c(0.16) : Theme.c(0.09)
                        Row {
                            id: chipRow
                            anchors.centerIn: parent
                            spacing: 5
                            Icon { name: "timer"; size: 11; anchors.verticalCenter: parent.verticalCenter }
                            Text {
                                text: Shelf.clock
                                color: Theme.cream
                                font.family: Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold
                                font.features: { "tnum": 1 }
                                renderType: Text.QtRendering
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                        MouseArea { id: chipMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Shelf.tab = 2; Shelf.open = true } }
                    }
                }

                // playing: cover · 15:55 · wave (time stays centred)
                Row {
                    id: playRow
                    anchors.centerIn: parent
                    spacing: 9
                    opacity: mid.cur === playRow ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 380; easing.type: Easing.InOutQuad } }
                    Item {
                        width: wave.implicitWidth; height: 20
                        anchors.verticalCenter: parent.verticalCenter
                        RoundImage {
                            id: miniArt
                            anchors.right: parent.right
                            width: 20; height: 20; radius: 6
                            source: win.player ? win.player.trackArtUrl || "" : ""
                        }
                        Rectangle {
                            visible: !miniArt.ready
                            anchors.right: parent.right
                            width: 20; height: 20; radius: 6; color: Theme.c(0.1)
                            Icon { anchors.centerIn: parent; name: "music"; size: 11 }
                        }
                    }
                    TimeDate { hover: mma.containsMouse; now: clock.date; anchors.verticalCenter: parent.verticalCenter }
                    Wave { id: wave; barHeight: 14; playing: island.playing; anchors.verticalCenter: parent.verticalCenter }
                }

                // new track: its title, briefly
                Row {
                    id: titleRow
                    anchors.centerIn: parent
                    spacing: 7
                    opacity: mid.cur === titleRow ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 380; easing.type: Easing.InOutQuad } }
                    T { bold: true; text: mid.track; width: Math.min(implicitWidth, 190); anchors.verticalCenter: parent.verticalCenter }
                }
            }

            Row {
                x: parent.width - 8 - width
                spacing: 2
                anchors.verticalCenter: parent.verticalCenter
                SidePill {
                    icon: "settings"
                    on: Ui.panel === "settings"
                    onClicked: Ui.toggle("settings")
                    onScrolled: dy => win.nudge(dy > 0 ? 0.05 : -0.05)
                }
                Item {
                    width: bell.width; height: bell.height
                    anchors.verticalCenter: parent.verticalCenter
                    SidePill {
                        id: bell
                        icon: Notifs.dnd ? "bell-off" : "bell"
                        on: Ui.panel === "ntf"
                        onClicked: Ui.toggle("ntf")
                        onScrolled: dy => win.nudge(dy > 0 ? 0.05 : -0.05)
                    }
                    Rectangle {   // unread dot
                        width: 5; height: 5; radius: 2.5
                        x: bell.width - 9; y: 4
                        color: bell.on ? Theme.accentText : Theme.accent
                        opacity: Notifs.count > 0 ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 300 } }
                    }
                }
            }
        }

        // --- music, expanded player ---
        Page {
            id: pPlayer
            readonly property var pl: win.player
            shown: island.mode === "player"
            width: island.width; pad: 0
            y: win.dockH
            Item {
                width: parent.width
                height: 182
                // soft glow from the cover (a tiny image scaled up = free blur)
                Image {
                    anchors.fill: parent
                    anchors.margins: -20
                    anchors.topMargin: 0
                    source: pPlayer.pl ? pPlayer.pl.trackArtUrl || "" : ""
                    sourceSize: Qt.size(10, 10)
                    fillMode: Image.PreserveAspectCrop
                    smooth: true
                    opacity: 0.34
                }
                Rectangle {
                    anchors.fill: parent
                    // solid black at the top so the island melts into the bar, glow lower down
                    gradient: Gradient {
                        GradientStop { position: 0; color: Theme.k(1) }
                        GradientStop { position: 0.2; color: Theme.k(0.6) }
                        GradientStop { position: 0.55; color: Theme.k(0.25) }
                        GradientStop { position: 1; color: Theme.k(0.7) }
                    }
                }
                RoundImage {
                    id: bigArt
                    x: 20; y: 16; width: 68; height: 68; radius: 14
                    source: pPlayer.pl ? pPlayer.pl.trackArtUrl || "" : ""
                }
                Rectangle {
                    visible: !bigArt.ready
                    x: 20; y: 16; width: 68; height: 68; radius: 14; color: Theme.c(0.08)
                    Icon { anchors.centerIn: parent; name: "disc-3"; size: 26; opacity: 0.5 }
                }
                Column {
                    x: 102; y: 26
                    width: parent.width - 102 - 60
                    spacing: 4
                    T { width: parent.width; bold: true; font.pixelSize: 15; text: pPlayer.pl ? pPlayer.pl.trackTitle || "Unknown" : "" }
                    T { width: parent.width; dim: true; text: pPlayer.pl ? [pPlayer.pl.trackArtist, pPlayer.pl.trackAlbum].filter(s => s).join(" · ") : "" }
                }
                Wave { x: parent.width - 44; y: 42; barHeight: 20; playing: island.playing && island.mode === "player" }
                Item {
                    x: 20; y: 100
                    width: parent.width - 40; height: 14
                    T { id: tPos; small: true; dim: true; anchors.verticalCenter: parent.verticalCenter; text: pPlayer.pl ? win.fmt(pPlayer.pl.position) : "" }
                    T { id: tLen; small: true; dim: true; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        text: pPlayer.pl ? "-" + win.fmt(pPlayer.pl.length - pPlayer.pl.position) : "" }
                    Slide {
                        x: tPos.width + 10
                        width: parent.width - tPos.width - tLen.width - 20
                        anchors.verticalCenter: parent.verticalCenter
                        interactive: pPlayer.pl ? pPlayer.pl.canSeek : false
                        value: pPlayer.pl && pPlayer.pl.length > 0 ? pPlayer.pl.position / pPlayer.pl.length : 0
                        onMoved: v => { if (pPlayer.pl) pPlayer.pl.position = v * pPlayer.pl.length }
                    }
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 126
                    spacing: 18
                    RoundBtn { icon: "skip-back"; anchors.verticalCenter: parent.verticalCenter; onClicked: if (pPlayer.pl) pPlayer.pl.previous() }
                    RoundBtn { icon: island.playing ? "pause" : "play"; main: true; anchors.verticalCenter: parent.verticalCenter; onClicked: if (pPlayer.pl) pPlayer.pl.togglePlaying() }
                    RoundBtn { icon: "skip-forward"; anchors.verticalCenter: parent.verticalCenter; onClicked: if (pPlayer.pl) pPlayer.pl.next() }
                }
            }
        }

        // --- volume ---
        Page {
            id: pOsd
            shown: island.mode === "osd"
            width: island.width; pad: 0
            y: win.dockH
            Item {
                width: parent.width; height: 40
                Icon { x: 16; name: win.muted ? "volume-x" : win.vol < 0.34 ? "volume-1" : "volume-2"; size: 15; anchors.verticalCenter: parent.verticalCenter }
                Slide { x: 44; width: parent.width - 44 - 58; interactive: false; value: win.muted ? 0 : win.vol; anchors.verticalCenter: parent.verticalCenter }
                T { anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter; bold: true
                    text: win.muted ? "Muted" : Math.round(win.vol * 100) + "%"; font.features: { "tnum": 1 } }
            }
        }

        // --- Super+number messages ---
        Page {
            id: pSpot
            readonly property var n: Spots.note || ({ n: "", app: "", text: "" })
            shown: island.mode === "spot"
            width: island.width; pad: 0
            y: win.dockH
            Item {
                width: parent.width; height: 40
                Row {
                    id: spotRow
                    x: 5
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10
                    Rectangle {
                        width: 22; height: 22; radius: 11; color: Theme.cream
                        anchors.verticalCenter: parent.verticalCenter
                        Text { anchors.centerIn: parent; text: pSpot.n.n; color: Theme.ink; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Bold; renderType: Text.QtRendering }
                    }
                    T { bold: true; visible: pSpot.n.app !== ""; text: pSpot.n.app; anchors.verticalCenter: parent.verticalCenter }
                    T { dim: pSpot.n.app !== ""; text: pSpot.n.text; width: Math.min(implicitWidth, 380); anchors.verticalCenter: parent.verticalCenter }
                }
            }
        }

        // --- new notification ---
        Page {
            id: pToast
            readonly property var n: island.toast
            shown: island.mode === "toast"
            width: island.width; pad: 0
            y: win.dockH
            Item {
                width: parent.width; height: 70
                RoundImage {
                    id: tImg
                    x: 16; width: 40; height: 40; radius: 20
                    anchors.verticalCenter: parent.verticalCenter
                    source: pToast.n && pToast.n.image ? pToast.n.image : ""
                }
                Avatar { visible: !tImg.ready; x: 16; size: 40; label: pToast.n ? pToast.n.appName : ""; anchors.verticalCenter: parent.verticalCenter }
                Rectangle {
                    visible: tImg.ready
                    x: 16 + 40 - 14; y: parent.height / 2 + 20 - 14
                    width: 17; height: 17; radius: 8.5; color: Theme.cream
                    border.width: 2; border.color: Theme.ink
                    Text { anchors.centerIn: parent; text: pToast.n ? (pToast.n.appName || "?").charAt(0).toUpperCase() : ""; color: Theme.ink; font.family: Theme.font; font.pixelSize: 9; font.weight: Font.Bold; renderType: Text.QtRendering }
                }
                Column {
                    x: 70; width: parent.width - 70 - 18
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3
                    Item {
                        width: parent.width; height: 16
                        T { bold: true; width: parent.width - when.width - 10; text: pToast.n ? pToast.n.summary || pToast.n.appName : "" }
                        T { id: when; anchors.right: parent.right; small: true; dim: true; text: pToast.n ? pToast.n.appName + " · now" : "" }
                    }
                    T { width: parent.width; dim: true; text: pToast.n ? pToast.n.body.replace(/<[^>]*>/g, "") : "" }
                }
            }
        }

        // --- panel: sound ---
        Page {
            id: pVol
            shown: island.mode === "vol"
            width: island.width
            y: win.dockH
            body: Component {
                Column {
                    spacing: 6
                    Header {
                        title: "Sound"
                        sub: win.streams.length ? win.streams.length + (win.streams.length === 1 ? " app" : " apps") : ""
                        IconBtn { icon: "volume-x"; on: win.muted; onClicked: if (win.sink) win.sink.audio.muted = !win.muted }
                    }
                    Item { width: 1; height: 4 }
                    SoundDev {
                        kind: "Output"
                        node: win.sink
                        nodes: win.sinks
                        value: win.vol
                        muted: win.muted
                        icon: win.vol < 0.34 ? "volume-1" : "volume-2"
                        onMoved: v => win.setVol(v)
                        onMuteToggled: if (win.sink) win.sink.audio.muted = !win.muted
                        onPicked: n => Pipewire.preferredDefaultAudioSink = n
                    }
                    SoundDev {
                        kind: "Input"
                        node: win.source
                        nodes: win.sources
                        value: win.micVol
                        muted: win.micMuted
                        icon: "mic"
                        mutedIcon: "mic-off"
                        onMoved: v => win.setMic(v)
                        onMuteToggled: {
                            if (win.micNative) win.source.audio.muted = !win.micMuted
                            else { win.micPolledMuted = !win.micPolledMuted; Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"]) }
                        }
                        onPicked: n => Pipewire.preferredDefaultAudioSource = n
                    }
                    Card {
                        T { dim: true; small: true; text: "Apps" }
                        T { visible: win.streams.length === 0; dim: true; text: "Nothing is playing" }
                        Repeater {
                            model: win.streams
                            SoundApp { devices: win.sinks }
                        }
                    }
                    Card {
                        visible: win.recorders.length > 0
                        T { dim: true; small: true; text: "Using the mic" }
                        Repeater {
                            model: win.recorders
                            SoundApp { }
                        }
                    }
                }
            }
        }

        // --- panel: system ---
        Page {
            id: pSys
            shown: island.mode === "sys"
            width: island.width
            y: win.dockH
            body: Component {
                Column {
                    spacing: 6
                    Header { title: "System"; sub: Sys.uptime() }
                    Item { width: 1; height: 4 }
                    Grid {
                        columns: 2
                        spacing: 6
                        width: parent.width
                        StatCard { width: (parent.width - 6) / 2; icon: "cpu"; label: "CPU · " + Sys.cpuTemp + "°"; value: Sys.cpu + "%"; hist: Sys.cpuHist }
                        StatCard { width: (parent.width - 6) / 2; icon: "microchip"; label: "GPU · " + Sys.gpuTemp + "°"; value: Sys.gpu + "%"; hist: Sys.gpuHist }
                        StatCard { width: (parent.width - 6) / 2; icon: "memory-stick"; label: "RAM"; value: Sys.gib(Sys.memUsed); unit: "/ " + Sys.gib(Sys.memTotal) + " G"; frac: Sys.memUsed / Sys.memTotal }
                        StatCard { width: (parent.width - 6) / 2; icon: "hard-drive"; label: "Disk"; value: Math.round(Sys.diskUsed / 1048576); unit: "/ " + Math.round(Sys.diskTotal / 1048576) + " G"; frac: Sys.diskUsed / Sys.diskTotal }
                    }
                    BtCard {}
                }
            }
        }


        // --- Alt+Tab ---
        Page {
            id: pSwitch
            shown: island.mode === "switch"
            width: island.width
            y: win.dockH
            body: Component { SwitchPage {} }
        }

        // --- clipboard history (Super+V) ---
        Page {
            id: pClip
            shown: island.mode === "clip"
            width: island.width
            y: win.dockH
            body: Component { ClipPage {} }
        }

        // --- recording the screen: time, and Stop ---
        Page {
            id: pRec
            shown: island.mode === "rec"
            width: island.width; pad: 0
            y: win.dockH
            Item {
                width: parent.width; height: 44
                property real secs: 0
                Timer { running: Snap.recording; interval: 250; repeat: true; triggeredOnStart: true
                        onTriggered: parent.secs = (Date.now() - Snap.recStart) / 1000 }
                Rectangle {
                    id: recDot
                    x: 16; width: 10; height: 10; radius: 5
                    anchors.verticalCenter: parent.verticalCenter
                    color: "#e5484d"
                    SequentialAnimation on opacity {
                        running: Snap.recording; loops: Animation.Infinite
                        NumberAnimation { to: 0.35; duration: 900; easing.type: Easing.InOutQuad }
                        NumberAnimation { to: 1; duration: 900; easing.type: Easing.InOutQuad }
                    }
                }
                T { x: 36; anchors.verticalCenter: parent.verticalCenter; bold: true; text: "Recording" }
                T { x: 120; anchors.verticalCenter: parent.verticalCenter; dim: true; font.features: { "tnum": 1 }; text: win.fmt(parent.secs) }
                SidePill {
                    anchors.right: parent.right; anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "square"; text: "Stop"
                    onClicked: Snap.stop()
                }
            }
        }

        // --- a screenshot or recording was taken ---
        Page {
            id: pShot
            shown: island.mode === "shot"
            width: island.width; pad: 0
            y: win.dockH
            Item {
                width: parent.width; height: 90
                // keep it up while the mouse is on it
                HoverHandler { onHoveredChanged: hovered ? tt.stop() : tt.restart() }
                RoundImage {
                    x: 14; width: 112; height: 63; radius: 10
                    anchors.verticalCenter: parent.verticalCenter
                    source: island.shotThumb
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { island.flash = ""; win.launch(["xdg-open", island.shot]) }
                    }
                }
                Column {
                    x: 140; width: parent.width - 140 - 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    Column {
                        width: parent.width
                        spacing: 2
                        T { bold: true; text: island.shot.endsWith(".mp4") ? "Recording saved" : "Screenshot copied" }
                        T { small: true; dim: true; width: parent.width; text: "Saved in " + island.shot.split("/").slice(-3, -1).join("/") }
                    }
                    Row {
                        spacing: 2
                        x: -6
                        SidePill {
                            visible: island.shot.endsWith(".mp4")
                            icon: "play"; text: "Play"
                            onClicked: { island.flash = ""; win.launch(["xdg-open", island.shot]) }
                        }
                        SidePill {
                            visible: !island.shot.endsWith(".mp4")
                            icon: "pencil"; text: "Edit"
                            onClicked: { island.flash = ""; win.launch(["satty", "-f", island.shot, "-o", island.shot, "--copy-command", "wl-copy", "--early-exit"]) }
                        }
                        SidePill {
                            icon: "folder-open"; text: "Folder"
                            onClicked: { island.flash = ""; win.launch(["xdg-open", island.shot.split("/").slice(0, -1).join("/")]) }
                        }
                        SidePill {
                            icon: "trash-2"; text: "Delete"
                            onClicked: { island.flash = ""; Quickshell.execDetached(["rm", "-f", "--", island.shot]) }
                        }
                    }
                }
            }
        }

        // --- panel: calendar + weather ---
        Page {
            id: pCal
            shown: island.mode === "cal"
            width: island.width
            y: win.dockH
            readonly property date month: { const d = clock.date; return new Date(d.getFullYear(), d.getMonth() + Ui.calOffset, 1) }
            readonly property var cells: {
                const y = month.getFullYear(), m = month.getMonth()
                const off = (new Date(y, m, 1).getDay() + 6) % 7
                const n = new Date(y, m + 1, 0).getDate()
                const total = Math.ceil((off + n) / 7) * 7
                const now = clock.date, out = []
                for (let i = 0; i < total; i++) {
                    const d = new Date(y, m, i - off + 1)
                    out.push({ d: d.getDate(), other: d.getMonth() !== m,
                               today: d.toDateString() === now.toDateString() })
                }
                return out
            }
            body: Component {
                Column {
                    spacing: 6
                    Header {
                        title: Qt.formatDate(pCal.month, "MMMM yyyy")
                        IconBtn { icon: "chevron-left"; onClicked: Ui.calOffset-- }
                        IconBtn { icon: "chevron-right"; onClicked: Ui.calOffset++ }
                    }
                    Grid {
                        columns: 7
                        width: parent.width
                        rowSpacing: 2
                        Repeater {
                            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                            Item {
                                required property string modelData
                                width: parent.width / 7; height: 20
                                T { anchors.centerIn: parent; text: parent.modelData; small: true; opacity: 0.4 }
                            }
                        }
                        Repeater {
                            model: pCal.cells
                            Rectangle {
                                required property var modelData
                                width: parent.width / 7; height: 24
                                radius: 8
                                color: modelData.today ? Theme.accent : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: parent.modelData.d
                                    color: parent.modelData.today ? Theme.accentText : Theme.cream
                                    opacity: parent.modelData.other ? 0.25 : 1
                                    font.family: Theme.font
                                    renderType: Text.QtRendering
                                    font.pixelSize: 11
                                    font.weight: parent.modelData.today ? Font.Bold : Font.Normal
                                }
                            }
                        }
                    }
                    Item { width: 1; height: 2 }
                    Card {
                        Item {
                            width: parent.width
                            height: 30
                            Icon { name: Weather.icon; size: 22; anchors.verticalCenter: parent.verticalCenter }
                            Column {
                                x: 34
                                anchors.verticalCenter: parent.verticalCenter
                                T { text: Weather.temp + "° " + Weather.desc }
                                T { dim: true; small: true; text: "Feels " + Weather.feels + "° · Low " + Weather.low + "° · High " + Weather.high + "°" }
                            }
                            T { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; dim: true; small: true; text: Weather.next }
                        }
                    }
                }
            }
        }

        // --- panel: running apps (the tray), and their menus drawn in our style ---
        Page {
            id: pTray
            shown: island.mode === "tray"
            width: island.width
            y: win.dockH
            property var menuItem: null      // tray item whose menu is open
            property var stack: []           // menu, then any submenus entered
            onShownChanged: { menuItem = null; stack = [] }

            // clean names for apps whose tray title is missing or odd
            readonly property var known: [
                ["easyeffects", "audio-lines", "Easy Effects"],
                ["sonora", "music", "Sonora"],
                ["vesktop", "message-circle", "Discord"],
                ["discord", "message-circle", "Discord"],
                ["steam", "gamepad-2", "Steam"],
                ["vex", "circle-dot", "Vex"]
            ]
            function info(m) {
                const id = ((m.id || "") + " " + (m.title || "")).toLowerCase()
                const k = known.find(k => id.includes(k[0]))
                const n = k ? k[2] : (m.title || m.tooltipTitle || m.id || "App")
                return { icon: k ? k[1] : "", name: n.charAt(0).toUpperCase() + n.slice(1) }
            }
            function label(t) { return (t || "").replace(/__/g, "\u0001").replace(/[_&]/g, "").replace(/\u0001/g, "_") }
            function openMenu(m) { if (m.hasMenu) { menuItem = m; stack = [m.menu] } else m.activate() }
            function back() { if (stack.length > 1) stack = stack.slice(0, -1); else { menuItem = null; stack = [] } }

            QsMenuOpener { id: opener; menu: pTray.stack.length ? pTray.stack[pTray.stack.length - 1] : null }

            body: Component {
                Column {
                    spacing: 6
                    Header {
                        title: pTray.menuItem ? pTray.info(pTray.menuItem).name : "Apps"
                        IconBtn { visible: pTray.menuItem !== null; icon: "chevron-left"; onClicked: pTray.back() }
                        IconBtn { visible: pTray.menuItem === null; icon: "activity"; tip: "System"; onClicked: Ui.panel = "sys" }
                    }
                    Item { width: 1; height: 2 }
                    T { visible: pTray.menuItem === null && SystemTray.items.values.length === 0; dim: true; text: "Nothing in the tray" }

                    // the apps
                    Grid {
                        id: trayGrid
                        visible: pTray.menuItem === null
                        columns: 4
                        width: parent.width
                        Repeater {
                            model: SystemTray.items
                            Rectangle {
                                id: tt2
                                required property var modelData
                                readonly property var inf: pTray.info(modelData)
                                width: trayGrid.width / 4
                                height: 64
                                radius: 12
                                color: tma.containsMouse ? Theme.c(0.08) : Theme.c(0)
                                Behavior on color { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }
                                // the app's own icon, rendered at its real size so it stays crisp
                                IconImage {
                                    source: tt2.modelData.icon
                                    implicitSize: 24
                                    asynchronous: true
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 11
                                }
                                T {
                                    small: true
                                    dim: !tma.containsMouse
                                    width: parent.width - 10
                                    horizontalAlignment: Text.AlignHCenter
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 42
                                    text: tt2.inf.name
                                }
                                MouseArea {
                                    id: tma
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: m => {
                                        if (m.button === Qt.RightButton || tt2.modelData.onlyMenu) pTray.openMenu(tt2.modelData)
                                        else { tt2.modelData.activate(); Ui.panel = "" }
                                    }
                                }
                            }
                        }
                    }

                    // an app's menu
                    Column {
                        visible: pTray.menuItem !== null
                        width: parent.width
                        spacing: 1
                        Repeater {
                            model: opener.children
                            Item {
                                id: me
                                required property var modelData
                                readonly property bool sep: modelData.isSeparator
                                readonly property bool checkable: modelData.buttonType !== QsMenuButtonType.None
                                width: parent.width
                                height: sep ? 9 : 30
                                Rectangle {
                                    visible: me.sep
                                    anchors.centerIn: parent
                                    width: parent.width - 20; height: 1
                                    color: Theme.c(0.1)
                                }
                                Rectangle {
                                    visible: !me.sep
                                    anchors.fill: parent
                                    radius: 9
                                    color: mea.containsMouse && me.modelData.enabled ? Theme.c(0.08) : Theme.c(0)
                                    Behavior on color { ColorAnimation { duration: 200; easing.type: Easing.OutCubic } }
                                    Icon {
                                        visible: me.checkable && me.modelData.checkState === Qt.Checked
                                        name: "check"; size: 13
                                        x: 10; anchors.verticalCenter: parent.verticalCenter
                                    }
                                    T {
                                        x: me.checkable ? 30 : 12
                                        width: parent.width - x - 30
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: pTray.label(me.modelData.text)
                                        opacity: me.modelData.enabled ? 1 : 0.35
                                    }
                                    Icon {
                                        visible: me.modelData.hasChildren
                                        name: "chevron-right"; size: 13
                                        anchors.right: parent.right; anchors.rightMargin: 10
                                        anchors.verticalCenter: parent.verticalCenter
                                        opacity: 0.6
                                    }
                                    MouseArea {
                                        id: mea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: me.modelData.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: {
                                            if (!me.modelData.enabled) return
                                            if (me.modelData.hasChildren) pTray.stack = pTray.stack.concat([me.modelData])
                                            else { me.modelData.triggered(); Ui.panel = "" }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // --- panel: settings ---
        Page {
            id: pSet
            shown: island.mode === "settings"
            width: island.width
            y: win.dockH
            property string wall: ""
            property string thumb: ""
            onShownChanged: if (shown) wallGet.running = true
            Process {
                id: wallGet
                // prints the wallpaper path, then a small 128x72 thumbnail of it (made once per
                // picture version): loading the full 1920x1080 picture for a 64x36 thumbnail cost ~8 MB
                command: ["sh", "-c", 'p=$({ head -1 "$HOME/.cache/driftwm-walls/current" 2>/dev/null || sed -n "s/^path = \\"\\(.*\\)\\".*# wallpaper$/\\1/p" "$HOME/.config/driftwm/config.toml"; } | head -1); echo "$p"; [ -f "$p" ] || exit 0; d=$HOME/.cache/driftwm-walls/thumbs; mkdir -p "$d"; t="$d/$(basename "${p%.*}").png"; [ "$t" -nt "$p" ] || magick "${p}[0]" -thumbnail 128x72^ -gravity center -extent 128x72 "$t"; echo "file://$t?$(stat -c %Y "$t")"']
                stdout: StdioCollector {
                    onStreamFinished: { const l = text.trim().split("\n"); pSet.wall = l[0] || ""; pSet.thumb = l[1] || "" }
                }
            }
            Process {
                id: asciiRun
                property string size: "fine"
                command: ["sh", "-c", 'ASCII_SIZE="$1" "$2/bin/walls-apply.sh" "$(cat "$HOME/.cache/driftwm-walls/source")" ascii', "sh", size, Quickshell.shellDir]
                onExited: wallGet.running = true   // new thumbnail
            }
            // [key, label, foreground, background]
            readonly property var presets: [
                ["cream", "Cream", "#fdf5c9", "#0c0c0a"], ["paper", "Paper", "#16150f", "#fdf5c9"],
                ["mono", "Mono", "#f0f0f0", "#0a0a0a"], ["sage", "Sage", "#d9e6c6", "#0e120c"],
                ["gruvbox", "Gruvbox", "#ebdbb2", "#1d2021"], ["nord", "Nord", "#e5e9f0", "#2b303b"],
                ["rose", "Rosé", "#e0def4", "#191724"]
            ]

            body: Component {
                Column {
                    spacing: 6
                    Header {
                        id: setHead
                        title: "Settings"
                        property bool power: false
                        IconBtn {
                            icon: "keyboard"; tip: "Welcome guide"
                            onClicked: { Ui.panel = ""; Quickshell.execDetached([Quickshell.shellDir + "/bin/welcome.sh"]) }
                        }
                        IconBtn {
                            icon: "power"; tip: setHead.power ? "Hide" : "Lock, restart, shut down"
                            on: setHead.power
                            onClicked: setHead.power = !setHead.power
                        }
                    }
                    // lock, suspend, log out, restart, shut down (the last three ask twice)
                    Item {
                        width: parent.width
                        height: setHead.power ? powerCard.implicitHeight : 0
                        clip: height < powerCard.implicitHeight   // not once open, so the tooltips show
                        z: 2
                        opacity: setHead.power ? 1 : 0
                        Behavior on height { NumberAnimation { duration: 380; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
                        Behavior on opacity { NumberAnimation { duration: 260 } }
                        Card {
                            id: powerCard
                            PowerRow {}
                        }
                    }

                    // ---- theme ----
                    T { small: true; dim: true; text: "Theme · " + (Ui.cfg.theme === "wallpaper" ? "From wallpaper" : (pSet.presets.find(p => p[0] === Ui.cfg.theme) || [0, "Cream"])[1]) }
                    Row {
                        spacing: 8
                        // follow the wallpaper (matugen)
                        Item {
                            width: 30; height: 30
                            Rectangle {
                                anchors.fill: parent; radius: 15
                                color: Theme.c(0.08)
                                border.width: Ui.cfg.theme === "wallpaper" ? 2 : 0
                                border.color: Theme.accent
                                Icon { anchors.centerIn: parent; name: "sparkles"; size: 14 }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Ui.setTheme("wallpaper") }
                        }
                        Rectangle { width: 1; height: 18; color: Theme.c(0.14); anchors.verticalCenter: parent.verticalCenter }
                        Repeater {
                            model: pSet.presets
                            Item {
                                id: sw
                                required property var modelData
                                width: 30; height: 30
                                Rectangle {   // ring when selected
                                    anchors.fill: parent; radius: 15
                                    color: "transparent"
                                    border.width: 2
                                    border.color: Theme.accent
                                    opacity: Ui.cfg.theme === sw.modelData[0] ? 1 : swm.containsMouse ? 0.3 : 0
                                    Behavior on opacity { NumberAnimation { duration: 250 } }
                                }
                                // half text colour, half background (a dot in a ring read as "selected")
                                Item {
                                    anchors.centerIn: parent
                                    width: 22; height: 22
                                    Rectangle { width: 11; height: 22; color: sw.modelData[2]; topLeftRadius: 11; bottomLeftRadius: 11 }
                                    Rectangle { x: 11; width: 11; height: 22; color: sw.modelData[3]; topRightRadius: 11; bottomRightRadius: 11 }
                                    Rectangle { anchors.fill: parent; radius: 11; color: "transparent"; border.width: 1; border.color: Theme.c(0.18) }
                                }
                                MouseArea { id: swm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Ui.setTheme(sw.modelData[0]) }
                            }
                        }
                    }
                    Column {
                        visible: Ui.cfg.theme === "wallpaper"
                        width: parent.width
                        spacing: 4
                        Seg {
                            options: [["Dark", "dark"], ["Light", "light"]]
                            value: Ui.cfg.themeMode
                            onPicked: v => Ui.setTheme("wallpaper", v)
                        }
                        Seg {
                            options: [["Tonal", "scheme-tonal-spot"], ["Vibrant", "scheme-vibrant"], ["Expressive", "scheme-expressive"], ["Neutral", "scheme-neutral"], ["Mono", "scheme-monochrome"]]
                            value: Ui.cfg.themeScheme
                            onPicked: v => Ui.setTheme("wallpaper", "", v)
                        }
                    }

                    // ---- wallpaper ----
                    Item { width: 1; height: 2 }
                    T { small: true; dim: true; text: "Wallpaper" }
                    Item {
                        width: parent.width; height: 40
                        RoundImage {
                            id: wallThumb
                            width: 64; height: 36; radius: 8
                            anchors.verticalCenter: parent.verticalCenter
                            source: pSet.thumb
                        }
                        T {
                            x: 76; width: parent.width - 76 - chg.width - 8
                            anchors.verticalCenter: parent.verticalCenter
                            dim: true
                            text: pSet.wall.split("/").pop()
                        }
                        SidePill {
                            id: chg
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            icon: "image"; text: "Change"
                            onClicked: { Ui.panel = ""; Quickshell.execDetached([Quickshell.shellDir + "/bin/walls-toggle.sh"]) }
                        }
                    }
                    // letter size, only while the wallpaper is an ASCII one
                    Item {
                        visible: /-ascii\.png$/.test(pSet.wall)
                        width: parent.width; height: 30
                        T {
                            anchors.verticalCenter: parent.verticalCenter
                            dim: true
                            text: asciiRun.running ? "Converting…" : "Letter size"
                        }
                        Seg {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            options: [["Fine", "fine"], ["Small", "small"], ["Medium", "medium"], ["Large", "large"]]
                            value: Ui.cfg.asciiSize
                            onPicked: v => {
                                if (v === Ui.cfg.asciiSize || asciiRun.running) return
                                Ui.set("asciiSize", v)
                                asciiRun.size = v
                                asciiRun.running = true
                            }
                        }
                    }

                    // ---- windows: driftwm's canvas, or Hyprland (switching restarts your apps) ----
                    Item { width: 1; height: 2 }
                    Item {
                        id: wmRow
                        readonly property string now: Ui.hypr ? "hypr" : "drift"
                        property string asked: ""          // picked, waiting for Switch
                        width: parent.width; height: 30
                        T { x: 2; anchors.verticalCenter: parent.verticalCenter; text: "Windows" }
                        Seg {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            options: [["Drift", "drift"], ["Hyprland", "hypr"]]
                            value: wmRow.asked || wmRow.now
                            onPicked: v => wmRow.asked = v === wmRow.now ? "" : v
                        }
                    }
                    Item {
                        visible: wmRow.asked !== ""
                        width: parent.width; height: 30
                        T {
                            x: 2; dim: true; anchors.verticalCenter: parent.verticalCenter
                            text: Ui.canSwitch ? "Your apps close and reopen" : "Log in with driftwm-dotfiles to switch"
                        }
                        Row {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2
                            SidePill { text: "Cancel"; onClicked: wmRow.asked = "" }
                            SidePill {
                                visible: Ui.canSwitch
                                text: "Switch"; on: true
                                onClicked: { Ui.setWm(wmRow.asked); wmRow.asked = "" }
                            }
                        }
                    }
                    T {
                        visible: wmRow.asked === ""
                        x: 2; small: true; dim: true
                        text: Ui.hypr ? "Workspaces on Super+1–9, windows tile" : "One endless canvas, Super+1–9 apps"
                    }

                    // ---- dock ----
                    Item { width: 1; height: 2 }
                    T { small: true; dim: true; text: "Dock" }
                    Toggle { text: "24-hour clock"; on: Ui.clock24; onToggled: v => Ui.set("clock24", v) }
                    Toggle { text: "Music in the dock"; on: Ui.dockMusic; onToggled: v => Ui.set("dockMusic", v) }
                    Toggle { text: "Song title on track change"; on: Ui.trackTitle; onToggled: v => Ui.set("trackTitle", v) }
                    Toggle { text: "Scroll to change volume"; on: Ui.scrollVolume; onToggled: v => Ui.set("scrollVolume", v) }

                    // ---- notifications ----
                    Item { width: 1; height: 2 }
                    T { small: true; dim: true; text: "Notifications" }
                    Toggle { text: "Do not disturb"; on: Notifs.dnd; onToggled: v => Notifs.dnd = v }

                    // ---- lock ----
                    Item { width: 1; height: 2 }
                    Item {
                        width: parent.width; height: 30
                        T { x: 2; anchors.verticalCenter: parent.verticalCenter; text: "Lock after" }
                        Seg {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            options: [["5 min", "5"], ["10 min", "10"], ["30 min", "30"], ["Never", "0"]]
                            value: String(Ui.cfg.lockAfter)
                            onPicked: v => Ui.set("lockAfter", Number(v))
                        }
                    }
                    Item {
                        visible: !Ui.hypr                  // no zooming out on Hyprland
                        width: parent.width; height: 30
                        T { x: 2; anchors.verticalCenter: parent.verticalCenter; text: "Zoom-out labels" }
                        Seg {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            options: [["Always", "always"], ["Super+Tab", "tab"], ["Never", "never"]]
                            value: Ui.cfg.spotLabels
                            onPicked: v => Ui.set("spotLabels", v)
                        }
                    }
                    Toggle { text: "Shelf on the screen edges (Super+D)"; on: Ui.cfg.shelf; onToggled: v => Ui.set("shelf", v) }
                    Toggle { visible: !Ui.hypr; text: "Top-left corner zooms out"; on: Ui.cfg.hotCorner; onToggled: v => Ui.set("hotCorner", v) }
                }
            }
        }

        // --- panel: notifications ---
        Page {
            id: pNtf
            shown: island.mode === "ntf"
            width: island.width
            y: win.dockH
            body: Component {
                Column {
                    spacing: 6
                    Header {
                        title: "Notifications"
                        IconBtn { icon: "moon"; on: Notifs.dnd; onClicked: Notifs.dnd = !Notifs.dnd }
                        IconBtn { icon: "trash-2"; onClicked: Notifs.clear() }
                    }
                    Item { width: 1; height: 4 }
                    Item {
                        visible: Notifs.count === 0
                        width: parent.width
                        height: 64
                        Column {
                            anchors.centerIn: parent
                            spacing: 6
                            Icon { name: "bell-off"; size: 18; opacity: 0.4; anchors.horizontalCenter: parent.horizontalCenter }
                            T { dim: true; text: Notifs.dnd ? "Do not disturb is on" : "No notifications" }
                        }
                    }
                    ListView {
                        id: nl
                        visible: Notifs.count > 0
                        width: parent.width
                        height: Math.min(contentHeight, 330)
                        spacing: 6
                        clip: true
                        interactive: contentHeight > height
                        verticalLayoutDirection: ListView.BottomToTop   // newest on top
                        model: Notifs.model
                        delegate: NotifCard {}
                        remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: 250; easing.type: Easing.OutCubic } }
                        displaced: Transition { NumberAnimation { property: "y"; duration: 350; easing.type: Easing.OutCubic } }
                        add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 300 } }
                        Behavior on height { NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }
                    }
                }
            }
        }

    }
}
