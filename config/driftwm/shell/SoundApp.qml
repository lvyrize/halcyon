import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Pipewire

// One app playing (or recording) sound: its icon mutes it, the slider sets its volume,
// the speaker button sends it to another device.
Item {
    id: r
    required property var modelData
    readonly property var node: modelData
    property var devices: []          // where this app could play instead
    property bool open: false
    readonly property var a: node ? node.audio : null
    readonly property bool muted: a ? a.muted : false
    readonly property real vol: a ? a.volume : 0
    readonly property var p: node ? node.properties || {} : ({})
    // some apps only say "cpal-pulseaudio-2383": ask the process its name instead
    readonly property bool generic: /^cpal-|^alsa|pulseaudio-\d+$/i.test(p["application.name"] || node.name || "")
    FileView {
        id: comm
        path: r.generic && r.p["application.process.id"] ? "/proc/" + r.p["application.process.id"] + "/comm" : ""
        blockLoading: true
    }
    readonly property string proc: r.generic && comm.loaded ? comm.text().trim() : ""
    readonly property string name: {
        if (proc) return Launcher.appName(proc)
        const n = p["application.name"] || p["application.process.binary"] || node.description || node.name || "App"
        return n.charAt(0).toUpperCase() + n.slice(1)
    }
    // "(16)TikTok - Make Your Day", not the generic "Playback"
    readonly property string what: {
        const m = p["media.name"] || ""
        return /^(playback|recordstream|audio stream #?\d*|audiostream|output|input)$/i.test(m) || m === name || m === p["application.name"] ? "" : m
    }
    readonly property string iconSrc: {
        const bin = (p["application.process.binary"] || "").replace(/-bin$|\.exe$|-preloader$/, "")
        if (proc) return Launcher.appIcon(proc)
        return Launcher.iconFor(p["application.icon-name"] || "") || Launcher.appIcon(p["application.name"] || "") || Launcher.appIcon(bin)
    }
    // the device it plays on now
    PwNodeLinkTracker { id: links; node: r.node }
    readonly property var device: {
        const gs = links.linkGroups || []
        for (const g of gs) {
            const o = node.isSink ? g.target : g.source
            if (o && !o.isStream) return o
        }
        return null
    }

    width: parent ? parent.width : 0
    height: col.implicitHeight

    Column {
        id: col
        width: parent.width
        spacing: 0
        Item {
            width: parent.width
            height: 40
            // the app's icon; click to mute
            Rectangle {
                id: box
                width: 32; height: 32; radius: 10
                anchors.verticalCenter: parent.verticalCenter
                color: mma.containsMouse ? Theme.c(0.12) : Theme.c(0.07)
                Behavior on color { ColorAnimation { duration: Theme.dur(200); easing.type: Easing.OutCubic } }
                IconImage {
                    id: ic
                    anchors.centerIn: parent
                    implicitSize: 20
                    source: r.iconSrc
                    asynchronous: true
                    visible: r.iconSrc !== ""
                    opacity: r.muted ? 0.25 : 1
                    Behavior on opacity { NumberAnimation { duration: Theme.dur(200) } }
                }
                Avatar {
                    visible: r.iconSrc === ""
                    anchors.centerIn: parent
                    square: true
                    size: 20
                    label: r.name
                    opacity: r.muted ? 0.25 : 1
                }
                Icon {
                    anchors.centerIn: parent
                    name: r.node && !r.node.isSink ? "mic-off" : "volume-x"
                    size: 14
                    opacity: r.muted ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.dur(200) } }
                }
                MouseArea {
                    id: mma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (r.a) r.a.muted = !r.a.muted
                }
            }
            // name · what it's playing, percentage
            Item {
                x: 42
                y: 3
                width: parent.width - 42 - (dev.visible ? 30 : 0)
                height: 16
                Row {
                    spacing: 5
                    width: parent.width - pct.width - 8
                    clip: true
                    T { id: nm; text: r.name; bold: true; width: Math.min(implicitWidth, parent.width) }
                    T {
                        visible: r.what !== ""
                        text: r.what
                        dim: true
                        small: true
                        width: Math.max(0, parent.width - nm.width - 5)
                        anchors.baseline: nm.baseline
                    }
                }
                T {
                    id: pct
                    anchors.right: parent.right
                    text: r.muted ? "Off" : Math.round(r.vol * 100) + "%"
                    dim: true
                    small: true
                    font.features: { "tnum": 1 }
                }
            }
            Slide {
                wheel: false
                x: 42
                y: 21
                width: parent.width - 42 - (dev.visible ? 30 : 0)
                value: r.muted ? 0 : r.vol
                onMoved: v => { if (r.a) { r.a.muted = false; r.a.volume = v } }
            }
            // send it to another device
            IconBtn {
                id: dev
                visible: r.devices.length > 1 && r.node.isSink
                size: 24
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                icon: "speaker"
                on: r.open
                onClicked: r.open = !r.open
            }
        }
        DevicePick {
            x: 42
            width: parent.width - 42
            nodes: r.devices
            current: r.device
            open: r.open && dev.visible
            onPicked: n => {
                // WirePlumber moves the stream and remembers it for this app
                const serial = (n.properties || {})["object.serial"]
                Quickshell.execDetached(["pw-metadata", String(r.node.id), "target.object", String(serial || n.name), serial ? "Spa:Id" : "Spa:String"])
                r.open = false
            }
        }
    }
}
