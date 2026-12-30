pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root
    property string panel: ""
    property bool locked: false
    property bool caffeine: false
    property var osd: null
    // Screen saver: what is on, and since when, so the lock can pick up the same frame.
    property bool saver: false
    property bool dark: false
    // It was already on when the lock came, so it goes on without the curtain.
    property bool carried: false
    property string world: "city"
    property real seed: 1
    property real born: 0
    readonly property var worlds: ["city", "cosmos", "journey"]
    signal pulse
    signal woke
    signal leaving

    function open(name) { panel = name; }
    function close() { panel = ""; }
    function toggle(name) { panel = panel === name ? "" : name; }
    function flash(icon, label, value) { osd = { icon: icon, label: label, value: value, at: Date.now() }; pulse(); }
    function nextWorld(name) {
        const want = name || Look.get("saver_world"), rest = worlds.filter(w => w !== world);
        world = worlds.includes(want) ? want : rest[Math.floor(Math.random() * rest.length)];
        seed = Math.floor(Math.random() * 40);
        born = Date.now();
    }
    function rest(name) { if (saver) return; panel = ""; nextWorld(name); saver = true; }
    function wake() {
        if (!saver || up.running) return;
        if (!locked) leaving();
        up.start();
    }
    // Time for the curtain to be on screen, and for the key that woke it to land here and not in the password.
    Timer { id: up; interval: 70; onTriggered: { root.saver = false; if (!root.locked) root.woke(); } }
    onSaverChanged: if (!saver) carried = false
    function lock() { panel = ""; if (!locked) carried = saver; locked = true; }

    // If the shell dies while locked, the next one must lock again or nobody gets back in.
    readonly property string flag: Quickshell.env("XDG_RUNTIME_DIR") + "/fosforo-locked"
    onLockedChanged: Quickshell.execDetached(locked ? ["touch", flag] : ["rm", "-f", flag])
    Process { running: true; command: ["test", "-e", root.flag]; onExited: code => { if (code === 0) root.lock(); } }
}
