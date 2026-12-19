import QtQuick
import Quickshell
import Quickshell.Io

// Welcome → screen time: today's total, the last seven days, and today's top apps.
Rectangle {
    id: st
    property var days: ({})
    radius: 20
    color: Theme.c(0.06)
    border.width: 1; border.color: Theme.c(0.10)
    height: 186

    FileView {
        path: Quickshell.env("HOME") + "/.local/state/driftwood/screentime.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { st.days = JSON.parse(text()) } catch (e) {} }
    }
    function dayKey(back) { const d = new Date(); d.setDate(d.getDate() - back); return Qt.formatDate(d, "yyyy-MM-dd") }
    function total(k) { const d = days[k] || {}; return Object.keys(d).reduce((a, x) => a + d[x], 0) }
    function fmt(s) { const h = Math.floor(s / 3600), m = Math.round(s % 3600 / 60); return h ? h + "h " + m + "m" : m + "m" }
    function name(id) {
        const e = DesktopEntries.heuristicLookup(id)
        if (e && e.name) return e.name
        const s = id.split(".").pop(); return s.charAt(0).toUpperCase() + s.slice(1)
    }
    readonly property var week: [6, 5, 4, 3, 2, 1, 0].map(b => ({ key: dayKey(b), secs: total(dayKey(b)), today: b === 0 }))
    readonly property real peak: Math.max(3600, ...week.map(d => d.secs))
    readonly property var best: { const d = days[dayKey(0)] || {}; return Object.keys(d).sort((a, b) => d[b] - d[a]).slice(0, 4).map(k => [k, d[k]]) }

    // left: today, and the week as bars
    Column {
        x: 22; y: 18
        spacing: 2
        T { text: "Screen time"; dim: true; small: true }
        T { text: st.fmt(st.total(st.dayKey(0))); bold: true; font.pixelSize: 26 }
    }
    Row {
        x: 22; y: st.height - height - 18
        spacing: 10
        Repeater {
            model: st.week
            Column {
                required property var modelData
                spacing: 6
                Item {
                    width: 18; height: 62
                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width; radius: 5
                        height: Math.max(4, parent.height * modelData.secs / st.peak)
                        color: modelData.today ? Theme.accent : Theme.c(0.18)
                        Behavior on height { NumberAnimation { duration: Theme.dur(500); easing.type: Easing.OutCubic } }
                    }
                }
                T { anchors.horizontalCenter: parent.horizontalCenter; small: true; dim: !modelData.today
                    text: Qt.formatDate(new Date(modelData.key + "T12:00"), "ddd").charAt(0) }
            }
        }
    }
    // right: today's top apps
    Column {
        x: st.width * 0.42; width: st.width - x - 22
        y: (st.height - height) / 2
        spacing: 10
        Repeater {
            model: st.best
            Column {
                required property var modelData
                width: parent.width
                spacing: 4
                Item {
                    width: parent.width; height: 16
                    T { text: st.name(modelData[0]); width: parent.width - 70 }
                    T { anchors.right: parent.right; text: st.fmt(modelData[1]); dim: true; small: true }
                }
                Rectangle {
                    width: parent.width; height: 5; radius: 2.5; color: Theme.c(0.08)
                    Rectangle { width: parent.width * modelData[1] / st.best[0][1]; height: parent.height; radius: 2.5; color: Theme.c(0.5) }
                }
            }
        }
        T { visible: st.best.length === 0; text: "Nothing yet today"; dim: true }
    }
}
