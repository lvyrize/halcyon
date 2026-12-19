import QtQuick
import QtQuick.Effects
import Quickshell

// What the lock screen shows: the wallpaper dimmed, a big clock, and the password pill.
Rectangle {
    id: face
    property string wall: ""
    property bool busy: false
    property string err: ""
    property string playing: ""
    signal submit(string pw)
    function clear() { input.text = "" }

    color: Theme.ink
    Component.onCompleted: input.forceActiveFocus()

    Image {
        anchors.fill: parent
        source: face.wall !== "" ? "file://" + face.wall : ""
        sourceSize: Qt.size(face.width, face.height)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.dur(600); easing.type: Easing.InOutQuad } }
        layer.enabled: true
        layer.effect: MultiEffect { blurEnabled: true; blur: 1; blurMax: 48; saturation: 0.2 }
    }
    Rectangle { anchors.fill: parent; color: Theme.k(0.4) }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.24
        spacing: 4
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(clock.date, Ui.clock24 ? "HH:mm" : "h:mm")
            color: Theme.cream
            font.family: Theme.font
            font.pixelSize: 128
            font.weight: Font.Bold
            font.features: { "tnum": 1 }
            renderType: Text.QtRendering
        }
        T {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(clock.date, "dddd, d MMMM")
            font.pixelSize: 18
            dim: true
        }
    }

    // your picture (Settings → General → Profile picture), over the password
    Rectangle {
        visible: Ui.cfg.avatar !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        y: pill.y - height - 26
        width: 96; height: 96; radius: 48
        color: Theme.ink
        border.width: 2; border.color: Theme.c(0.18)
        RoundImage { anchors.fill: parent; anchors.margins: 3; radius: width / 2; source: Ui.cfg.avatar ? "file://" + Ui.cfg.avatar : "" }
    }

    // the password pill, a black capsule like the dock
    Rectangle {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.7
        width: 320
        height: 50
        radius: 25
        color: Theme.glass
        border.width: 1
        border.color: face.err !== "" ? Theme.accent : Theme.edge
        Behavior on border.color { ColorAnimation { duration: Theme.dur(300) } }

        Icon { x: 20; name: "lock"; size: 16; opacity: 0.7; anchors.verticalCenter: parent.verticalCenter }
        T {
            visible: input.text === ""
            anchors.centerIn: parent
            text: face.err !== "" ? face.err : face.busy ? "Checking…" : "Password"
            font.pixelSize: 14
            opacity: face.err !== "" ? 0.9 : 0.45
        }
        Row {
            anchors.centerIn: parent
            spacing: 7
            opacity: face.busy ? 0.4 : 1
            Behavior on opacity { NumberAnimation { duration: Theme.dur(400); easing.type: Easing.InOutQuad } }
            Repeater {
                model: Math.min(input.text.length, 20)
                Rectangle {
                    width: 8; height: 8; radius: 4
                    color: Theme.cream
                    opacity: 0
                    Component.onCompleted: opacity = 1
                    Behavior on opacity { NumberAnimation { duration: Theme.dur(200); easing.type: Easing.OutCubic } }
                }
            }
        }
        TextInput {
            id: input
            anchors.fill: parent
            opacity: 0
            echoMode: TextInput.Password
            focus: true
            enabled: !face.busy
            onTextChanged: if (text !== "") face.err = ""
            Keys.onReturnPressed: if (text !== "") face.submit(text)
            Keys.onEnterPressed: if (text !== "") face.submit(text)
            Keys.onEscapePressed: text = ""
        }
        MouseArea { anchors.fill: parent; onClicked: input.forceActiveFocus() }
    }

    T {
        visible: face.playing !== "" && Ui.cfg.lockMusic
        anchors.horizontalCenter: parent.horizontalCenter
        y: pill.y + pill.height + 18
        width: Math.min(implicitWidth, 420)
        text: face.playing
        small: true
        dim: true
    }
}
