pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property int cpu: 0
    property int cpuTemp: 0
    property int gpu: 0
    property int gpuTemp: 0
    property real memUsed: 0     // kB
    property real memTotal: 1
    property real diskUsed: 0
    property real diskTotal: 1
    property int up: 0
    property real rx: 0          // network, bytes a second
    property real tx: 0
    function speed(b) { return b >= 1048576 ? (b / 1048576).toFixed(1) + " MB/s" : b >= 1024 ? Math.round(b / 1024) + " KB/s" : Math.round(b) + " B/s" }
    property var cpuHist: []
    property var gpuHist: []

    function gib(kb) { return (kb / 1048576).toFixed(1) }
    function uptime() {
        const h = Math.floor(up / 3600), m = Math.floor(up % 3600 / 60)
        return "Up " + (h ? h + "h " : "") + m + "m"
    }

    Process {
        running: true
        command: ["bash", Quickshell.shellDir + "/sysmon.sh"]
        stdout: SplitParser {
            onRead: line => {
                let j; try { j = JSON.parse(line) } catch (e) { return }
                root.cpu = j.cpu; root.cpuTemp = j.cpuTemp; root.gpu = j.gpu; root.gpuTemp = j.gpuTemp
                root.memUsed = j.memUsed; root.memTotal = j.memTotal
                root.diskUsed = j.diskUsed; root.diskTotal = j.diskTotal; root.up = j.up; root.rx = j.rx || 0; root.tx = j.tx || 0
                root.cpuHist = root.cpuHist.concat([j.cpu]).slice(-14)
                root.gpuHist = root.gpuHist.concat([j.gpu]).slice(-14)
            }
        }
    }
}
