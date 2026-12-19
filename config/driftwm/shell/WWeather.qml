import QtQuick

WCard {
    Item {
        width: parent.width; height: 74
        Column {
            spacing: 4
            T { text: Weather.temp + "°"; bold: true; font.pixelSize: 40 }
            T { text: Weather.desc; dim: true }
        }
        Column {
            anchors.right: parent.right
            spacing: 10
            Icon { anchors.right: parent.right; name: Weather.icon; size: 30 }
            T { anchors.right: parent.right; text: Weather.low + "° / " + Weather.high + "°"; dim: true; small: true }
        }
    }
}
