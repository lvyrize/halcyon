// The lock screen, its own process so the dock can't take it down: qs -p lock.qml (bin/lock.sh).
// DRIFT_LOCK_TEST=1 shows it in a normal window without locking, and closes after a few seconds.
// If it ever gets stuck: Ctrl+Alt+F2, log in, and run  pkill -x -f "qs -p .*lock.qml"; WAYLAND_DISPLAY=wayland-1 swaylock
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import Quickshell.Services.Mpris

ShellRoot {
    id: root
    readonly property bool test: Quickshell.env("DRIFT_LOCK_TEST") === "1"
    property string wall: ""
    property string pending: ""
    property bool busy: false
    property string err: ""
    readonly property string playing: {
        const p = Mpris.players.values.find(p => p.isPlaying && Ui.isMusic(p))
        return p ? [p.trackTitle, p.trackArtist].filter(s => s).join(" · ") : ""
    }
    signal cleared()

    function submit(pw) {
        if (busy) return
        busy = true
        err = ""
        pending = pw
        if (pam.active && pam.responseRequired) { pam.respond(pending); pending = "" }
        else if (!pam.active && !pam.start()) { busy = false; err = "Couldn't check the password" }
    }
    Component.onCompleted: if (!test) Sfx.play("lock")
    function unlock() {
        Sfx.play("unlock")
        lock.locked = false
        quitSoon.start()
    }

    Timer { id: quitSoon; interval: 150; onTriggered: Qt.quit() }
    Timer { id: calm; interval: 2500; onTriggered: root.err = "" }
    Timer { running: root.test; interval: 5000; onTriggered: Qt.quit() }

    Process {
        running: true
        command: ["sh", "-c", '{ head -1 "$HOME/.cache/driftwm-walls/current" 2>/dev/null || sed -n "s/^path = \\"\\(.*\\)\\".*# wallpaper$/\\1/p" "$HOME/.config/driftwm/config.toml"; } | head -1']
        stdout: StdioCollector { onStreamFinished: root.wall = text.trim() }
    }

    PamContext {
        id: pam
        config: "swaylock"
        onResponseRequiredChanged: {
            if (!responseRequired || root.pending === "") return
            const t = root.pending
            root.pending = ""
            respond(t)
        }
        onCompleted: result => {
            root.busy = false
            if (result === PamResult.Success) root.unlock()
            else { root.err = "Wrong password"; root.cleared(); calm.restart() }
        }
        onError: e => { root.busy = false; root.err = "Couldn't check the password"; root.cleared(); calm.restart() }
    }

    WlSessionLock {
        id: lock
        locked: !root.test
        WlSessionLockSurface {
            color: Theme.ink
            LockFace {
                id: lf
                anchors.fill: parent
                wall: root.wall; busy: root.busy; err: root.err; playing: root.playing
                onSubmit: pw => root.submit(pw)
                Connections { target: root; function onCleared() { lf.clear() } }
            }
        }
    }

    // preview without locking
    LazyLoader {
        active: root.test
        PanelWindow {
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "drift-lock-test"
            LockFace {
                anchors.fill: parent
                wall: root.wall; busy: root.busy; err: root.err; playing: root.playing
                onSubmit: pw => root.submit(pw)
            }
        }
    }
}
