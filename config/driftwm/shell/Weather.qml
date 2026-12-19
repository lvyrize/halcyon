pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// wttr.in: your city or found by IP, in °C or °F, every so many minutes (Settings → Weather)
Singleton {
    id: root
    property string temp: "--"
    property string feels: "--"
    property string desc: ""
    property string low: "--"
    property string high: "--"
    property string icon: "cloud"
    property string next: ""

    function iconFor(code, hour) {
        const c = +code, night = hour < 6 || hour >= 18
        if (c === 113) return night ? "moon" : "sun"
        if (c === 116) return night ? "cloud" : "cloud-sun"
        if ([143, 248, 260].includes(c)) return "cloud-fog"
        if ([200, 386, 389, 392, 395].includes(c)) return "cloud-lightning"
        if ([179, 182, 185, 227, 230, 317, 320, 323, 326, 329, 332, 335, 338, 350, 362, 365, 368, 371, 374, 377].includes(c)) return "cloud-snow"
        if ([176, 263, 266, 281, 284, 293, 296, 353].includes(c)) return "cloud-drizzle"
        if (c >= 299) return "cloud-rain"
        return "cloud"
    }
    function parse(text) {
        let j; try { j = JSON.parse(text) } catch (e) { return }
        const cc = j.current_condition[0], d = j.weather
        const f = Ui.cfg.weatherUnit === "imperial", u = f ? "F" : "C"
        temp = String(Math.round(+cc["temp_" + u])); feels = String(Math.round(+cc["FeelsLike" + u]))
        desc = cc.weatherDesc[0].value.trim()
        low = String(Math.round(+d[0]["mintemp" + u])); high = String(Math.round(+d[0]["maxtemp" + u]))
        icon = iconFor(cc.weatherCode, new Date().getHours())
        next = d.slice(1, 3).map(w => Qt.formatDate(new Date(w.date + "T12:00"), "ddd") + " " + Math.round(+w["avgtemp" + u]) + "°").join(" · ")
    }

    Process {
        id: p
        command: ["curl", "-sf", "--max-time", "15", "https://wttr.in/" + encodeURIComponent(Ui.cfg.weatherCity.trim().replace(/ /g, "+")).replace(/%2B/g, "+") + "?format=j1"]
        stdout: StdioCollector { onStreamFinished: root.parse(text) }
    }
    Timer { id: every; interval: Math.max(10, Ui.cfg.weatherEvery) * 60000; running: true; repeat: true; triggeredOnStart: true; onTriggered: p.running = true }
    // a new city or unit: fetch again soon (not on every key typed)
    readonly property string where: Ui.cfg.weatherCity + Ui.cfg.weatherUnit
    onWhereChanged: again.restart()
    Timer { id: again; interval: 1500; onTriggered: { p.running = false; p.running = true } }
}
