import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.core
import qs.parts
import qs.scene

// What an empty workspace shows: a low strip under the windows, the wallpaper keeps the rest.
PanelWindow {
    id: win
    required property var modelData
    screen: modelData
    WlrLayershell.namespace: "fosforo-home"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { bottom: true; left: true; right: true }
    implicitHeight: 470 * u
    color: "transparent"
    readonly property real u: Math.max(0.66, Math.min(1.5, screen.width / 1920))

    // The overview draws this layer on every workspace, so it steps aside there.
    readonly property bool want: !!Look.get("home") && Wm.empty(screen.name) && !Wm.overview && !Ui.locked
    property bool on: false
    onWantChanged: if (want) wait.restart(); else { wait.stop(); on = false; }
    Timer { id: wait; interval: 140; running: win.want; onTriggered: win.on = true }
    visible: on || strip.opacity > 0
    onOnChanged: if (on) recent.poke()
    mask: Region { regions: [Region { item: sky }, Region { item: ahead }, Region { item: work }] }

    component Label: Tx { style: Text.Outline; styleColor: Look.alpha(Look.bg, 0.6); px: Math.round(14 * win.u) }
    component Head: Label { color: Look.accent; font.family: Look.titleFont; px: Math.round(15 * win.u) }

    Item {
        id: strip
        anchors.fill: parent
        opacity: win.on ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Look.ms(win.on ? 380 : 120); easing.type: Easing.OutCubic } }
        property real rise: win.on ? 0 : 18 * win.u
        Behavior on rise { NumberAnimation { duration: Look.ms(win.on ? 480 : 120); easing.type: Easing.OutCubic } }

        Rectangle {
            anchors.fill: parent
            readonly property real a: Math.min(1, Math.max(0.78, Look.opacity * 0.98))
            gradient: Gradient {
                GradientStop { position: 0; color: Look.alpha(Look.bg, 0) }
                GradientStop { position: 0.45; color: Look.alpha(Look.bg, strip.children[0].a * 0.72) }
                GradientStop { position: 1; color: Look.alpha(Look.bg, strip.children[0].a) }
            }
        }

        // Left: the sky right now
        MouseArea {
            id: sky
            visible: Weather.enabled
            x: 52 * win.u
            anchors { bottom: parent.bottom; bottomMargin: 44 * win.u - strip.rise }
            width: skyRow.implicitWidth; height: 196 * win.u
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Ui.toggle("weather")
            Row {
                id: skyRow
                anchors.bottom: parent.bottom
                spacing: 24 * win.u
                Sky {
                    visible: Weather.ready
                    anchors.verticalCenter: parent.verticalCenter
                    kind: Weather.kind(Weather.now.code ?? 0)
                    day: Weather.now.day ?? true
                    px: 12 * win.u
                    south: (Weather.place.lat ?? 0) < 0
                    lively: Look.lively && Ui.panel === "" && !Ui.saver
                    mono: Look.font
                    bg: Look.bg; ink: Look.text; accent: Look.accent; accent2: Look.accent2; spark: Look.warn
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 9 * win.u
                    Digits { visible: Weather.ready; value: Weather.ready ? Weather.deg(Weather.now.temp) : ""; cell: 15 * win.u }
                    Item { width: 1; height: 2 * win.u }
                    Head {
                        text: Weather.ready ? Weather.label(Weather.now.code, Weather.now.day)
                            : Weather.busy ? "looking at the sky…"
                            : "no weather yet"
                        px: Math.round(19 * win.u)
                    }
                    Label {
                        visible: Weather.ready
                        text: "feels " + Weather.deg(Weather.now.feels) + " ── wind " + Math.round(Weather.now.wind) + " km/h ── humidity "
                            + Weather.now.humidity + "%"
                    }
                    Label {
                        text: !Weather.ready
                            ? "click to set a city"
                            : Weather.where + (Weather.age > 7200 ? " ── " + Math.floor(Weather.age / 3600) + " h old" : "")
                        color: sky.containsMouse ? Look.accent : Look.dim
                    }
                }
            }
        }

        // Middle: what comes next
        Item {
            id: ahead
            visible: Weather.ready && Weather.hours.length > 1
            anchors {
                horizontalCenter: parent.horizontalCenter
                horizontalCenterOffset: 70 * win.u
                bottom: parent.bottom
                bottomMargin: 44 * win.u - strip.rise
            }
            width: 420 * win.u; height: 196 * win.u
            readonly property var hrs: Weather.hours
            readonly property real lo: Math.min(...hrs.map(h => h.temp))
            readonly property real hi: Math.max(...hrs.map(h => h.temp))
            readonly property var at: hrs[pick.at] ?? null
            Column {
                anchors.bottom: parent.bottom
                spacing: 9 * win.u
                Head {
                    text: ahead.at ? ahead.at.h + "h ── " + Weather.deg(ahead.at.temp) + " ── rain " + ahead.at.rain + "%" : Weather.rain
                }
                Row {
                    id: chart
                    readonly property real step: ahead.width / 24
                    Repeater {
                        model: 24
                        Column {
                            id: col
                            required property int index
                            readonly property var hour: ahead.hrs[index] ?? null
                            readonly property int level: hour
                                ? 1 + Math.round((hour.temp - ahead.lo) / Math.max(1, ahead.hi - ahead.lo) * 5)
                                : 0
                            readonly property bool here: pick.at === index
                            width: chart.step
                            spacing: 2 * win.u
                            Repeater {
                                model: 6
                                Rectangle {
                                    required property int index
                                    readonly property bool lit: 6 - index <= col.level
                                    width: chart.step - 4 * win.u; height: 8 * win.u; radius: 1.5
                                    color: lit ? (col.here ? Look.text : Look.accent) : Look.alpha(Look.text, 0.09)
                                    opacity: lit && index > 6 - col.level ? 0.62 : 1
                                }
                            }
                            Item { width: 1; height: 1 }
                            Rectangle {
                                width: chart.step - 4 * win.u
                                height: 4 * win.u
                                radius: 1.5
                                color: Look.accent2
                                opacity: 0.1 + 0.9 * (col.hour?.rain ?? 0) / 100
                            }
                            Label {
                                text: col.index % 4 === 0 && col.hour ? col.hour.h + "h" : " "
                                color: Look.dim
                                px: Math.round(12 * win.u)
                                width: 1
                            }
                        }
                    }
                    Item {
                        width: 1; height: 1
                        component Mark: Label { x: 6 * win.u; color: Look.dim; px: Math.round(12 * win.u) }
                        Mark { text: "temp"; y: 29 * win.u - height / 2 }
                        Mark { text: "rain"; y: 65 * win.u - height / 2 }
                    }
                }
                Row {
                    Repeater {
                        model: Weather.days.slice(1, 4)
                        Row {
                            required property var modelData
                            width: 140 * win.u
                            spacing: 7 * win.u
                            Label { text: Qt.locale("en_US").toString(new Date(modelData.date + "T12:00"), "ddd"); color: Look.dim }
                            Label { text: Weather.icon(modelData.code, true); color: Look.accent2 }
                            Label { text: Weather.deg(modelData.min) + " " + Weather.deg(modelData.max) }
                        }
                    }
                }
            }
            MouseArea {
                id: pick
                property int at: -1
                anchors.fill: parent
                hoverEnabled: true
                onPositionChanged: m => at = Math.min(ahead.hrs.length - 1, Math.floor(m.x / chart.step))
                onExited: at = -1
            }
        }

        // Right: pick up where you left off
        Item {
            id: work
            anchors { right: parent.right; rightMargin: 52 * win.u; bottom: parent.bottom; bottomMargin: 44 * win.u - strip.rise }
            width: 430 * win.u; height: 196 * win.u
            Column {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                spacing: 6 * win.u
                Head { visible: recent.repos.length > 0; text: work.hint || "recent projects" }
                Repeater {
                    model: recent.repos.slice(0, 4)
                    MouseArea {
                        id: repo
                        required property var modelData
                        width: parent.width; height: 25 * win.u
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onContainsMouseChanged: work.hint = containsMouse ? "click terminal ── right click code" : ""
                        onClicked: m => Wm.launch(m.button === Qt.RightButton
                            ? ["code", modelData.path]
                            : ["fosforo-term", "--directory", modelData.path])
                        Label {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width * 0.56
                            elide: Text.ElideRight
                            text: (repo.containsMouse ? "▸ " : "  ") + repo.modelData.name
                            color: repo.containsMouse ? Look.accent : Look.text
                        }
                        Label {
                            anchors.verticalCenter: parent.verticalCenter
                            x: parent.width * 0.57
                            width: parent.width * 0.25
                            elide: Text.ElideRight
                            text: repo.modelData.branch + (repo.modelData.dirty ? " +" + repo.modelData.dirty : "")
                            color: repo.modelData.dirty ? Look.warn : Look.dim
                        }
                        Label {
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                            text: recent.ago(repo.modelData.at)
                            color: Look.dim
                        }
                    }
                }
                Label {
                    visible: text !== ""
                    anchors.right: parent.right
                    color: Look.warn
                    text: {
                        const low = [];
                        if (Machine.mem > 0.9) low.push("memory " + Math.round(Machine.mem * 100) + "%");
                        if (recent.free > 0 && recent.free < 15) low.push("only " + Math.round(recent.free) + " GB free");
                        return low.join(" ── ");
                    }
                }
            }
            property string hint: ""
        }
    }

    QtObject {
        id: recent
        property var repos: []
        property real free: 0
        property real last: 0
        function poke() { if (Date.now() - last > 20000 && !scan.running) { last = Date.now(); scan.running = true; } }
        function ago(s) {
            const m = Math.max(0, Math.floor((Date.now() / 1000 - s) / 60));
            return m < 1 ? "now" : m < 60 ? m + "m ago" : m < 1440 ? Math.floor(m / 60) + "h ago" : Math.floor(m / 1440) + "d ago";
        }
    }
    Process {
        id: scan
        command: [Look.repo + "/bin/fosforo-recent", Look.get("projects_dir") ?? "~"]
        stdout: StdioCollector {
            onStreamFinished: { const r = Look.parse(text, null); if (r) { recent.repos = r.repos; recent.free = r.free; } }
        }
    }
    Timer { interval: 60000; repeat: true; running: win.on; onTriggered: recent.poke() }
}
