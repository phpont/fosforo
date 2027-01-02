import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.UPower
import QtQuick
import qs.core

Scope {
    id: root
    readonly property real saver: Look.get("saver_minutes") ?? 5
    // On battery the screen goes off two minutes after the saver starts.
    readonly property real off: {
        const m = Look.get("screen_off_minutes") ?? 15;
        return m > 0 && saver > 0 && UPower.onBattery ? Math.min(m, saver + 2) : m;
    }
    // An IdleMonitor goes deaf when its timeout changes, so each new time gets a new one.
    component Watch: Variants {
        id: watch
        property real minutes: 0
        signal idled
        signal back
        model: !Ui.caffeine && minutes > 0 ? [minutes] : []
        IdleMonitor {
            required property var modelData
            timeout: modelData * 60
            onIsIdleChanged: if (isIdle) watch.idled(); else watch.back()
        }
    }
    Watch { minutes: root.saver; onIdled: Ui.rest(""); onBack: Ui.wake() }
    Watch { minutes: Look.get("lock_minutes") ?? 10; onIdled: Ui.lock() }
    Watch { minutes: root.off; onIdled: { Ui.dark = true; Wm.screensOff(); } onBack: Ui.dark = false; onModelChanged: Ui.dark = false }
    // Locks before the lid or the menu suspends the machine.
    Process {
        running: true
        command: ["gdbus", "monitor", "--system", "--dest", "org.freedesktop.login1", "--object-path", "/org/freedesktop/login1"]
        stdout: SplitParser { onRead: l => { if (l.includes("PrepareForSleep (true")) Ui.lock(); } }
    }
}
