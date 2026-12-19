import QtQuick
import Quickshell

WCard {
    SystemClock { id: clk; precision: SystemClock.Minutes }
    Column {
        spacing: 2
        T { text: Qt.formatTime(clk.date, Ui.clock24 ? "HH:mm" : "h:mm"); bold: true; font.pixelSize: 54 }
        T { text: Qt.formatDate(clk.date, "dddd, d MMMM"); dim: true }
    }
}
