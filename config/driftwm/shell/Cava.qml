pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// Settings → Island → Music → Real visualizer: cava listening to what plays, only while music
// plays. levels: one 0..1 value a bar, about 30 times a second.
Singleton {
    id: root
    readonly property bool want: Mpris.players.values.some(p => p.isPlaying)
    readonly property bool on: Ui.cfg.visualizer && want
    readonly property int bars: Math.max(3, Math.min(9, Ui.cfg.waveBars))
    property var levels: []
    readonly property string conf: Quickshell.env("HOME") + "/.cache/driftwm-shell/cava.conf"
    FileView {
        id: f
        path: root.conf
        onSaved: if (root.on) { p.running = false; p.running = true }
    }
    function write() {
        f.setText("[general]\nbars = " + bars + "\nframerate = 30\nsensitivity = 120\n"
                + "[input]\nmethod = pipewire\nsource = auto\n"
                + "[output]\nmethod = raw\nraw_target = /dev/stdout\ndata_format = ascii\nascii_max_range = 100\nbar_delimiter = 59\nchannels = mono\n"
                + "[smoothing]\nnoise_reduction = 70\n")
    }
    onOnChanged: { if (on) write(); else { p.running = false; levels = [] } }
    onBarsChanged: if (on) write()
    Process {
        id: p
        command: ["cava", "-p", root.conf]
        stdout: SplitParser {
            onRead: line => root.levels = line.split(";").filter(v => v !== "").map(v => Math.min(1, +v / 100))
        }
    }
}
