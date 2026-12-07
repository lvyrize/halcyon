import QtQuick

// The search pill at the top of the launcher and the clipboard.
Rectangle {
    id: f
    property alias text: input.text
    property string placeholder: ""
    property string icon: "search"
    signal accepted()
    signal moved(int d)
    signal escaped()
    function focusNow() { input.forceActiveFocus() }

    width: parent ? parent.width : 0
    height: 40
    radius: 14
    color: Theme.c(0.07)

    Icon { x: 14; name: f.icon; size: 15; opacity: 0.7; anchors.verticalCenter: parent.verticalCenter }
    TextInput {
        id: input
        x: 40
        width: parent.width - 52
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.cream
        selectionColor: Theme.accent
        selectedTextColor: Theme.accentText
        font.family: Theme.font
        font.pixelSize: 14
        font.weight: Font.Medium
        renderType: Text.QtRendering
        clip: true
        focus: true
        Keys.onUpPressed: f.moved(-1)
        Keys.onDownPressed: f.moved(1)
        Keys.onTabPressed: f.moved(1)
        Keys.onBacktabPressed: f.moved(-1)
        Keys.onReturnPressed: f.accepted()
        Keys.onEnterPressed: f.accepted()
        Keys.onEscapePressed: f.escaped()
        T {
            visible: input.text === ""
            text: f.placeholder
            font.pixelSize: 14
            opacity: 0.4
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
