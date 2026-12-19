import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

// The shelf's System: the four meters, and which apps use the most memory right now.
Column {
    id: sy
    spacing: 6

    Grid {
        columns: 2
        spacing: 6
        readonly property real cw: (sy.width - 6) / 2
        StatCard { width: parent.cw; icon: "cpu"; label: "CPU · " + Sys.cpuTemp + "°"; value: Sys.cpu + "%"; hist: Sys.cpuHist }
        StatCard { width: parent.cw; icon: "microchip"; label: "GPU · " + Sys.gpuTemp + "°"; value: Sys.gpu + "%"; hist: Sys.gpuHist }
        StatCard { width: parent.cw; icon: "memory-stick"; label: "RAM"; value: Sys.gib(Sys.memUsed); unit: "/ " + Sys.gib(Sys.memTotal) + " G"; frac: Sys.memUsed / Sys.memTotal }
        StatCard { width: parent.cw; icon: "hard-drive"; label: "Disk"; value: Math.round(Sys.diskUsed / 1048576); unit: "/ " + Math.round(Sys.diskTotal / 1048576) + " G"; frac: Sys.diskUsed / Sys.diskTotal }
    }

    // [{ exe, mb }]: memory summed per program (by its executable, so a browser's tabs and
    // Steam's helpers count as one), refreshed every few seconds while this is shown
    property var hogs: []
    Process {
        id: ps
        command: ["python3", "-c", "import os, collections\n"
            + "m = collections.Counter()\n"
            + "for p in os.listdir('/proc'):\n"
            + "    if not p.isdigit(): continue\n"
            + "    try:\n"
            + "        e = os.path.basename(os.readlink('/proc/' + p + '/exe')).removesuffix(' (deleted)')\n"
            + "        for l in open('/proc/' + p + '/status'):\n"
            + "            if l.startswith('VmRSS'): m['steam' if e == 'steamwebhelper' else e] += int(l.split()[1]); break\n"
            + "    except Exception: pass\n"
            + "for k, v in m.most_common(5): print(v, k)\n"]
        stdout: StdioCollector {
            onStreamFinished: sy.hogs = text.trim().split("\n").filter(l => l).map(l => {
                const i = l.indexOf(" ")
                return { mb: Math.round(Number(l.slice(0, i)) / 1024), exe: l.slice(i + 1) }
            })
        }
    }
    Timer { interval: 3000; running: sy.visible; repeat: true; triggeredOnStart: true; onTriggered: ps.running = true }

    // the apps, in one card like the meters
    Rectangle {
        width: sy.width
        height: apps.implicitHeight + 12
        radius: 14
        color: Theme.c(0.05)
        visible: sy.hogs.length > 0

        Column {
            id: apps
            x: 6; y: 6
            width: parent.width - 12
            Repeater {
                model: sy.hogs
                Item {
                    id: row
                    required property var modelData
                    required property int index
                    // zen-bin -> zen, claude-desktop -> claude-desktop: whatever finds its app
                    readonly property string id: modelData.exe.replace(/-bin$/, "")
                    // claude-desktop -> com.anthropic.Claude, sober -> org.vinegarhq.Sober
                    readonly property var entry: DesktopEntries.heuristicLookup(id) || DesktopEntries.heuristicLookup(id.split("-")[0])
                        || DesktopEntries.applications.values.find(e => e.icon === id || [id, id.split("-")[0]].includes(e.id.toLowerCase().split(".").pop())) || null
                    readonly property string name: entry ? entry.name : id === "qs" ? "Shell" : id.charAt(0).toUpperCase() + id.slice(1)
                    readonly property real share: modelData.mb / Math.max(1, Sys.memUsed / 1024)
                    width: apps.width; height: 36

                    Rectangle { anchors.fill: parent; radius: 10; color: hov.hovered ? Theme.c(0.05) : "transparent" }
                    HoverHandler { id: hov }

                    IconImage {
                        id: ic
                        x: 8; anchors.verticalCenter: parent.verticalCenter
                        implicitSize: 20
                        source: row.entry ? Launcher.iconFor(row.entry.icon) : ""
                        visible: status === Image.Ready
                    }
                    Avatar { x: 8; anchors.verticalCenter: parent.verticalCenter; size: 20; square: true; label: row.name; visible: !ic.visible }
                    T {
                        x: 38; anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - x - 120
                        elide: Text.ElideRight
                        text: row.name
                    }
                    // share of the memory in use
                    Rectangle {
                        anchors.right: val.left; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                        width: 44; height: 4; radius: 2
                        color: Theme.c(0.1)
                        Rectangle {
                            width: Math.max(4, parent.width * Math.min(1, row.share)); height: parent.height; radius: 2
                            color: row.index === 0 ? Theme.accent : Theme.c(0.45)
                            Behavior on width { NumberAnimation { duration: Theme.dur(400); easing.type: Easing.OutCubic } }
                        }
                    }
                    T {
                        id: val
                        anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
                        width: 52; horizontalAlignment: Text.AlignRight
                        dim: true
                        font.features: { "tnum": 1 }
                        text: row.modelData.mb >= 1024 ? (row.modelData.mb / 1024).toFixed(1) + " G" : row.modelData.mb + " M"
                    }
                }
            }
        }
    }
}
