import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import Quickshell.Networking
import Quickshell.Bluetooth
import QtQuick
import qs.core
import qs.parts

PanelWindow {
    id: bar
    required property var modelData
    screen: modelData
    WlrLayershell.namespace: "fosforo-bar"
    WlrLayershell.layer: WlrLayer.Top
    anchors { top: true; left: true; right: true }
    margins { top: 8; left: 12; right: 12 }
    implicitHeight: 34
    exclusiveZone: 34
    color: "transparent"
    mask: Region { regions: [Region { item: left }, Region { item: mid }, Region { item: right }] }
    BackgroundEffect.blurRegion: Look.blur ? blurs : null
    Region {
        id: blurs
        regions: [
            Region { item: left; radius: Look.radius },
            Region { item: mid; radius: Look.radius },
            Region { item: right; radius: Look.radius }
        ]
    }

    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var net: wifi?.networks.values.find(n => n.connected) ?? null
    readonly property bool wired: Networking.devices.values.some(d => d.type === DeviceType.Wired && d.connected)
    readonly property var battery: UPower.displayDevice

    Pill {
        id: left
        spacing: 12
        Row {
            spacing: 4
            anchors.verticalCenter: parent.verticalCenter
            Repeater {
                model: ScriptModel { values: Wm.on(bar.screen.name); objectProp: "id" }
                Rectangle {
                    id: ws
                    required property var modelData
                    readonly property bool here: modelData.is_active
                    readonly property int n: Wm.count(modelData.id)
                    width: here ? 34 : 22
                    height: 22
                    radius: 6
                    color: here ? Look.accent : hov.containsMouse ? Look.alpha(Look.accent, 0.2) : "transparent"
                    border.width: modelData.is_urgent ? 1 : 0
                    border.color: Look.alert
                    Behavior on width { NumberAnimation { duration: Look.ms(260); easing.type: Easing.OutBack } }
                    Behavior on color { ColorAnimation { duration: Look.ms(200) } }
                    Tx {
                        anchors.centerIn: parent
                        text: ws.modelData.name ?? ws.modelData.idx
                        color: ws.here ? Look.onAccent : ws.modelData.is_urgent ? Look.alert : ws.n ? Look.text : Look.dim
                        opacity: ws.here || ws.n ? 1 : 0.65
                        font.bold: ws.here
                        px: Look.size - 1
                    }
                    MouseArea {
                        id: hov
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Wm.focusWorkspace(ws.modelData.idx)
                    }
                }
            }
        }
        Tx { visible: title.full !== ""; text: "│"; color: Look.line; height: parent.height }
        Tx {
            id: title
            readonly property string full: Wm.focused?.title ?? ""
            property real shown: 1
            readonly property int cut: Math.floor(shown * Math.min(60, full.length))
            text: shown >= 1 ? full : full.slice(0, cut) + full.slice(cut, 60).replace(/[^ ]/g, (c, i) => "░▒▓·:=+*#%"[(i * 7 + cut) % 10])
            Connections { target: Wm; function onRefocused() { if (Look.motion > 0) resolve.restart(); } }
            NumberAnimation { id: resolve; target: title; property: "shown"; from: 0; to: 1; duration: Look.ms(300) }
            visible: full !== ""
            height: parent.height
            width: Math.min(implicitWidth, 420)
            elide: Text.ElideRight
            color: Look.dim
            px: Look.size - 1
        }
    }

    Pill {
        id: mid
        anchors.horizontalCenter: parent.horizontalCenter
        SystemClock { id: clock; precision: SystemClock.Minutes }
        Item {
            width: when.implicitWidth
            height: parent.height
            Row {
                id: when
                spacing: 10
                height: parent.height
                Glow { text: Qt.formatDateTime(clock.date, "HH:mm"); px: Look.size + 3; height: parent.height }
                Tx { text: Qt.locale("en_US").toString(clock.date, "ddd d MMM"); color: Look.dim; px: Look.size - 1; height: parent.height }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Ui.toggle("center") }
        }
        BarItem {
            visible: Weather.ready && !(Look.get("home") && Wm.empty(bar.screen.name))
            panel: "weather"
            icon: Weather.icon(Weather.now.code, Weather.now.day)
            label: Weather.deg(Weather.now.temp)
            tone: Look.dim
        }
        Tx {
            id: viz
            readonly property bool on: !!(Look.get("visualizer") && bar.player?.isPlaying && Look.lively)
            property string bars: ""
            visible: on && bars !== ""
            text: bars
            color: Look.accent2
            height: parent.height
            Process {
                running: viz.on
                command: [
                    "sh",
                    "-c",
                    "printf '[general]\\nbars=14\\nframerate=24\\n[output]\\nmethod=raw\\nraw_target=/dev/stdout\\ndata_format=ascii\\nascii_max_range=7\\n' | exec cava -p /dev/stdin"
                ]
                stdout: SplitParser { onRead: l => viz.bars = l.split(";").filter(x => x !== "").map(x => "▁▂▃▄▅▆▇█"[x]).join("") }
            }
        }
        BarItem {
            visible: !!bar.player?.trackTitle
            label: (bar.player?.isPlaying ? "▶ " : "‖ ") + (bar.player?.trackTitle ?? "").slice(0, 32)
            tone: Look.dim
            onClicked: m => { if (m.button === Qt.LeftButton) bar.player.togglePlaying(); else bar.player.next(); }
        }
    }

    Pill {
        id: right
        anchors.right: parent.right
        Row {
            visible: SystemTray.items.values.length > 0
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            Repeater {
                model: SystemTray.items
                Image {
                    id: tray
                    required property var modelData
                    source: modelData.icon
                    sourceSize: Qt.size(18, 18)
                    width: 18; height: 18
                    QsMenuAnchor {
                        id: menu
                        menu: tray.modelData.menu
                        anchor.item: tray
                        anchor.edges: Edges.Bottom
                        anchor.gravity: Edges.Bottom
                    }
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: m => {
                            if (m.button === Qt.RightButton || tray.modelData.onlyMenu) menu.open();
                            else tray.modelData.activate();
                        }
                    }
                }
            }
        }
        BarItem { visible: Ui.caffeine; icon: "󰅶"; tone: Look.warn; onClicked: Ui.caffeine = false }
        BarItem {
            panel: "wifi"
            icon: bar.net ? ["󰤯", "󰤟", "󰤢", "󰤥", "󰤨"][Math.min(4, Math.floor(bar.net.signalStrength * 5))] : bar.wired ? "󰈀" : "󰤭"
            tone: bar.net || bar.wired ? Look.text : Look.alert
        }
        BarItem {
            readonly property var dev: Bluetooth.devices.values.find(d => d.connected)
            visible: Bluetooth.defaultAdapter !== null
            panel: "bluetooth"
            icon: dev ? "󰂱" : Bluetooth.defaultAdapter?.enabled ? "󰂯" : "󰂲"
            tone: dev ? Look.accent : Bluetooth.defaultAdapter?.enabled ? Look.text : Look.dim
        }
        BarItem {
            panel: "audio"
            icon: Sound.muted ? "󰝟" : Sound.volume > 0.5 ? "󰕾" : Sound.volume > 0 ? "󰖀" : "󰕿"
            label: Sound.muted ? "muted" : Math.round(Sound.volume * 100) + "%"
            tone: Sound.muted ? Look.dim : Look.text
            onScrolled: d => Sound.step(d * 0.05)
            onClicked: m => { if (m.button !== Qt.LeftButton) Sound.toggle(); }
        }
        BarItem {
            readonly property real p: bar.battery?.percentage ?? 0
            readonly property bool charging: !UPower.onBattery
            visible: bar.battery?.isLaptopBattery ?? false
            panel: "center"
            icon: charging ? "󰂄" : p > 0.9 ? "󰁹" : p > 0.6 ? "󰂀" : p > 0.35 ? "󰁾" : p > 0.15 ? "󰁻" : "󰂎"
            label: Math.round(p * 100) + "%"
            tone: charging ? Look.ok : p < 0.15 ? Look.alert : p < 0.3 ? Look.warn : Look.text
        }
        BarItem {
            readonly property int n: Alerts.all.length
            panel: "notifications"
            icon: Alerts.dnd ? "󰂛" : n ? "󱅫" : "󰂚"
            label: n ? String(n) : ""
            tone: n && !Alerts.dnd ? Look.accent : Look.dim
        }
        BarItem { panel: "power"; icon: "⏻"; tone: Look.accent }
    }
}
