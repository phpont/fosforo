import Quickshell
import Quickshell.Networking
import QtQuick
import qs.core
import qs.parts

Sheet {
    id: root
    spot: "side"
    implicitWidth: 480
    implicitHeight: list.height + (ask ? 50 : 0) + 118
    title: "rede"
    note: dev?.name ?? ""
    hints: ask ? "↵ conectar ── esc voltar" : "↵ conectar ── del esquecer ── esc sair"
    property var ask: null
    property string trouble: ""
    readonly property var dev: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var nets: (dev?.networks.values ?? []).filter(n => n.name).slice().sort((a, b) => b.connected - a.connected || b.known - a.known || b.signalStrength - a.signalStrength)
    function bars(s) { const n = Math.max(1, Math.ceil(s * 4)); return "▂▄▆█".slice(0, n) + "░".repeat(4 - n); }
    function pick(n) {
        trouble = "";
        if (n.connected) n.disconnect();
        else if (n.known || n.security === WifiSecurityType.Open || n.security === WifiSecurityType.Owe) n.connect();
        else { ask = n; pw.clear(); pw.forceActiveFocus(); }
    }
    Component.onCompleted: { if (dev) dev.scannerEnabled = true; Machine.watchers++; list.forceActiveFocus(); }
    Component.onDestruction: { if (dev) dev.scannerEnabled = false; Machine.watchers--; }
    Column {
        width: parent.width
        spacing: 8
        Row {
            spacing: 12
            Spark { samples: Machine.netHist; peak: 65536; px: Look.size + 1 }
            Tx { text: "↓ " + Machine.rate(Machine.down) + "  ↑ " + Machine.rate(Machine.up); color: Look.dim; px: Look.size - 1 }
        }
        Rows {
            id: list
            width: parent.width
            height: Math.min(full, 380)
            focus: true
            Keys.onPressed: e => {
                const n = items[currentIndex]?.net;
                if (e.key === Qt.Key_Delete && n?.known) { n.forget(); e.accepted = true; } else key(e);
            }
            items: [{ icon: Networking.wifiEnabled ? "󰤨" : "󰤭", label: "Wi-Fi", right: Networking.wifiEnabled ? "[ ligado ]" : "[ desligado ]", on: Networking.wifiEnabled, act: () => Networking.wifiEnabled = !Networking.wifiEnabled }]
                .concat(root.nets.slice(0, 14).map(n => ({
                    key: "n" + n.name, net: n, icon: n.connected ? "●" : " ", label: n.name, on: n.connected,
                    right: (n.stateChanging ? "conectando" : n.connected ? "conectada" : n.known ? "salva" : n.security === WifiSecurityType.Open ? "aberta" : "protegida") + "  " + root.bars(n.signalStrength),
                    act: () => root.pick(n) })))
                .concat([{ icon: "󰒓", label: "Mais opções", meta: "nmtui", act: () => { Wm.launch(["fosforo-term", "--float", "nmtui"]); Ui.close(); } }])
        }
        Field {
            id: pw
            visible: root.ask !== null
            width: parent.width
            secret: true
            hint: "senha de " + (root.ask?.name ?? "")
            onAccepted: { root.ask.connectWithPsk(text); root.ask = null; list.forceActiveFocus(); }
            onKeyed: e => { if (e.key === Qt.Key_Escape) { root.ask = null; list.forceActiveFocus(); e.accepted = true; } }
        }
        Tx { visible: root.trouble !== ""; text: root.trouble; color: Look.alert; px: Look.size - 1 }
    }
    Instantiator {
        model: root.nets
        delegate: Connections {
            required property var modelData
            target: modelData
            function onConnectionFailed(reason) { root.trouble = "não conectou em " + modelData.name + ": " + ConnectionFailReason.toString(reason); }
        }
    }
}
