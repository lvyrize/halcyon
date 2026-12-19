import QtQuick

// The time, and the date: crossfading in while hovered, always beside it, or never
// (Settings → General). Fixed width so the dock never jumps.
Item {
    id: td
    property bool hover: false
    property date now
    readonly property string mode: Ui.cfg.clockDate
    readonly property bool swap: mode === "hover" && hover
    readonly property string fmt: (Ui.clock24 ? "HH:mm" : "h:mm") + (Ui.cfg.clockSeconds ? ":ss" : "")
    width: mode === "always" ? both.implicitWidth : Math.max(tdTime.implicitWidth, tdDate.implicitWidth)
    height: 20
    Row {
        id: both
        anchors.centerIn: parent
        spacing: 8
        visible: td.mode === "always"
        T { dim: true; font.pixelSize: 13; font.weight: Font.DemiBold; text: Qt.formatDate(td.now, "ddd d MMM"); anchors.verticalCenter: parent.verticalCenter }
        T { bold: true; font.pixelSize: 15; font.features: { "tnum": 1 }; text: Qt.formatDateTime(td.now, td.fmt); anchors.verticalCenter: parent.verticalCenter }
    }
    T {
        id: tdTime
        visible: td.mode !== "always"
        anchors.centerIn: parent
        bold: true; font.pixelSize: 15; font.features: { "tnum": 1 }
        text: Qt.formatDateTime(td.now, td.fmt)
        opacity: td.swap ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.dur(320); easing.type: Easing.InOutQuad } }
    }
    T {
        id: tdDate
        visible: td.mode !== "always"
        anchors.centerIn: parent
        font.pixelSize: 13; font.weight: Font.DemiBold
        text: Qt.formatDate(td.now, "ddd d MMM")
        opacity: td.swap ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.dur(320); easing.type: Easing.InOutQuad } }
    }
}
