import QtQuick
import Quickshell

WCard {
    id: c
    SystemClock { id: clk; precision: SystemClock.Hours }
    readonly property var now: clk.date
    readonly property int first: (new Date(now.getFullYear(), now.getMonth(), 1).getDay() + 6) % 7    // Monday first
    readonly property int days: new Date(now.getFullYear(), now.getMonth() + 1, 0).getDate()
    Column {
        spacing: 10
        T { text: Qt.formatDate(c.now, "MMMM yyyy"); bold: true }
        Grid {
            columns: 7
            spacing: 2
            Repeater {
                model: ["M", "T", "W", "T", "F", "S", "S"]
                T { required property string modelData; width: 30; height: 20; text: modelData; dim: true; small: true; horizontalAlignment: Text.AlignHCenter }
            }
            Repeater {
                model: c.first + c.days
                Rectangle {
                    required property int index
                    readonly property int day: index - c.first + 1
                    readonly property bool today: day === c.now.getDate()
                    width: 30; height: 26; radius: 9
                    color: today ? Theme.accent : "transparent"
                    T {
                        anchors.centerIn: parent
                        visible: parent.day > 0
                        text: parent.day
                        small: true
                        color: parent.today ? Theme.accentText : Theme.cream
                    }
                }
            }
        }
    }
}
