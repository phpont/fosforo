import Quickshell
import Quickshell.Io
import QtQuick
import qs.core
import qs.parts

Sheet {
    id: root
    implicitWidth: 620
    implicitHeight: 440
    title: "weather"
    note: Weather.busy ? "updating…" : Weather.ready ? Weather.where : "no data"
    hints: "type a city to fix the location ── ↵ pick ── esc close"
    property var found: []
    property bool searching: false
    Component.onCompleted: field.forceActiveFocus()
    readonly property var how: ({
        saved: "set by you for this network",
        last: "the last one you set",
        wifi: "found by nearby Wi-Fi",
        ip: "estimated from the internet connection"
    })
    Field {
        id: field
        width: parent.width
        hint: "wrong place? type the city…"
        onTextChanged: { root.found = []; root.searching = text.trim().length > 1; if (root.searching) type.restart(); else type.stop(); }
        onAccepted: list.run()
        onKeyed: e => list.key(e)
    }
    Timer { id: type; interval: 350; onTriggered: { find.running = false; find.query = field.text.trim(); find.running = true; } }
    Process {
        id: find
        property string query: ""
        command: [Look.repo + "/bin/fosforo-weather", "search", query]
        stdout: StdioCollector {
            onStreamFinished: if (find.query === field.text.trim()) {
                root.found = Look.parse(text, []);
                root.searching = false;
                list.reset();
            }
        }
    }
    Rows {
        id: list
        anchors { fill: parent; topMargin: 44 }
        items: field.text.trim().length > 1
            ? root.found.length ? root.found.map(c => ({
                key: c.name + c.lat + c.lon,
                icon: "󰍎",
                label: c.name,
                meta: c.region,
                act: () => { Weather.put(["here", String(c.lat), String(c.lon), c.name]); field.clear(); }
            }))
                : [{ label: root.searching ? "searching…" : "nothing found" }]
            : [{ head: "place" },
               { icon: "󰍎", label: Weather.place.name ?? "unknown", meta: root.how[Weather.place.how] ?? "", on: true },
               { icon: "󰓾", label: "Find me once", meta: "sends the Wi-Fi around you to beaconDB", act: () => Weather.put(["auto"]) },
               {
                   icon: "󰑐",
                   label: "Update now",
                   right: Weather.ready ? Math.max(0, Math.round(Weather.age / 60)) + " min ago" : "",
                   act: () => Weather.refresh()
               },
               { head: "next days" }].concat(Weather.days.map((d, i) => ({
                   key: d.date,
                   icon: Weather.icon(d.code, true),
                   label: i ? Qt.locale("en_US").toString(new Date(d.date + "T12:00"), "dddd") : "Today",
                   meta: Weather.label(d.code, true) + ", rain " + d.rain + "%",
                   right: Weather.deg(d.min) + "  " + Weather.deg(d.max)
               })))
    }
}
