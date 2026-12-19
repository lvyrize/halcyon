import QtQuick

// a dropdown: shows the choice, opens a menu of options [[label, value]]
SPill {
    id: d
    property var spec: ({})
    readonly property var opts: spec.opts ? (typeof spec.opts === "function" ? spec.opts() : spec.opts) : []
    readonly property var value: spec.get ? spec.get() : Ui.cfg[spec.k]
    readonly property var cur: opts.find(o => o[1] === value)
    width: spec.w || 190
    text: ""
    T {
        x: 16; width: parent.width - 44
        anchors.verticalCenter: parent.verticalCenter
        text: d.cur ? d.cur[0] : String(d.value || "").replace(/\.desktop$/, "")
    }
    Icon {
        anchors.right: parent.right; anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        name: "chevron-right"; size: 13; rotation: SetUi.menuAt === d ? -90 : 90
        Behavior on rotation { NumberAnimation { duration: Theme.dur(220) } }
    }
    onClicked: SetUi.menuAt === d ? SetUi.closeMenu()
                                  : SetUi.menu(d, opts, value, v => { if (spec.set) spec.set(v); else Ui.cfg[spec.k] = v }, spec.fonts)
}
