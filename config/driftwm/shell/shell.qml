//@ pragma UseQApplication
//@ pragma Env QT_QUICK_BACKEND=software
// drift shell: island bar + panels + notifications for driftwm
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    Variants {
        model: Quickshell.screens
        Bar {}
    }

    // qs -p ~/.config/driftwm/shell ipc call island open ntf
    IpcHandler {
        target: "island"
        function open(p: string): void { Ui.toggle(p) }
        function close(): void { Ui.panel = "" }
        function sides(): void { Ui.setSides(!Ui.sides) }
        // bin/shot.sh calls this with the saved picture
        function shot(path: string): void { Ui.shotTaken(path) }
        // Super+1-9 and Super+Shift+1-9
        function spot(n: string): void { Spots.go(n) }
        function send(n: string): void { Spots.send(n) }
        // Super+Space: music only, never the browser
        function playpause(): void { Ui.playPause() }
    }

    // lock after a while without input (Settings → Lock after); not while something is fullscreen,
    // and not while an app asks to stay awake (videos)
    IdleMonitor {
        enabled: Ui.cfg.lockAfter > 0
        timeout: Math.max(1, Ui.cfg.lockAfter) * 60
        respectInhibitors: true
        onIsIdleChanged: if (isIdle && !Spots.fullscreen) Ui.lock()
    }

    // start the background services right away
    Component.onCompleted: [Notifs.dnd, Sys.cpu, Weather.temp, Spots.current]
}
