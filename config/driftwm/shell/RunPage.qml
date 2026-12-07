import QtQuick

// The launcher inside the island: type to find an app, a window, a sum or a system action.
Column {
    id: rp
    spacing: 6
    property int sel: 0
    readonly property var results: Launcher.search(field.text)
    onResultsChanged: sel = Math.min(sel, Math.max(0, results.length - 1))
    Component.onCompleted: Qt.callLater(field.focusNow)

    SearchField {
        id: field
        placeholder: "Search apps, windows, or type a sum"
        onTextChanged: rp.sel = 0
        onMoved: d => { if (rp.results.length) rp.sel = (rp.sel + d + rp.results.length) % rp.results.length }
        onAccepted: Launcher.run(rp.results[rp.sel])
        onEscaped: Ui.panel = ""
    }
    Column {
        width: parent.width
        spacing: 2
        Repeater {
            model: rp.results
            ResultRow {
                required property var modelData
                required property int index
                title: modelData.title
                sub: modelData.sub
                icon: modelData.icon
                appIcon: modelData.appIcon
                hint: modelData.kind === "win" ? "Fly there" : modelData.kind === "calc" ? "Copy" : "Open"
                current: index === rp.sel
                onHovered: rp.sel = index
                onPicked: Launcher.run(modelData)
            }
        }
    }
    Item {
        visible: rp.results.length === 0
        width: parent.width
        height: 44
        T { anchors.centerIn: parent; dim: true; text: field.text === "" ? "Start typing" : "Nothing found" }
    }
}
