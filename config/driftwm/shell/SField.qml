import QtQuick

// a text box that saves when you press Enter or leave it
Rectangle {
    id: f
    property var spec: ({})
    readonly property string value: String((spec.get ? spec.get() : Ui.cfg[spec.k]) || "")
    function save() { if (input.text !== value) { if (spec.set) spec.set(input.text); else Ui.cfg[spec.k] = input.text } }
    width: spec.w || 220; height: 32; radius: 16
    color: Theme.c(0.055); border.width: 1
    border.color: input.activeFocus ? Theme.c(0.35) : Theme.c(0.10)
    Behavior on border.color { ColorAnimation { duration: Theme.dur(200) } }
    TextInput {
        id: input
        x: 14; width: parent.width - 28
        anchors.verticalCenter: parent.verticalCenter
        text: f.value
        color: Theme.cream
        selectionColor: Theme.c(0.3)
        font.family: Theme.font; font.pixelSize: 13
        clip: true
        onEditingFinished: f.save()
        Keys.onEscapePressed: { text = f.value; focus = false }
        T { visible: !input.text && !input.activeFocus; text: f.spec.ph || ""; dim: true; anchors.verticalCenter: parent.verticalCenter }
    }
}
