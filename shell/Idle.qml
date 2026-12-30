import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.core

Scope {
    IdleMonitor {
        enabled: !Ui.caffeine && Look.get("lock_minutes") > 0
        timeout: (Look.get("lock_minutes") ?? 10) * 60
        onIsIdleChanged: if (isIdle) Ui.lock()
    }
    IdleMonitor {
        enabled: !Ui.caffeine && Look.get("screen_off_minutes") > 0
        timeout: (Look.get("screen_off_minutes") ?? 11) * 60
        onIsIdleChanged: if (isIdle) Wm.screensOff()
    }
    // Locks before the lid or the menu suspends the machine.
    Process {
        running: true
        command: ["sh", "-c", "exec gdbus monitor --system --dest org.freedesktop.login1 --object-path /org/freedesktop/login1"]
        stdout: SplitParser { onRead: l => { if (l.includes("PrepareForSleep (true")) Ui.lock(); } }
    }
}
