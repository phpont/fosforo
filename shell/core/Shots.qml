pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Screenshots: freeze, pick, save and copy, then the thumbnail and the editor.
Singleton {
    id: root
    property string mode: ""
    property string dir: ""
    property bool picking: false
    property bool mini: false
    property bool hush: false
    property string path: ""
    property string place: ""
    property string editing: ""
    property string said: "copied"
    readonly property string tool: Look.repo + "/bin/fosforo-shot"

    function url(p) { return p ? "file://" + p.split("/").map(encodeURIComponent).join("/") : ""; }
    // Where the thumbnail rests, so the picture can fly there.
    function rest(w, h, sw, sh) {
        const k = Math.min(1, 248 / w, 156 / h), tw = Math.max(120, Math.round(w * k)), th = Math.max(48, Math.round(h * k));
        return Qt.rect(sw - tw - 28, sh - th - 58, tw, th);
    }
    function take(what) {
        if (Ui.locked || Ui.saver || editing || picking || grab.running || wait.running) return;
        if (what === "window") { mini = false; Wm.action(["screenshot-window"]); return; }
        mode = what;
        place = Wm.output || Quickshell.screens[0].name;
        // The last thumbnail must not be in the next picture.
        wait.interval = mini || hush ? 90 : 1;
        hush = true;
        mini = false;
        wait.start();
    }
    function edit(p) {
        if (Ui.locked || picking || !(p || path)) return;
        if (p) path = p;
        mini = false;
        editing = path;
    }
    function crop(name, x, y, w, h) {
        path = "";
        place = name;
        said = "copied";
        save.command = [tool, "crop", dir + "/" + name + ".ppm", x, y, w, h].map(String);
        save.running = true;
    }
    function show(p, text) { hush = false; path = p; said = text; mini = true; }
    function done() {
        picking = false;
        if (dir) Quickshell.execDetached(["rm", "-r", "--", dir]);
        dir = "";
    }
    // Already on disk, only the clipboard is missing.
    function edited(p) { Quickshell.execDetached([tool, "copy", p]); editing = ""; show(p, "saved, copied"); }
    function trash() { Quickshell.execDetached(["gio", "trash", "--", path]); mini = false; path = ""; }
    function folder() { Wm.launch(["nautilus", "--select", path]); mini = false; }

    Timer { id: wait; onTriggered: grab.running = true }
    Process {
        id: grab
        command: [
            "sh",
            "-c",
            'd=$(mktemp -d "$XDG_RUNTIME_DIR/fosforo-shot.XXXXXX") || exit 1; for o; do grim -o "$o" -t ppm "$d/$o.ppm" & done; wait; echo "$d"',
            "sh"
        ].concat(root.mode === "screen" ? [root.place] : Quickshell.screens.map(s => s.name))
        stdout: StdioCollector { onStreamFinished: { root.dir = text.trim(); if (root.dir) root.picking = true; } }
    }
    Process {
        id: save
        stdout: SplitParser { onRead: l => root.path = l }
        onExited: code => { if (code !== 0) { root.done(); Ui.flash("󰀦", "failed", 0); } }
    }
    Connections { target: Wm; function onCaptured(p) { root.place = Wm.output; if (p) root.show(p, "copied"); } }
}
