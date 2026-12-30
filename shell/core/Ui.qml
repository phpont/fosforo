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
    signal pulse
    signal leaving

    function open(name) { panel = name; }
    function close() { panel = ""; }
    function toggle(name) { panel = panel === name ? "" : name; }
    function flash(icon, label, value) { osd = { icon: icon, label: label, value: value, at: Date.now() }; pulse(); }
    function lock() { panel = ""; locked = true; }

    // If the shell dies while locked, the next one must lock again or nobody gets back in.
    readonly property string flag: Quickshell.env("XDG_RUNTIME_DIR") + "/fosforo-locked"
    onLockedChanged: Quickshell.execDetached(locked ? ["touch", flag] : ["rm", "-f", flag])
    Process { running: true; command: ["test", "-e", root.flag]; onExited: code => { if (code === 0) root.lock(); } }
}
