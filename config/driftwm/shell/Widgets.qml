import QtQuick
import Quickshell

// Settings → Widgets: cards on the desktop, under every window, stacked in one corner. Each is
// its own window (WidgetWin), so the compositor can frost behind exactly that card.
Scope {
    id: ws
    property var screen
    readonly property var list: String(Ui.cfg.widgets || "").split(",").filter(k => k)
    property var heights: ({})
    function offsetOf(i) {
        let y = 0
        for (let j = 0; j < i; j++) { const h = heights[list[j]] || 0; if (h > 1) y += h + 12 }
        return y
    }
    Variants {
        model: ws.list
        WidgetWin {
            required property string modelData
            screen: ws.screen
            kind: modelData
            offset: ws.offsetOf(ws.list.indexOf(modelData))
            onSized: h => { const m = Object.assign({}, ws.heights); m[modelData] = visible ? h : 0; ws.heights = m }
            onVisibleChanged: sized(visible ? implicitHeight : 0)
        }
    }
}
