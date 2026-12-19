import QtQuick

// One item inside a side capsule: icon + text. Cream fill when its panel is open.
Rectangle {
    id: p
    property string icon: ""
    property string text: ""
    property bool on: false
    property bool bold: false
    property real fade: 1
    property bool clickable: true
    readonly property bool inv: on
    default property alias extra: row.data
    signal clicked()
    signal rightClicked()
    signal scrolled(int dy)

    implicitWidth: row.implicitWidth + (text !== "" ? 18 : 14)
    implicitHeight: 24
    radius: 12
    color: on ? Theme.accent : (clickable && ma.containsMouse) ? Theme.c(0.12) : Theme.c(0)
    Behavior on color { ColorAnimation { duration: Theme.dur(260); easing.type: Easing.OutCubic } }
    Behavior on implicitWidth { NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutCubic } }

    MouseArea {
        id: ma
        anchors.fill: parent
        enabled: p.clickable
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: m => m.button === Qt.RightButton ? p.rightClicked() : p.clicked()
        onWheel: w => p.scrolled(w.angleDelta.y)
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Icon {
            visible: p.icon !== ""
            name: p.icon
            dark: p.inv
            size: 14
            opacity: p.fade
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            visible: p.text !== ""
            text: p.text
            anchors.verticalCenter: parent.verticalCenter
            color: p.inv ? Theme.accentText : Theme.cream
            opacity: p.fade
            font.family: Theme.font
            font.pixelSize: 13
            font.weight: p.bold ? Font.Bold : Font.DemiBold
            font.features: { "tnum": 1 }
            renderType: Text.QtRendering
            Behavior on color { ColorAnimation { duration: Theme.dur(260) } }
        }
    }
}
