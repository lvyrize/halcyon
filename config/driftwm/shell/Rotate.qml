pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The picker's shuffle: a new wallpaper every rotateEvery minutes, from rotateFolder ("" = all),
// never the same one twice in a row. Pictures only, kept in the style they're in.
Singleton {
    id: root
    readonly property int every: Ui.cfg.rotateEvery
    property string last: ""
    FileView {
        id: idx
        path: Quickshell.env("HOME") + "/.cache/driftwm-walls/index.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }
    function next() {
        let l = []
        try { l = JSON.parse(idx.text()) } catch (e) { return }
        l = l.filter(e => e.kind === "picture" && (!Ui.cfg.rotateFolder || e.folder === Ui.cfg.rotateFolder) && e.path !== last)
        if (!l.length) return
        const e = l[Math.floor(Math.random() * l.length)]
        last = e.path
        Quickshell.execDetached([Quickshell.shellDir + "/bin/walls-apply.sh", e.path, "original", ""])
    }
    Timer {
        running: root.every > 0
        interval: Math.max(1, root.every) * 60000
        repeat: true
        onTriggered: root.next()
    }
}
