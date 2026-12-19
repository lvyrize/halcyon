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
    // Alt+Tab rises above a fullscreen game or video, so you can see where you're going
    WlrLayershell.layer: Ui.panel === "switch" ? WlrLayer.Overlay : WlrLayer.Top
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

    // Settings → Island → Buttons: the buttons either side of the clock, by name
    function btns(list) { return String(list || "").split(",").map(k => k.trim()).filter(k => IslandBtns.all[k]) }
    function setVol(v) { if (sink && sink.audio) { sink.audio.muted = false; sink.audio.volume = Math.max(0, Math.min(1, v)) } }
    function nudge(d) { if (Ui.scrollVolume) setVol(vol + d) }
    function fmt(s) { s = Math.max(0, Math.floor(s)); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0") }
    function appName(n) { const p = n.properties || {}; return p["application.name"] || p["application.process.binary"] || n.description || n.nickname || n.name || "App" }
    // open something through driftwm, so it gets the session's environment rather than the shell's
    function launch(args) { Ui.exec(args.map(Launcher.quote).join(" ")) }
    function osd() {
        if (!armed || !Ui.cfg.osdVolume || Ui.panel === "vol" || island.flash === "toast" || island.flash === "shot") return
        island.flash = "osd"; tt.interval = Ui.cfg.osdTime; tt.restart()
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
    // Settings → Idle → Stay awake: also holds off any other idle daemon (hypridle)
    IdleInhibitor { window: win; enabled: Ui.cfg.caffeine }

    // Caps Lock and Num Lock, shown for a moment when they change (Settings → On-screen display).
    // Read from the keyboard's LEDs, a few times a second, only while asked for.
    property string ledCaps: ""
    property string ledNum: ""
    property var lockKey: ["", false]           // which one changed, and to what
    Process {
        running: Ui.cfg.osdCaps || Ui.cfg.osdNum
        command: ["sh", "-c", "for k in capslock numlock; do set -- /sys/class/leds/*::$k; [ -e \"$1\" ] && echo \"$1/brightness\" || echo; done"]
        stdout: StdioCollector { onStreamFinished: { const l = text.split("\n"); win.ledCaps = l[0] || ""; win.ledNum = l[1] || "" } }
    }
    Led { id: capsLed; want: Ui.cfg.osdCaps; path: win.ledCaps; onFlipped: on => win.lockFlash("Caps Lock", on) }
    Led { id: numLed; want: Ui.cfg.osdNum; path: win.ledNum; onFlipped: on => win.lockFlash("Num Lock", on) }
    Timer {
        running: (Ui.cfg.osdCaps && win.ledCaps !== "") || (Ui.cfg.osdNum && win.ledNum !== "")
        interval: 250; repeat: true
        onTriggered: { capsLed.poll(); numLed.poll() }
    }
    function lockFlash(name, on) {
        if (!armed || Ui.panel !== "" || island.flash === "toast" || island.flash === "shot") return
        lockKey = [name, on]
        island.flash = "keys"; tt.interval = Ui.cfg.osdTime; tt.restart()
    }
    Timer { interval: 2500; running: true; onTriggered: win.armed = true }
    Timer { id: tt; onTriggered: island.flash = "" }
    Timer {
        running: island.mode === "player" && win.player && win.player.isPlaying
        interval: 1000; repeat: true
        onTriggered: win.player.positionChanged()
    }
    Connections {
        target: win.sink ? win.sink.audio : null
        function onVolumeChanged() { win.osd(); if (win.armed) Sfx.play("volume") }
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
            island.toast = n; island.flash = "toast"
            const ms = Notifs.timeout(n)
            if (ms > 0) { tt.interval = ms; tt.restart() } else tt.stop()
        }
    }
    Connections {
        target: Ui
        function onShotTaken(p) {
            Sfx.play("shot")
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
    Fillet { fill: Theme.island; width: win.fr; height: win.fr; x: island.x - win.fr; y: 0 }
    Fillet { fill: Theme.island; flip: true; width: win.fr; height: win.fr; x: island.x + island.width; y: 0 }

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
        readonly property var page: ({ player: pPlayer, osd: pOsd, keys: pKeys, toast: pToast, spot: pSpot, shot: pShot, rec: pRec,
                                       vol: pVol, sys: pSys, tray: pTray, cal: pCal, ntf: pNtf,
                                       clip: pClip, switch: pSwitch })[mode] || null
        readonly property real want: ({ player: 440, osd: 300, keys: 260, toast: 420, spot: Math.min(520, spotRow.implicitWidth + 30), shot: 420, rec: 300,
                                        vol: 360, sys: 360, tray: 360, cal: 360, ntf: 380,
                                        clip: 460,
                                        switch: Math.max(320, Switcher.list.length * 62 + 40) })[mode] || 0
        readonly property bool big: page !== null
        onPlayingChanged: if (!playing) expanded = false

        width: Math.max(strip.implicitWidth, want)
        height: win.dockH + (page ? page.height + 2 : 0)
        x: Math.round((win.width - width) / 2)
        y: 0
        color: Theme.island
        clip: true
        bottomLeftRadius: big ? Theme.radius + 8 : Theme.radius
        bottomRightRadius: big ? Theme.radius + 8 : Theme.radius
        focus: Ui.panel !== ""
        Keys.onEscapePressed: Ui.panel = ""
        HoverHandler { id: dockHover }

        Behavior on width { NumberAnimation { duration: Theme.dur(620); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
        Behavior on height { NumberAnimation { duration: Theme.dur(620); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
        Behavior on bottomLeftRadius { NumberAnimation { duration: Theme.dur(620); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
        Behavior on bottomRightRadius { NumberAnimation { duration: Theme.dur(620); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }

        Connections {
            target: Ui
            function onPanelChanged() {
                if (Ui.panel === "music") { Ui.panel = ""; island.expanded = true; return }
                if (Ui.panel !== "") { island.flash = ""; island.forceActiveFocus() }
            }
        }

        // frosted sheen: a little light caught in the glass, brightest at the bottom edge
        Rectangle {
            anchors.fill: parent
            z: -1
            bottomLeftRadius: island.bottomLeftRadius
            bottomRightRadius: island.bottomRightRadius
            gradient: Gradient {
                GradientStop { position: 0; color: Theme.c(0.015) }
                GradientStop { position: 0.7; color: Theme.c(0.035) }
                GradientStop { position: 1; color: Theme.c(0.07) }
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
                border.color: Theme.edge
            }
        }

        // clicks on the dropped-down part
        MouseArea {
            anchors.fill: parent
            cursorShape: island.mode === "toast" || island.mode === "osd" || island.mode === "spot" ? Qt.PointingHandCursor : Qt.ArrowCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: e => {
                const m = island.mode
                if (e.button === Qt.RightButton) {
                    if (m === "toast") { island.flash = ""; if (Ui.cfg.rightClickClose && island.toast) island.toast.dismiss() }
                    return
                }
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
            implicitWidth: Math.max(Ui.cfg.islandWidth, mid.width + 2 * Math.max(leftBtns.width, rightBtns.width) + 2 * 8 + 16)

            Row {
                id: leftBtns
                x: 8
                spacing: 2
                anchors.verticalCenter: parent.verticalCenter
                Repeater {
                    model: win.btns(Ui.cfg.leftButtons)
                    IslandButton { required property string modelData; key: modelData; bar: win; playing: island.playing }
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
                Timer { id: titleTimer; interval: Ui.cfg.titleSeconds * 1000; onTriggered: mid.titleShown = false }

                // Hyprland: switching workspace swaps the clock for a row of dots for a moment
                property bool wsShown: false
                Timer { id: wsTimer; interval: Ui.cfg.wsTime; onTriggered: if (wsHover.hovered) restart(); else mid.wsShown = false }
                Connections {
                    target: Spots
                    function onActiveWsChanged() {
                        if (!Ui.hypr || Spots.activeWs <= 0) return
                        if (wsRow.at <= 0 || !Ui.cfg.wsPill) { wsRow.at = Spots.activeWs; return }   // the first read: nothing moved
                        mid.wsShown = true; wsTimer.restart(); wsMove.restart()
                    }
                }

                readonly property Item base: !media ? restRow : titleShown ? titleRow : playRow
                readonly property Item cur: wsShown ? wsRow : base
                // the dots never make the dock narrower for their moment, only wider if they must
                width: (wsShown ? Math.max(wsRow.implicitWidth, base.implicitWidth) : cur.implicitWidth) + 20
                height: 28
                clip: true
                anchors.centerIn: parent
                Behavior on width { NumberAnimation { duration: Theme.dur(620); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }

                Rectangle {
                    anchors.fill: parent
                    radius: 14
                    color: (Ui.panel === "cal" && !mid.media) || island.mode === "player" ? Theme.c(0.1) : mma.containsMouse ? Theme.c(0.07) : Theme.c(0)
                    Behavior on color { ColorAnimation { duration: Theme.dur(260); easing.type: Easing.OutCubic } }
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
                    readonly property real wsW: 0
                    implicitWidth: wsW + clockFace.width + (Shelf.running ? focusChip.width + 10 : 0) + (chipsRow.width > 0 ? chipsRow.width + 10 : 0)
                    implicitHeight: 20
                    anchors.centerIn: parent
                    opacity: mid.cur === restRow ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.dur(380); easing.type: Easing.InOutQuad } }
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
                    // Settings → Island → Beside the clock
                    Row {
                        id: chipsRow
                        x: restRow.wsW + clockFace.width + 10 + (Shelf.running ? focusChip.width + 6 : 0)
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        Repeater {
                            model: String(Ui.cfg.chips || "").split(",").filter(k => k)
                            IslandChip { required property string modelData; key: modelData }
                        }
                    }
                }

                // workspaces: a dot each (filled faintly if it has windows, a ring if empty) and a
                // pill on yours. On a switch the pill's front edge runs ahead and the back one
                // catches up, so it stretches across like a drop and snaps into the new dot.
                Item {
                    id: wsRow
                    property int at: 0             // where the pill sits
                    property int dir: 1            // which way it last moved
                    readonly property real step: 15
                    readonly property int count: Math.min(10, Math.max(Ui.cfg.wsDots, at, ...Spots.workspaces))
                    implicitWidth: (count - 1) * step + 10
                    implicitHeight: 20
                    anchors.centerIn: parent
                    opacity: mid.cur === wsRow ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: Theme.dur(380); easing.type: Easing.InOutQuad } }
                    HoverHandler { id: wsHover }
                    Component.onCompleted: at = Spots.activeWs
                    // move a beat after the row starts fading in, so the stretch is seen
                    Timer {
                        id: wsMove
                        interval: 110
                        onTriggered: { const n = Spots.activeWs; wsRow.dir = n >= wsRow.at ? 1 : -1; wsRow.at = n }
                    }
                    Repeater {
                        model: wsRow.count
                        Rectangle {
                            id: wsDot
                            required property int index
                            readonly property bool used: Spots.workspaces.includes(index + 1)
                            x: 1 + index * wsRow.step
                            anchors.verticalCenter: parent.verticalCenter
                            width: 8; height: 8; radius: 4
                            color: used ? Theme.c(wsDotMa.containsMouse ? 0.55 : 0.3) : "transparent"
                            border.width: 1.5
                            border.color: used ? Theme.c(0.55) : Theme.c(wsDotMa.containsMouse ? 0.6 : 0.35)
                            MouseArea {
                                id: wsDotMa
                                anchors.fill: parent; anchors.margins: -3
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Spots.workspace(wsDot.index + 1)
                            }
                        }
                    }
                    Rectangle {
                        id: wsPill
                        readonly property real to: Math.max(0, wsRow.at - 1) * wsRow.step
                        property real lo: to                 // left edge
                        property real hi: to + 10            // right edge
                        Behavior on lo { NumberAnimation { duration: Theme.dur(wsRow.dir > 0 ? 440 : 200); easing.type: Easing.OutCubic } }
                        Behavior on hi { NumberAnimation { duration: Theme.dur(wsRow.dir > 0 ? 200 : 440); easing.type: Easing.OutCubic } }
                        x: lo
                        width: hi - lo
                        anchors.verticalCenter: parent.verticalCenter
                        height: 10; radius: 5
                        color: Theme.accent
                    }
                }

                // playing: cover · 15:55 · wave (time stays centred)
                Row {
                    id: playRow
                    anchors.centerIn: parent
                    spacing: 9
                    opacity: mid.cur === playRow ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.dur(380); easing.type: Easing.InOutQuad } }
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
                    Repeater {
                        model: String(Ui.cfg.chips || "").split(",").filter(k => k)
                        IslandChip { required property string modelData; key: modelData; anchors.verticalCenter: parent.verticalCenter }
                    }
                }

                // new track: its title, briefly
                Row {
                    id: titleRow
                    anchors.centerIn: parent
                    spacing: 7
                    opacity: mid.cur === titleRow ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.dur(380); easing.type: Easing.InOutQuad } }
                    T { bold: true; text: mid.track; width: Math.min(implicitWidth, 190); anchors.verticalCenter: parent.verticalCenter }
                }
            }

            Row {
                id: rightBtns
                x: parent.width - 8 - width
                spacing: 2
                anchors.verticalCenter: parent.verticalCenter
                Repeater {
                    model: win.btns(Ui.cfg.rightButtons)
                    IslandButton { required property string modelData; key: modelData; bar: win; playing: island.playing }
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

        // --- Caps Lock / Num Lock ---
        Page {
            id: pKeys
            shown: island.mode === "keys"
            width: island.width; pad: 0
            y: win.dockH
            Item {
                width: parent.width; height: 40
                Icon { x: 16; name: win.lockKey[0] === "Num Lock" ? "calculator" : "type"; size: 15; anchors.verticalCenter: parent.verticalCenter }
                T { x: 44; anchors.verticalCenter: parent.verticalCenter; text: win.lockKey[0] }
                Rectangle {
                    anchors.right: parent.right; anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: onT.implicitWidth + 20; height: 22; radius: 11
                    color: win.lockKey[1] ? Theme.accent : Theme.c(0.08)
                    T { id: onT; anchors.centerIn: parent; bold: true; small: true; text: win.lockKey[1] ? "On" : "Off"
                        color: win.lockKey[1] ? Theme.accentText : Theme.cream }
                }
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
                        Toggle { text: "Equalizer"; on: Eq.on; onToggled: v => Ui.cfg.eqOn = v }
                        Seg {
                            visible: Eq.on
                            options: [["Flat", "flat"], ["Bass", "bass"], ["Treble", "treble"], ["Vocal", "vocal"], ["Loud", "loud"]]
                            value: Eq.preset_
                            onPicked: v => Eq.preset(v)
                        }
                        EqBands { visible: Eq.on; width: parent.width }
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
                        T { dim: true; small: true; text: "Mic" }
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
                        NumberAnimation { to: 0.35; duration: Theme.dur(900); easing.type: Easing.InOutQuad }
                        NumberAnimation { to: 1; duration: Theme.dur(900); easing.type: Easing.InOutQuad }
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
                                Behavior on color { ColorAnimation { duration: Theme.dur(220); easing.type: Easing.OutCubic } }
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
                                    Behavior on color { ColorAnimation { duration: Theme.dur(200); easing.type: Easing.OutCubic } }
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
                        IconBtn { icon: "moon"; on: Notifs.dnd; onClicked: Notifs.setDnd(!Notifs.dnd) }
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
                        remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Theme.dur(250); easing.type: Easing.OutCubic } }
                        displaced: Transition { NumberAnimation { property: "y"; duration: Theme.dur(350); easing.type: Easing.OutCubic } }
                        add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.dur(300) } }
                        Behavior on height { NumberAnimation { duration: Theme.dur(350); easing.type: Easing.OutCubic } }
                    }
                }
            }
        }

    }
}
