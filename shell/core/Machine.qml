pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root
    property real cpu: 0
    property real mem: 0
    property real memGb: 0
    property real temp: 0
    property real down: 0
    property real up: 0
    property var netHist: new Array(30).fill(0)
    property real brightness: -1
    property int watchers: 0
    property var last: null
    property var lastNet: null

    function rate(b) { return b > 1048576 ? (b / 1048576).toFixed(1) + " MB/s" : Math.round(b / 1024) + " KB/s"; }
    function setBrightness(d) {
        Quickshell.execDetached(["brightnessctl", "-q", "-e4", "-n2", "set", Math.abs(d) + "%" + (d > 0 ? "+" : "-")]);
        poll.restart();
    }
    Timer { id: poll; interval: 60; onTriggered: bright.running = true }
    Process {
        id: bright
        running: true
        command: ["brightnessctl", "-m"]
        stdout: StdioCollector {
            onStreamFinished: { const f = text.split(","); if (f.length > 3) root.brightness = parseInt(f[3]) / 100; }
        }
    }
    FileView { id: stat; path: "/proc/stat"; blockLoading: true }
    FileView { id: memf; path: "/proc/meminfo"; blockLoading: true }
    FileView { id: netf; path: "/proc/net/dev"; blockLoading: true }
    FileView { id: tempf; blockLoading: true; printErrors: false }
    // thermal_zone0 is often the board and not the processor.
    Process {
        running: true
        command: ["sh", "-c", `
            for z in /sys/class/thermal/thermal_zone*; do
                case $(cat "$z/type") in x86_pkg_temp | cpu* | soc*) echo "$z/temp"; exit ;; esac
            done
            for h in /sys/class/hwmon/hwmon*; do
                case $(cat "$h/name") in k10temp | zenpower | coretemp) echo "$h/temp1_input"; exit ;; esac
            done
            echo /sys/class/thermal/thermal_zone0/temp`]
        stdout: StdioCollector { onStreamFinished: tempf.path = text.trim() }
    }
    Timer {
        interval: root.watchers > 0 ? 1500 : 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            stat.reload(); memf.reload(); netf.reload(); tempf.reload();
            const v = stat.text().split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number);
            const total = v.reduce((a, b) => a + b, 0), idle = v[3] + v[4];
            if (root.last) {
                const dt = total - root.last[0];
                if (dt > 0) root.cpu = 1 - (idle - root.last[1]) / dt;
            }
            root.last = [total, idle];
            const m = {};
            memf.text().split("\n").slice(0, 5).forEach(l => { const p = l.split(/:\s+/); m[p[0]] = parseInt(p[1]); });
            root.memGb = (m.MemTotal - m.MemAvailable) / 1048576;
            root.mem = 1 - m.MemAvailable / m.MemTotal;
            root.temp = parseInt(tempf.text()) / 1000 || 0;
            let rx = 0, tx = 0;
            netf.text().split("\n").slice(2).forEach(l => {
                const f = l.trim().split(/[:\s]+/);
                if (/^(wl|en|eth)/.test(f[0])) { rx += Number(f[1]); tx += Number(f[9]); }
            });
            const now = Date.now();
            if (root.lastNet) {
                const s = (now - root.lastNet[2]) / 1000;
                root.down = Math.max(0, (rx - root.lastNet[0]) / s);
                root.up = Math.max(0, (tx - root.lastNet[1]) / s);
                root.netHist = root.netHist.slice(1).concat([root.down]);
            }
            root.lastNet = [rx, tx, now];
        }
    }
}
