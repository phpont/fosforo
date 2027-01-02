import Quickshell
import Quickshell.Bluetooth
import QtQuick
import qs.core
import qs.parts

Sheet {
    id: root
    spot: "side"
    implicitWidth: 460
    implicitHeight: list.height + 58
    title: "bluetooth"
    note: ad?.discovering ? "scanning…" : ""
    hints: "↵ connect ── del forget ── esc close"
    readonly property var ad: Bluetooth.defaultAdapter
    readonly property var devs: (ad?.devices.values ?? [])
        .filter(d => d.deviceName || d.paired)
        .slice()
        .sort((a, b) => b.connected - a.connected || b.paired - a.paired)
    Component.onCompleted: list.forceActiveFocus()
    Component.onDestruction: if (ad?.discovering) ad.discovering = false
    Rows {
        id: list
        width: parent.width
        height: Math.min(full, 420)
        focus: true
        Keys.onPressed: e => {
            const d = items[currentIndex]?.dev;
            if (e.key === Qt.Key_Delete && d?.paired) { d.forget(); e.accepted = true; } else key(e);
        }
        items: root.ad ? [
            {
                icon: "󰂯",
                label: "Bluetooth",
                right: root.ad.enabled ? "[ on ]" : "[ off ]",
                on: root.ad.enabled,
                act: () => root.ad.enabled = !root.ad.enabled
            },
            {
                icon: "󰍉",
                label: "Scan for devices",
                right: root.ad.discovering ? "[ stop ]" : "",
                on: root.ad.discovering,
                act: () => root.ad.discovering = !root.ad.discovering
            }
        ].concat(root.devs.slice(0, 14).map(d => ({
            key: d.address,
            dev: d,
            icon: d.connected ? "●" : " ",
            label: d.name || d.deviceName || d.address,
            on: d.connected,
            meta: d.batteryAvailable ? Math.round(d.battery * 100) + "%" : "",
            right: d.pairing ? "pairing" : d.connected ? "connected" : d.paired ? "paired" : "new",
            act: () => { if (d.connected) d.disconnect(); else if (d.paired) d.connect(); else { d.trusted = true; d.pair(); } }
        }))) : [{ icon: "󰂲", label: "No adapter found" }]
    }
}
