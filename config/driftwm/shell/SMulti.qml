import QtQuick

// several on/off choices kept as one comma list: spec.opts = [[icon, label, value]]
Row {
    id: m
    property var spec: ({})
    readonly property var list: String(Ui.cfg[spec.k] || "").split(",").filter(v => v)
    spacing: 6
    Repeater {
        model: m.spec.opts || []
        SPill {
            required property var modelData
            icon: modelData[0]; text: modelData[1]
            on: m.list.includes(modelData[2])
            onClicked: Ui.cfg[m.spec.k] = (on ? m.list.filter(v => v !== modelData[2]) : m.list.concat([modelData[2]])).join(",")
        }
    }
}
