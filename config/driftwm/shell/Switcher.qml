pragma Singleton
import QtQuick
import Quickshell

// Alt+Tab in the island: your windows, most recently used first.
// Hold Alt and tap Tab to move along; let go of Alt to fly there.
Singleton {
    id: root
    property var list: []
    property int sel: 0
    readonly property var cur: list.length ? list[sel] : null

    // Alt+Tab (dir 1) and Alt+Shift+Tab (dir -1), from the keybinding or from the open switcher
    function step(dir) {
        if (Ui.panel !== "switch") {
            list = Spots.recent().slice(0, 9)
            if (list.length === 0) return
            if (list.length === 1) { pick(list[0]); return }
            sel = dir > 0 ? 1 : list.length - 1
            Ui.panel = "switch"
        } else if (list.length) {
            sel = (sel + dir + list.length) % list.length
        }
        idle.restart()
    }
    function commit() {
        if (Ui.panel !== "switch") return
        const w = cur
        Ui.panel = ""
        idle.stop()
        if (w) pick(w)
    }
    function cancel() { idle.stop(); if (Ui.panel === "switch") Ui.panel = "" }
    function pick(w) { Spots.show(w) }

    // if letting go of Alt never reaches us, choose after a moment without Tab presses
    Timer { id: idle; interval: 1100; onTriggered: root.commit() }
}
