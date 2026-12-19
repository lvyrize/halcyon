import QtQuick

// Settings → Island → Buttons: which buttons sit left and right of the clock, in what order.
SGroup {
    id: g
    function list(side) { return String(Ui.cfg[side] || "").split(",").map(k => k.trim()).filter(k => IslandBtns.all[k]) }
    function save(side, l) { Ui.cfg[side] = l.join(",") }
    function act(side, k, what) {
        const l = list(side), i = l.indexOf(k)
        if (what === "rm") l.splice(i, 1)
        else if (what === "prev" && i > 0) { l.splice(i, 1); l.splice(i - 1, 0, k) }
        else if (what === "next" && i < l.length - 1) { l.splice(i, 1); l.splice(i + 1, 0, k) }
        else if (what === "side") {
            const o = side === "leftButtons" ? "rightButtons" : "leftButtons"
            l.splice(i, 1); save(o, list(o).concat([k]))
        }
        save(side, l)
    }
    readonly property var unused: Object.keys(IslandBtns.all).filter(k => !list("leftButtons").includes(k) && !list("rightButtons").includes(k))

    Repeater {
        model: [["leftButtons", "Left", "arrow-left"], ["rightButtons", "Right", "arrow-right"]]
        Item {
            id: side
            required property var modelData
            required property int index
            width: g.width; height: Math.max(52, chips.implicitHeight + 20)
            Rectangle { visible: side.index > 0; x: 58; width: parent.width - 74; height: 1; color: Theme.c(0.06) }
            Rectangle {
                x: 14; width: 30; height: 30; radius: 10
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.c(0.065)
                Icon { anchors.centerIn: parent; name: side.modelData[2]; size: 15; opacity: 0.9 }
            }
            T { x: 58; anchors.verticalCenter: parent.verticalCenter; text: side.modelData[1] }
            Flow {
                id: chips
                anchors.right: parent.right; anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 180
                layoutDirection: Qt.RightToLeft
                spacing: 6
                SPill {
                    id: plus
                    icon: "plus"
                    visible: g.unused.length > 0
                    onClicked: SetUi.menuAt === plus ? SetUi.closeMenu()
                        : SetUi.menu(plus, g.unused.map(k => [IslandBtns.all[k].name, k]), "",
                                     k => g.save(side.modelData[0], g.list(side.modelData[0]).concat([k])))
                }
                Repeater {
                    model: g.list(side.modelData[0]).slice().reverse()
                    SPill {
                        id: chip
                        required property string modelData
                        icon: IslandBtns.all[modelData].icon
                        text: IslandBtns.all[modelData].name
                        on: SetUi.menuAt === chip
                        onClicked: SetUi.menuAt === chip ? SetUi.closeMenu()
                            : SetUi.menu(chip, [["Move left", "prev"], ["Move right", "next"],
                                                [side.index === 0 ? "To the right side" : "To the left side", "side"], ["Remove", "rm"]], "",
                                         w => g.act(side.modelData[0], chip.modelData, w))
                    }
                }
            }
        }
    }
}
