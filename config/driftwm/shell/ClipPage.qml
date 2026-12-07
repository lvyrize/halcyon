import QtQuick
import Quickshell
import Quickshell.Io

// Clipboard history (cliphist): type to filter, Enter or click copies it again,
// right-click forgets one entry.
Column {
    id: cp
    spacing: 6
    property var all: []          // { id, line, text, img }
    property int sel: 0
    property int ver: 0           // bumps when thumbnails are ready
    readonly property string thumbDir: Quickshell.env("HOME") + "/.cache/driftwm-shell/clip/"
    readonly property var shown: {
        const q = field.text.trim().toLowerCase()
        const l = q === "" ? all : all.filter(e => !e.img && e.text.toLowerCase().includes(q))
        return l.slice(0, 60)
    }
    onShownChanged: sel = Math.min(sel, Math.max(0, shown.length - 1))
    Component.onCompleted: { list.running = true; Qt.callLater(field.focusNow) }

    function pick(e) {
        if (!e) return
        Quickshell.execDetached(["sh", "-c", 'cliphist decode "$1" | wl-copy', "sh", e.id])
        Ui.panel = ""
    }
    function forget(e) {
        Quickshell.execDetached(["sh", "-c", 'printf "%s\\n" "$1" | cliphist delete', "sh", e.line])
        all = all.filter(x => x.id !== e.id)
    }

    Process {
        id: list
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = []
                for (const line of text.split("\n")) {
                    const t = line.indexOf("\t")
                    if (t < 0) continue
                    const body = line.slice(t + 1)
                    const m = body.match(/^\[\[ binary data .* (png|jpe?g|webp|bmp|gif) (\d+)x(\d+) \]\]$/)
                    out.push({ id: line.slice(0, t), line: line, text: m ? "Picture · " + m[2] + "×" + m[3] : body, img: !!m })
                }
                cp.all = out
                const ids = out.filter(e => e.img).slice(0, 20).map(e => e.id)
                if (ids.length) { thumbs.command = [Quickshell.shellDir + "/bin/clip-thumbs.sh"].concat(ids); thumbs.running = true }
            }
        }
    }
    Process { id: thumbs; onExited: cp.ver++ }

    SearchField {
        id: field
        icon: "clipboard"
        placeholder: "Search the clipboard"
        onTextChanged: cp.sel = 0
        onMoved: d => {
            if (!cp.shown.length) return
            cp.sel = (cp.sel + d + cp.shown.length) % cp.shown.length
            lv.positionViewAtIndex(cp.sel, ListView.Contain)
        }
        onAccepted: cp.pick(cp.shown[cp.sel])
        onEscaped: Ui.panel = ""
    }
    ListView {
        id: lv
        visible: cp.shown.length > 0
        width: parent.width
        height: Math.min(contentHeight, 360)
        spacing: 2
        clip: true
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        model: cp.shown
        delegate: ResultRow {
            required property var modelData
            required property int index
            width: lv.width
            title: modelData.img ? modelData.text : modelData.text.replace(/\s+/g, " ")
            icon: "type"
            image: modelData.img ? "file://" + cp.thumbDir + modelData.id + ".png?" + cp.ver : ""
            hint: "Copy"
            current: index === cp.sel
            onHovered: cp.sel = index
            onPicked: cp.pick(modelData)
            onRightClicked: cp.forget(modelData)
        }
    }
    Item {
        visible: cp.shown.length === 0
        width: parent.width
        height: 64
        Column {
            anchors.centerIn: parent
            spacing: 6
            Icon { name: "clipboard"; size: 18; opacity: 0.4; anchors.horizontalCenter: parent.horizontalCenter }
            T { dim: true; text: list.running ? "Loading…" : field.text !== "" ? "Nothing found" : "Nothing copied yet"; anchors.horizontalCenter: parent.horizontalCenter }
        }
    }
    T {
        visible: cp.shown.length > 0
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        small: true
        dim: true
        opacity: 0.4
        text: "Enter copies · right-click forgets"
    }
}
