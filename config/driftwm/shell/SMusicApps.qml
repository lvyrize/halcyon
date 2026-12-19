import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// Settings → Island → Music → Music apps: the installed apps that play music, and anything
// playing right now. On means the island follows it. Add picks any other app.
SGroup {
    id: g
    function key(id) { return String(id).replace(/\.desktop$/, "").toLowerCase() }
    function list(k) { return String(Ui.cfg[k] || "").split(",").map(s => s.trim().toLowerCase()).filter(s => s) }
    function builtin(k, name) { const s = k + " " + String(name).toLowerCase(); return Ui.musicApps.some(m => s.includes(m)) }
    function isOn(r) { return (r.builtin || list("musicExtra").includes(r.key)) && !list("musicOff").includes(r.key) }
    function setOn(r, v) {
        const extra = list("musicExtra").filter(x => x !== r.key), off = list("musicOff").filter(x => x !== r.key)
        if (v && !r.builtin) extra.push(r.key)
        if (!v && r.builtin) off.push(r.key)
        Ui.cfg.musicExtra = extra.join(","); Ui.cfg.musicOff = off.join(",")
    }
    // music players you have, audio apps, what's playing now, and what you added
    readonly property var apps: {
        const out = [], seen = {}
        const put = (k, name, b) => { if (!k || seen[k]) return; seen[k] = 1; out.push({ key: k, name: name, builtin: b }) }
        for (const a of SetUi.apps) {
            const k = key(a[1]), b = builtin(k, a[0])
            if (b || list("musicExtra").includes(k) || /audio\/(mpeg|flac|ogg)/.test(a[2])) put(k, a[0], b)
        }
        for (const p of Mpris.players.values) {
            const k = key(p.desktopEntry || p.identity)
            if (!seen[k]) put(k, p.identity || k, builtin(k, p.identity))
        }
        for (const k of list("musicExtra")) put(k, k, false)
        return out.sort((a, b) => (isOn(b) - isOn(a)) || a.name.localeCompare(b.name))
    }
    Item {
        width: parent.width; height: 52
        Rectangle {
            x: 14; width: 30; height: 30; radius: 10
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.c(0.065)
            Icon { anchors.centerIn: parent; name: "headphones"; size: 15; opacity: 0.9 }
        }
        T { x: 58; anchors.verticalCenter: parent.verticalCenter; text: "Music apps" }
        SPill {
            id: add
            anchors.right: parent.right; anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            icon: "plus"; text: "Add"
            onClicked: SetUi.menuAt === add ? SetUi.closeMenu()
                : SetUi.menu(add, SetUi.apps.filter(a => !g.apps.some(r => r.key === g.key(a[1]))).map(a => [a[0], a[1]]), "",
                             id => g.setOn({ key: g.key(id), builtin: false }, true))
        }
    }
    Repeater {
        model: g.apps
        Item {
            id: r
            required property var modelData
            width: g.width; height: 48
            Rectangle { x: 58; width: parent.width - 74; height: 1; color: Theme.c(0.06) }
            T { x: 58; anchors.verticalCenter: parent.verticalCenter; text: r.modelData.name; width: parent.width - 160 }
            SSwitch {
                anchors.right: parent.right; anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                spec: ({ get: () => g.isOn(r.modelData), set: v => g.setOn(r.modelData, v) })
            }
        }
    }
}
