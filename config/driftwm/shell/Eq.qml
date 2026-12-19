pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

// The equalizer in the sound panel: a PipeWire filter (ten bands) that the island runs while it's
// on, as its own `pipewire -c` process. It becomes the default output and plays into the device
// that was the default before. Gains live in settings.json (eq), so Settings can change them too.
Singleton {
    id: root
    readonly property var freqs: [32, 64, 125, 250, 500, 1000, 2000, 4000, 8000, 16000]
    readonly property var labels: ["32", "64", "125", "250", "500", "1k", "2k", "4k", "8k", "16k"]
    readonly property var presets: ({
        flat: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
        bass: [6, 5, 4, 2, 0, 0, 0, 0, 0, 0],
        treble: [0, 0, 0, 0, 0, 1, 2, 4, 5, 6],
        vocal: [-2, -2, -1, 1, 3, 4, 3, 1, 0, -1],
        loud: [5, 4, 1, 0, -1, -1, 0, 2, 4, 5]
    })
    readonly property bool on: Ui.cfg.eqOn
    readonly property var gains: {
        const g = String(Ui.cfg.eq || "").split(",").map(Number)
        return freqs.map((_, i) => isFinite(g[i]) ? g[i] : 0)
    }
    function setGain(i, v) { const g = gains.slice(); g[i] = Math.round(v * 2) / 2; Ui.cfg.eq = g.join(",") }
    function preset(name) { if (presets[name]) Ui.cfg.eq = presets[name].join(",") }
    readonly property string preset_: Object.keys(presets).find(k => presets[k].join(",") === gains.join(",")) || ""

    readonly property string conf: Quickshell.env("HOME") + "/.cache/driftwm-shell/eq.conf"
    property string target: ""          // the device the equalizer plays into
    readonly property var node: Pipewire.nodes.values.find(n => n.name === "driftwood_eq") || null

    function confText() {
        const nodes = freqs.map((f, i) => '{ type = builtin name = b' + i + ' label = ' + (i === 0 ? "bq_lowshelf" : i === 9 ? "bq_highshelf" : "bq_peaking")
            + ' control = { "Freq" = ' + f + '.0 "Q" = 1.0 "Gain" = ' + gains[i].toFixed(1) + ' } }').join("\n            ")
        const links = freqs.slice(1).map((_, i) => '{ output = "b' + i + ':Out" input = "b' + (i + 1) + ':In" }').join("\n            ")
        return 'context.properties = { log.level = 0 }\n'
            + 'context.spa-libs = { audio.convert.* = audioconvert/libspa-audioconvert\n    support.* = support/libspa-support }\n'
            + 'context.modules = [\n'
            + '  { name = libpipewire-module-rt args = { } flags = [ ifexists nofail ] }\n'
            + '  { name = libpipewire-module-protocol-native }\n  { name = libpipewire-module-client-node }\n  { name = libpipewire-module-adapter }\n'
            + '  { name = libpipewire-module-filter-chain\n    args = {\n'
            + '      node.description = "Equalizer"\n      media.name = "Equalizer"\n'
            + '      filter.graph = {\n        nodes = [\n            ' + nodes + '\n        ]\n        links = [\n            ' + links + '\n        ]\n      }\n'
            + '      audio.channels = 2\n      audio.position = [ FL FR ]\n'
            + '      capture.props = { node.name = "driftwood_eq" media.class = Audio/Sink }\n'
            + '      playback.props = { node.name = "driftwood_eq.out" node.passive = true'
            + (target ? ' target.object = "' + target + '"' : '') + ' }\n'
            + '    }\n  }\n]\n'
    }
    FileView { id: confFile; path: root.conf; atomicWrites: true; onSaved: if (root.on) { proc.running = false; proc.running = true } }

    function start() {
        const d = Pipewire.defaultAudioSink
        if (d && d.name !== "driftwood_eq") target = d.name
        Quickshell.execDetached(["mkdir", "-p", Quickshell.env("HOME") + "/.cache/driftwm-shell"])
        confFile.setText(confText())
    }
    function stop() {
        const back = Pipewire.nodes.values.find(n => n.name === target)
        if (back) Pipewire.preferredDefaultAudioSink = back
        proc.running = false
    }
    onOnChanged: on ? start() : stop()
    Component.onCompleted: if (on) Qt.callLater(start)

    Process {
        id: proc
        command: ["pipewire", "-c", root.conf]
        stderr: SplitParser { onRead: l => console.warn("eq:", l) }
    }
    // once it's there, make it the default output
    onNodeChanged: if (node && on) Pipewire.preferredDefaultAudioSink = node

    // new gains while it runs: set them on the live filter (a short wait, so a drag sends a few)
    onGainsChanged: if (on) apply.restart()
    Timer {
        id: apply
        interval: 60
        onTriggered: Quickshell.execDetached(["sh", "-c",
            'id=$(pw-cli ls Node | awk \'/^[[:space:]]*id /{id=$2} /node.name = "driftwood_eq"$/{print id; exit}\' | tr -d ,); [ -n "$id" ] && pw-cli s "$id" Props "$1"',
            "sh", '{ params = [ ' + root.gains.map((g, i) => '"b' + i + ':Gain" ' + g.toFixed(1)).join(" ") + ' ] }'])
    }
}
