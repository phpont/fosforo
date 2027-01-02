import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import Quickshell.Networking
import Quickshell.Bluetooth
import QtQuick
import qs.core
import qs.parts

Sheet {
    id: root
    implicitWidth: 900
    implicitHeight: 520
    title: "dashboard"
    hints: "w wifi ── b bluetooth ── a audio ── n notifications ── s settings ── esc close"
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    property int month: 0
    readonly property string timeLeft: {
        const b = UPower.displayDevice, s = (UPower.onBattery ? b?.timeToEmpty : b?.timeToFull) ?? 0;
        return s > 0 ? " " + Math.floor(s / 3600) + "h" + String(Math.floor(s / 60) % 60).padStart(2, "0") : "";
    }
    Component.onCompleted: { Machine.watchers++; forceActiveFocus(); }
    Component.onDestruction: Machine.watchers--
    Keys.onPressed: e => {
        const go = { w: "wifi", b: "bluetooth", a: "audio", n: "notifications", s: "settings", p: "power" }[e.text];
        if (go) Ui.open(go);
        else if (e.key === Qt.Key_Right) month++;
        else if (e.key === Qt.Key_Left) month--;
        else if (e.key === Qt.Key_Space && player) player.togglePlaying();
        else return;
        e.accepted = true;
    }
    Timer {
        id: dimmer
        interval: 50
        onTriggered: Quickshell.execDetached(["brightnessctl", "-q", "set", Math.max(1, Math.round(Machine.brightness * 100)) + "%"])
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    component Box: Frame { glass: false; draw: true; tone: Look.line; titleTone: Look.accent2; pad: 16 }
    component Toggle: Rectangle {
        id: tg
        property string icon
        property string label
        property bool on
        signal hit
        signal more
        width: 118; height: 40; radius: 8
        color: on ? Look.accent : h.containsMouse ? Look.alpha(Look.accent, 0.16) : Look.alpha(Look.raised, 0.7)
        Behavior on color { ColorAnimation { duration: Look.ms(160) } }
        Row {
            anchors.centerIn: parent
            spacing: 8
            Tx { text: tg.icon; color: tg.on ? Look.onAccent : Look.dim; px: Look.size + 2 }
            Tx { text: tg.label; color: tg.on ? Look.onAccent : Look.text; px: Look.size - 2 }
        }
        MouseArea {
            id: h
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: m => { if (m.button === Qt.RightButton) tg.more(); else tg.hit(); }
        }
    }
    Row {
        anchors.fill: parent
        spacing: 12
        Column {
            width: 420
            spacing: 12
            Box {
                width: parent.width; height: 172
                tone: Look.accent
                Row {
                    anchors.centerIn: parent
                    spacing: 26
                    Planet { anchors.verticalCenter: parent.verticalCenter }
                    Digits { value: Qt.formatDateTime(clock.date, "HH:mm"); cell: 10.5; anchors.verticalCenter: parent.verticalCenter }
                }
            }
            Box {
                width: parent.width; height: 148
                title: "machine"
                Column {
                    anchors.centerIn: parent
                    spacing: 9
                    component Line: Row {
                        property string name; property real v; property string t; property color c: Look.accent
                        spacing: 12
                        Tx { text: parent.name; width: 62; color: Look.dim; px: Look.size - 1 }
                        Gauge { value: parent.v; live: false; tone: parent.c; anchors.verticalCenter: parent.verticalCenter }
                        Tx { text: parent.t; width: 84; px: Look.size - 1 }
                    }
                    Line {
                        name: "cpu"
                        v: Machine.cpu
                        t: Math.round(Machine.cpu * 100) + "%"
                        c: Machine.cpu > 0.85 ? Look.alert : Look.accent
                    }
                    Line {
                        name: "memory"
                        v: Machine.mem
                        t: Machine.memGb.toFixed(1) + " GB"
                        c: Machine.mem > 0.9 ? Look.alert : Look.accent2
                    }
                    Line {
                        name: "temp"
                        v: Machine.temp / 100
                        t: Math.round(Machine.temp) + " °C"
                        c: Machine.temp > 85 ? Look.alert : Look.accent3
                    }
                    Line {
                        name: "battery"
                        v: UPower.displayDevice?.percentage ?? 0
                        t: Math.round((UPower.displayDevice?.percentage ?? 0) * 100) + "%" + root.timeLeft
                        c: Look.ok
                    }
                }
            }
            Box {
                width: parent.width; height: 118
                title: "playing"
                Tx { visible: !root.player; anchors.centerIn: parent; text: "silence"; color: Look.dim }
                Row {
                    visible: !!root.player
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 14
                    Image {
                        source: root.player?.trackArtUrl ?? ""
                        visible: status === Image.Ready
                        width: 68
                        height: 68
                        sourceSize: Qt.size(136, 136)
                        fillMode: Image.PreserveAspectCrop
                    }
                    Column {
                        spacing: 5
                        Tx { text: root.player?.trackTitle ?? ""; width: 270; elide: Text.ElideRight; color: Look.accent }
                        Tx { text: root.player?.trackArtist ?? ""; width: 270; elide: Text.ElideRight; color: Look.dim; px: Look.size - 1 }
                        Row {
                            spacing: 18
                            Repeater {
                                model: [
                                    ["󰒮", () => root.player.previous()],
                                    [root.player?.isPlaying ? "󰏤" : "󰐊", () => root.player.togglePlaying()],
                                    ["󰒭", () => root.player.next()]
                                ]
                                Tx {
                                    required property var modelData
                                    text: modelData[0]
                                    px: 20
                                    color: mh.containsMouse ? Look.accent : Look.text
                                    MouseArea { id: mh; anchors.fill: parent; hoverEnabled: true; onClicked: parent.modelData[1]() }
                                }
                            }
                        }
                    }
                }
            }
        }
        Column {
            width: parent.width - 432
            spacing: 12
            Box {
                width: parent.width; height: 268
                readonly property var first: new Date(clock.date.getFullYear(), clock.date.getMonth() + root.month, 1)
                id: cal
                title: Qt.locale("en_US").toString(first, "MMMM yyyy")
                note: "← →"
                Grid {
                    anchors.centerIn: parent
                    columns: 7
                    Repeater {
                        model: ["S", "M", "T", "W", "T", "F", "S"]
                        Tx {
                            required property string modelData
                            text: modelData
                            width: 50
                            height: 26
                            horizontalAlignment: Text.AlignHCenter
                            color: Look.dim
                            px: Look.size - 2
                        }
                    }
                    Repeater {
                        model: 42
                        Rectangle {
                            required property int index
                            readonly property date d: new Date(
                                cal.first.getFullYear(),
                                cal.first.getMonth(),
                                index - cal.first.getDay() + 1
                            )
                            readonly property bool now: d.toDateString() === clock.date.toDateString()
                            readonly property bool inside: d.getMonth() === cal.first.getMonth()
                            width: 50; height: 31; radius: 6
                            color: now ? Look.accent : "transparent"
                            Tx {
                                anchors.centerIn: parent
                                text: parent.d.getDate()
                                color: parent.now ? Look.onAccent : Look.text
                                opacity: parent.inside ? 1 : 0.28
                                font.bold: parent.now
                                px: Look.size - 1
                            }
                        }
                    }
                }
            }
            Grid {
                columns: 3
                spacing: 10
                anchors.horizontalCenter: parent.horizontalCenter
                Toggle {
                    icon: "󰤨"
                    label: "wi-fi"
                    on: Networking.wifiEnabled
                    onHit: Networking.wifiEnabled = !Networking.wifiEnabled
                    onMore: Ui.open("wifi")
                }
                Toggle {
                    icon: "󰂯"
                    label: "bluetooth"
                    on: Bluetooth.defaultAdapter?.enabled ?? false
                    onHit: { const a = Bluetooth.defaultAdapter; if (a) a.enabled = !a.enabled; }
                    onMore: Ui.open("bluetooth")
                }
                Toggle { icon: "󰂛"; label: "silence"; on: Alerts.dnd; onHit: Alerts.dnd = !Alerts.dnd }
                Toggle { icon: "󰅶"; label: "awake"; on: Ui.caffeine; onHit: Ui.caffeine = !Ui.caffeine }
                Toggle { icon: "󰋩"; label: "wallpaper ▸"; on: false; onHit: Ui.open("wallpaper") }
                Toggle { icon: "󰒓"; label: "settings ▸"; on: false; onHit: Ui.open("settings") }
            }
            Box {
                width: parent.width; height: 78
                Column {
                    anchors.centerIn: parent
                    spacing: 6
                    Row {
                        spacing: 12
                        Tx { text: "󰕾"; color: Look.accent; width: 20 }
                        Gauge {
                            cells: 28
                            value: Sound.muted ? 0 : Sound.volume
                            onNudged: d => Sound.step(d * 0.05)
                            onMoved: v => { if (Sound.sink?.audio) { Sound.sink.audio.muted = false; Sound.sink.audio.volume = v; } }
                        }
                        Tx { text: Sound.muted ? "muted" : Math.round(Sound.volume * 100) + "%"; width: 46; px: Look.size - 1 }
                    }
                    Row {
                        visible: Machine.brightness >= 0
                        spacing: 12
                        Tx { text: "󰃠"; color: Look.accent2; width: 20 }
                        Gauge {
                            cells: 28
                            tone: Look.accent2
                            value: Machine.brightness
                            onNudged: d => moved(Math.max(0, Math.min(1, value + d * 0.05)))
                            onMoved: v => { Machine.brightness = v; if (!dimmer.running) dimmer.start(); }
                        }
                        Tx { text: Math.round(Machine.brightness * 100) + "%"; width: 46; px: Look.size - 1 }
                    }
                }
            }
        }
    }
}
