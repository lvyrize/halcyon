import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris

// Settings → Welcome: you, the time over your wallpaper, quick switches, themes and shortcuts.
Column {
    id: w
    property string wall: ""
    signal leave()
    spacing: 12

    readonly property string user: Quickshell.env("USER") || ""
    readonly property int hour: clock.date.getHours()
    function island(args) { Quickshell.execDetached(["qs", "-p", Quickshell.shellDir, "ipc", "call", "island"].concat(args)) }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    // ---- hero: the wallpaper, you, the time ----
    ClippingRectangle {
        width: w.width; height: 210
        radius: 20
        color: Theme.c(0.06)
        border.width: 1; border.color: Theme.c(0.10)
        Image {
            anchors.fill: parent
            source: w.wall ? "file://" + w.wall : ""
            sourceSize.width: 1200
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: status === Image.Ready ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.dur(600); easing.type: Easing.OutCubic } }
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Theme.k(0.78) }
                GradientStop { position: 0.55; color: Theme.k(0.35) }
                GradientStop { position: 1; color: Theme.k(0.55) }
            }
        }
        Row {
            x: 30; anchors.verticalCenter: parent.verticalCenter
            spacing: 20
            Rectangle {
                width: 92; height: 92; radius: 46
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.c(0.14)
                border.width: 2; border.color: Theme.c(0.3)
                RoundImage { anchors.fill: parent; anchors.margins: 3; radius: width / 2; visible: Ui.cfg.avatar !== ""
                             source: Ui.cfg.avatar ? "file://" + Ui.cfg.avatar : "" }
                T { anchors.centerIn: parent; visible: Ui.cfg.avatar === ""; text: w.user.charAt(0).toUpperCase(); bold: true; font.pixelSize: 38 }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4
                T { text: w.hour < 5 ? "Good night" : w.hour < 12 ? "Good morning" : w.hour < 18 ? "Good afternoon" : "Good evening"
                    bold: true; font.pixelSize: 30 }
                T { text: w.user; dim: true; font.pixelSize: 15 }
            }
        }
        Column {
            anchors.right: parent.right; anchors.rightMargin: 30
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            T { anchors.right: parent.right; text: Qt.formatTime(clock.date, Ui.clock24 ? "HH:mm" : "h:mm")
                bold: true; font.pixelSize: 56; font.features: { "tnum": 1 } }
            T { anchors.right: parent.right; text: Qt.formatDate(clock.date, "dddd, d MMMM"); dim: true; font.pixelSize: 14 }
        }
    }

    // ---- quick switches ----
    Row {
        id: quick
        spacing: 12
        readonly property var items: [
            ["bell-off", "Do not disturb", "dnd"], ["sun", "Stay awake", "caffeine"],
            ["cloud-snow", "Effects", "effect"], ["message-circle", "Pop-ups", "toasts"]
        ]
        Repeater {
            model: quick.items
            Rectangle {
                id: q
                required property var modelData
                readonly property bool on: modelData[2] === "effect" ? Ui.cfg.effect !== "none" : !!Ui.cfg[modelData[2]]
                width: (w.width - 36) / 4; height: 96
                radius: 20
                color: on ? Theme.cream : qm.containsMouse ? Theme.c(0.10) : Theme.c(0.06)
                border.width: 1; border.color: on ? Theme.cream : Theme.c(0.10)
                scale: qm.pressed ? 0.96 : qm.containsMouse ? 1.025 : 1
                Behavior on color { ColorAnimation { duration: Theme.dur(260); easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: Theme.dur(240); easing.type: Easing.OutCubic } }
                Rectangle {
                    x: 16; y: 16; width: 34; height: 34; radius: 17
                    color: q.on ? Theme.k(0.1) : Theme.c(0.08)
                    Icon { anchors.centerIn: parent; name: q.modelData[0]; size: 16; dark: q.on }
                }
                T { x: 18; anchors.bottom: parent.bottom; anchors.bottomMargin: 16; text: q.modelData[1]; bold: true
                    color: q.on ? Theme.ink : Theme.cream }
                MouseArea { id: qm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { if (q.modelData[2] === "effect") Ui.cfg.effect = q.on ? "none" : "weather"; else Ui.cfg[q.modelData[2]] = !q.on } }
            }
        }
    }

    // ---- what's playing, and the weather ----
    Row {
        spacing: 12
        Rectangle {
            id: np
            readonly property var p: Mpris.players.values.find(p => p.isPlaying) || Mpris.players.values[0] || null
            width: (w.width - 12) * 0.62; height: 120
            radius: 20
            color: Theme.c(0.06)
            border.width: 1; border.color: Theme.c(0.10)
            ClippingRectangle {
                id: art
                x: 14; anchors.verticalCenter: parent.verticalCenter
                width: 92; height: 92; radius: 14
                color: Theme.c(0.08)
                Image { anchors.fill: parent; source: np.p ? np.p.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 200 }
                Icon { anchors.centerIn: parent; name: "music"; size: 24; opacity: 0.5; visible: !np.p || !np.p.trackArtUrl }
            }
            Column {
                x: art.x + art.width + 18
                width: parent.width - x - 20
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4
                T { width: parent.width; text: np.p ? np.p.trackTitle || np.p.identity : "Nothing playing"; bold: true; font.pixelSize: 15; dim: !np.p }
                T { width: parent.width; text: np.p ? np.p.trackArtist || "" : ""; dim: true; visible: text !== "" }
                Row {
                    visible: !!np.p
                    topPadding: 8
                    spacing: 8
                    SPill { icon: "skip-back"; onClicked: np.p.previous() }
                    SPill { icon: np.p && np.p.isPlaying ? "pause" : "play"; on: true; onClicked: np.p.togglePlaying() }
                    SPill { icon: "skip-forward"; onClicked: np.p.next() }
                }
            }
        }
        Rectangle {
            width: (w.width - 12) * 0.38; height: 120
            radius: 20
            color: Theme.c(0.06)
            border.width: 1; border.color: Theme.c(0.10)
            Icon { x: 22; y: 22; name: Weather.icon; size: 26 }
            T { anchors.right: parent.right; anchors.rightMargin: 22; y: 16; text: Weather.temp + "°"; bold: true; font.pixelSize: 34 }
            Column {
                x: 22; anchors.bottom: parent.bottom; anchors.bottomMargin: 16
                width: parent.width - 44
                spacing: 2
                T { width: parent.width; text: Weather.desc; bold: true }
                T { width: parent.width; text: Weather.low + "° / " + Weather.high + "°"; dim: true; small: true }
            }
        }
    }

    // ---- screen time ----
    SScreenTime { width: w.width; visible: Ui.cfg.screenTime }

    // ---- themes, one click each ----
    Rectangle {
        width: w.width; height: 92
        radius: 20
        color: Theme.c(0.06)
        border.width: 1; border.color: Theme.c(0.10)
        T { x: 22; anchors.verticalCenter: parent.verticalCenter; text: "Theme"; bold: true; font.pixelSize: 15 }
        Row {
            anchors.right: parent.right; anchors.rightMargin: 22
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12
            Repeater {
                model: [["cream", "#fdf5c9", "#0c0c0a"], ["paper", "#16150f", "#fdf5c9"], ["mono", "#f0f0f0", "#0a0a0a"],
                        ["sage", "#d9e6c6", "#0e120c"], ["gruvbox", "#ebdbb2", "#1d2021"], ["nord", "#e5e9f0", "#2b303b"],
                        ["rose", "#e0def4", "#191724"]]
                Item {
                    id: sw
                    required property var modelData
                    readonly property bool on: Ui.cfg.theme === modelData[0]
                    width: 48; height: 48
                    Rectangle {
                        anchors.fill: parent; radius: 24
                        color: "transparent"
                        border.width: 2; border.color: sw.on ? Theme.cream : "transparent"
                    }
                    Rectangle {
                        anchors.centerIn: parent
                        width: 38; height: 38; radius: 19
                        color: sw.modelData[2]
                        border.width: 1; border.color: Theme.c(0.2)
                        scale: sm.containsMouse ? 1.1 : 1
                        Behavior on scale { NumberAnimation { duration: Theme.dur(240); easing.type: Easing.OutCubic } }
                        Rectangle { anchors.centerIn: parent; width: 16; height: 16; radius: 8; color: sw.modelData[1] }
                    }
                    MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: Ui.setTheme(sw.modelData[0]) }
                }
            }
        }
    }

    // ---- shortcuts ----
    Row {
        id: cuts
        spacing: 12
        readonly property var items: [
            ["search", "Launcher", () => { w.leave(); w.island(["open", "run"]) }, true],
            ["camera", "Screenshot", () => { w.leave(); Quickshell.execDetached(["sh", "-c", 'sleep 0.45; qs -p "$1" ipc call island snap', "sh", Quickshell.shellDir]) }, true],
            ["image", "Wallpapers", () => { w.leave(); Quickshell.execDetached([Quickshell.shellDir + "/bin/walls-toggle.sh"]) }, !Ui.plain],
            ["keyboard", "Guide", () => { w.leave(); Quickshell.execDetached([Quickshell.shellDir + "/bin/welcome.sh"]) }, !Ui.hypr || Ui.canSwitch],
            ["lock", "Lock", () => { w.leave(); Ui.lock() }, true]
        ].filter(c => c[3])
        Repeater {
            model: cuts.items
            Rectangle {
                id: c
                required property var modelData
                width: (w.width - 12 * (cuts.items.length - 1)) / cuts.items.length; height: 64
                radius: 20
                color: cm.containsMouse ? Theme.c(0.10) : Theme.c(0.06)
                border.width: 1; border.color: Theme.c(0.10)
                scale: cm.pressed ? 0.96 : cm.containsMouse ? 1.025 : 1
                Behavior on color { ColorAnimation { duration: Theme.dur(200) } }
                Behavior on scale { NumberAnimation { duration: Theme.dur(240); easing.type: Easing.OutCubic } }
                Row {
                    anchors.centerIn: parent
                    spacing: 10
                    Icon { name: c.modelData[0]; size: 17; anchors.verticalCenter: parent.verticalCenter }
                    T { text: c.modelData[1]; bold: true; anchors.verticalCenter: parent.verticalCenter }
                }
                MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: c.modelData[2]() }
            }
        }
    }
}
