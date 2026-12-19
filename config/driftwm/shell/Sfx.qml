pragma Singleton
import QtQuick
import Quickshell

// Settings → Sound effects: small sounds for volume, screenshots, lock and unlock, from a theme in
// /usr/share/sounds. play() is a no-op while they're off.
Singleton {
    id: root
    readonly property var packs: ({
        freedesktop: { dir: "/usr/share/sounds/freedesktop/stereo/", volume: "audio-volume-change", shot: "camera-shutter",
                       lock: "service-logout", unlock: "service-login", plug: "device-added", done: "complete" },
        ocean: { dir: "/usr/share/sounds/ocean/stereo/", volume: "audio-volume-change", shot: "completion-success",
                 lock: "desktop-logout", unlock: "desktop-login", plug: "device-added", done: "completion-success" }
    })
    property real last: 0
    function play(ev) {
        const p = packs[Ui.cfg.soundPack]
        if (!p || !p[ev] || !Ui.cfg["sfx_" + ev]) return
        const now = Date.now()
        if (ev === "volume" && now - last < 110) return     // a drag sends many; tick a few times
        last = now
        Quickshell.execDetached(["pw-play", "--volume", String(Ui.cfg.soundVolume / 100), p.dir + p[ev] + ".oga"])
    }
}
