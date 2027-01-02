pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import QtQuick
import "../scene/sky.js" as Sky

// Reads what bin/fosforo-weather leaves on disk and decides when to run it again.
Singleton {
    id: root
    readonly property bool enabled: Look.get("weather") ?? true
    property var data: ({})
    property real clock: Date.now()
    property real tried: 0
    readonly property bool ready: enabled && data.now !== undefined
    readonly property bool busy: job.running
    readonly property var now: data.now ?? ({})
    readonly property var place: data.place ?? ({})
    readonly property var days: data.days ?? []
    // The file may be a few hours old when offline.
    readonly property var hours: {
        const skip = Math.max(0, Math.floor(clock / 3600000) - Math.floor((data.at ?? 0) * 1000 / 3600000));
        return (data.hours ?? []).slice(skip);
    }
    readonly property real age: clock / 1000 - (data.at ?? 0)
    readonly property string where: (place.how === "ip" ? "~ " : "") + (place.name ?? "")

    function deg(v) { return Math.round(v) + "°"; }
    function kind(c) { return Sky.kind(c); }
    function label(c, day) { return Sky.label(c, day); }
    function icon(c, day) {
        return ({ clear: day ? "󰖙" : "󰖔", partly: day ? "󰖕" : "󰼱", cloudy: "󰖐", fog: "󰖑", storm: "󰙾", snow: "󰖘", rain: "󰖗" })[kind(c)];
    }
    readonly property string rain: {
        const i = hours.findIndex(h => h.rain >= 50);
        return !hours.length ? "" : i < 0 ? "no rain in sight" : i === 0 ? "rain likely now" : "rain likely around " + hours[i].h + "h";
    }

    function refresh() {
        if (enabled && !job.running && (place.name || Look.get("locate"))) {
            tried = Date.now();
            job.command = [Look.repo + "/bin/fosforo-weather"];
            job.running = true;
        }
    }
    function put(args) {
        if (!job.running) { tried = Date.now(); job.command = [Look.repo + "/bin/fosforo-weather"].concat(args); job.running = true; }
    }
    Process { id: job }
    FileView {
        path: Look.state + "/weather.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { root.data = Look.parse(text(), root.data); root.clock = Date.now(); }
    }
    // Wall clock, so waking up from sleep counts as time passed.
    Timer {
        interval: 60000
        running: root.enabled
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            root.clock = Date.now();
            if (root.age > 1200 && root.clock - root.tried > 240000) soon.restart();
        }
    }
    Timer { id: soon; interval: 4000; onTriggered: root.refresh() }
    readonly property string net: Networking.devices.values.flatMap(d => d.networks?.values ?? []).find(n => n.connected)?.name ?? ""
    onNetChanged: if (net && enabled) soon.restart()
}
