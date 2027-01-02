import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import Quickshell.Services.UPower
import Quickshell.Services.Mpris
import QtQuick
import qs.core
import qs.scene
import qs.saver

Scope {
    id: root
    property bool busy: false
    property string error: ""
    property string typed: ""
    signal wrong
    signal leave
    readonly property bool moves: Look.motion > 0 && !!Look.get("effects")
    Timer { id: out; interval: root.moves ? 230 : 1; onTriggered: { root.busy = false; Ui.locked = false; } }

    function submit(t) {
        if (busy || t === "") return;
        typed = t;
        busy = true;
        error = "";
        if (!pam.start()) { busy = false; error = "PAM did not answer"; wrong(); }
    }
    PamContext {
        id: pam
        config: "login"
        onPamMessage: if (responseRequired) { respond(root.typed); root.typed = ""; }
        onCompleted: r => {
            root.typed = "";
            if (r === PamResult.Success) { root.error = ""; root.leave(); Ui.leaving(); out.restart(); }
            else { root.busy = false; root.error = "wrong password"; root.wrong(); }
        }
        onError: { root.busy = false; root.error = "PAM error"; root.wrong(); }
    }
    WlSessionLock {
        locked: Ui.locked
        WlSessionLockSurface {
            id: face
            color: Look.bg
            Scene {
                id: scene
                anchors.fill: parent
                focus: true
                bg: Look.bg
                ink: Look.text
                dim: Look.dim
                accent: Look.accent
                accent2: Look.accent2
                alert: Look.alert
                mono: Look.font
                pixel: Look.titleFont
                lively: Look.lively
                moves: root.moves
                forecast: Weather.enabled ? Weather.data.forecast ?? "" : ""
                picture: Look.wallpaper ? "file://" + Look.wallpaper.split("/").map(encodeURIComponent).join("/") : ""
                who: (Quickshell.env("USER") ?? "") + "@" + host.text().trim()
                status: "locked at " + root.since
                    + (Alerts.all.length ? " ── " + Alerts.all.length + (Alerts.all.length > 1 ? " notifications" : " notification") : "")
                playing: root.player?.isPlaying ? [root.player.trackTitle, root.player.trackArtist].filter(t => t).join(" ── ") : ""
                gauges: UPower.displayDevice?.isLaptopBattery
                    ? [
                        {
                            name: "battery",
                            value: root.charge,
                            text: Math.round(root.charge * 100) + "%" + (UPower.onBattery ? "" : " +"),
                            tone: root.charge < 0.15 ? Look.alert : root.charge < 0.3 ? Look.warn : Look.accent
                        }
                    ]
                    : []
                onSubmit: t => root.submit(t)
                Component.onCompleted: if (!Ui.saver) focusField()
            }
            // Over the lock, never in its way: any key or movement removes it.
            Loader {
                anchors.fill: parent
                focus: active
                active: Ui.saver
                onLoaded: item.forceActiveFocus()
                sourceComponent: Show { covered: Ui.carried; focus: true; onWake: { Ui.saver = false; scene.focusField(); } }
                onActiveChanged: if (!active) scene.focusField()
            }
            Connections {
                target: root
                function onLeave() { scene.leave(); }
                function onWrong() { scene.error = root.error; scene.wrong(); scene.busy = false; scene.focusField(); }
            }
        }
    }
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? null
    readonly property real charge: UPower.displayDevice?.percentage ?? 0
    property string since: ""
    Connections { target: Ui; function onLockedChanged() { if (Ui.locked) root.since = Qt.formatTime(new Date(), "HH:mm"); } }
    FileView { id: host; path: "/etc/hostname"; blockLoading: true }
}
