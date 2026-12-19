import QtQuick

// A small extra beside the island's clock (Settings → Island → Beside the clock).
Rectangle {
    id: c
    property string key
    readonly property var info: ({
        weather: [Weather.icon, Weather.temp + "°"],
        cpu: ["cpu", Sys.cpu + "%"],
        gpu: ["gauge", Sys.gpu + "%"],
        mem: ["memory-stick", Math.round(Sys.memUsed / Sys.memTotal * 100) + "%"],
        temp: ["thermometer", Sys.cpuTemp + "°"],
        net: ["arrow-down-up", Sys.speed(Sys.rx)]
    })[key] || ["", ""]
    width: row.implicitWidth + 16; height: 20; radius: 10
    color: Theme.c(0.09)
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 5
        Icon { name: c.info[0]; size: 11; anchors.verticalCenter: parent.verticalCenter }
        Text {
            text: c.info[1]
            color: Theme.cream
            font.family: Theme.font; font.pixelSize: 12; font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
            renderType: Text.QtRendering
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
