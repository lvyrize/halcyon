import QtQuick

// One setting: an icon, a title, a line under it, and its control on the right.
// spec: { t: type, k: key in settings.json, title, desc, icon, ... } (see settings.qml)
Item {
    id: r
    property var spec: ({})
    property bool first: false
    readonly property bool shown: !spec.when || spec.when()
    width: parent ? parent.width : 600
    height: shown ? (spec.tall || (spec.desc ? 58 : 48)) : 0
    visible: shown

    Rectangle { visible: !r.first; x: 58; width: parent.width - 74; height: 1; color: Theme.c(0.06) }
    Rectangle {
        x: 14; width: 30; height: 30; radius: 10
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.c(rowHover.hovered ? 0.11 : 0.065)
        Behavior on color { ColorAnimation { duration: Theme.dur(220) } }
        Icon { anchors.centerIn: parent; name: r.spec.icon || ""; size: 15; opacity: 0.9 }
    }
    HoverHandler { id: rowHover }
    Column {
        x: 58
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - x - ctl.width - 34
        spacing: 3
        T { width: parent.width; text: r.spec.title || "" }
        T { width: parent.width; text: r.spec.desc || ""; small: true; dim: true; visible: text !== "" }
    }
    Loader {
        id: ctl
        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        active: r.shown
        source: ({ sw: "SSwitch.qml", drop: "SDrop.qml", step: "SStep.qml", seg: "SSeg.qml", slider: "SSlider.qml",
                   field: "SField.qml", accent: "SAccent.qml", multi: "SMulti.qml", btn: "SButtons.qml", avatar: "SAvatar.qml", sound: "SSound.qml" })[r.spec.t] || ""
        onLoaded: item.spec = Qt.binding(() => r.spec)
    }
}
