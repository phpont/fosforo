import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.core
import qs.scene

// Opens and closes the drop-down terminal. niri doesn't animate layers, so a still of that piece of screen
// covers the change and rolls away behind the beam. The terminal itself is never touched.
Scope {
    id: root
    // From apps/kitty/quick.conf, plus the bar above it and the padding kitty adds.
    readonly property int side: 220
    readonly property int top: 94
    readonly property int tall: 557
    readonly property bool busy: guard.running
    readonly property string file: Quickshell.env("XDG_RUNTIME_DIR") + "/fosforo-drop.ppm"
    property int shots: 0
    // 1 when the terminal is showing. Hidden, it waits in the background layer.
    readonly property string look: 'on() { niri msg --json layers | grep -o "\\"fosforo-drop\\"[^}]*" | grep -c "\\"Top\\"\\|\\"Overlay\\""; }; '
    property bool closing: false

    function flip() { Wm.launch(["fosforo-term", "--drop"]); }
    function toggle() {
        if (Ui.locked) return;
        // A fullscreen window would hide it, and it would still take the keyboard.
        const f = Wm.focused?.layout?.window_size, o = Quickshell.screens.find(s => s.name === Wm.output);
        if (f && o && f[0] >= o.width && f[1] >= o.height) Wm.action(["fullscreen-window"]);
        if (busy || Look.motion <= 0 || !Look.get("effects") || !Wm.online) { end(); flip(); return; }
        win.screen = Quickshell.screens.find(s => s.name === Wm.output) ?? Quickshell.screens[0];
        win.t = 0;
        shots++;
        const g = win.screen;
        still.command = ["sh", "-c", look + 'on & grim -t ppm -g "$1" "$2"; r=$?; wait; exit $r', "sh", `${g.x + win.left},${g.y} ${g.width - 2 * win.left}x${win.deep}`, file];
        still.running = true;
        guard.restart();
    }
    function end() { roll.stop(); guard.stop(); watch.running = false; win.visible = false; pic.source = ""; Quickshell.execDetached(["rm", "-f", file]); }
    // Whatever goes wrong, the cover comes off.
    Timer { id: guard; interval: 3500; onTriggered: root.end() }

    // The key talks straight to this socket: the usual IPC command takes longer to start than the animation.
    SocketServer {
        active: true
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/fosforo-drop.sock"
        handler: Socket { onConnectedChanged: if (connected) { root.toggle(); connected = false; } }
    }
    Process {
        id: still
        stdout: SplitParser { onRead: l => root.closing = l !== "0" }
        onExited: code => {
            if (!root.busy) return;
            if (code !== 0) { root.end(); root.flip(); return; }
            pic.source = "file://" + root.file + "?" + root.shots;
            win.visible = true;
        }
    }
    // Flips it through niri, so the terminal outlives the shell, then waits for it to change.
    Process {
        id: watch
        command: ["sh", "-c", root.look + 'niri msg action spawn -- fosforo-term --drop; for i in $(seq 200); do [ "$(on)" = "$1" ] || break; sleep 0.005; done; echo go', "sh", root.closing ? "1" : "0"]
        stdout: SplitParser {
            onRead: settle.restart()
        }
    }
    Timer { id: settle; interval: root.closing ? 1 : 25; onTriggered: roll.start() }

    PanelWindow {
        id: win
        property real t: 0
        visible: false
        WlrLayershell.namespace: "fosforo-cover"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        mask: Region {}

        // Room for the shadow around the terminal.
        readonly property int pad: 40
        readonly property int left: root.side - pad
        readonly property int deep: root.top + root.tall + pad
        readonly property real edge: root.top + root.tall * (root.closing ? 1 - t : t)
        Item {
            id: cover
            x: win.left
            width: win.width - 2 * x
            y: root.closing ? 0 : win.t > 0 ? win.edge : 0
            height: root.closing && win.t > 0 ? win.edge : win.deep - y
            clip: true
            Image {
                id: pic
                y: -cover.y
                width: cover.width; height: win.deep
                cache: false
            }
        }
        // kitty needs some 100 ms to answer, by then the still is on screen.
        onBackingWindowVisibleChanged: if (backingWindowVisible) watch.running = true

        Beam {
            id: beam
            readonly property real grow: root.closing ? Math.min(1, (1 - win.t) * 8) : Math.min(1, win.t * 8)
            visible: win.t > 0 && win.t < 1
            width: (win.width - 2 * root.side) * grow
            x: (win.width - width) / 2
            y: win.edge - 1
            flip: !root.closing
            tone: Look.accent
            mono: Look.font
        }
        NumberAnimation {
            id: roll
            target: win; property: "t"; from: 0; to: 1
            duration: Look.ms(root.closing ? 130 : 170)
            easing.type: Easing.InOutSine
            onFinished: root.end()
        }
    }
}
