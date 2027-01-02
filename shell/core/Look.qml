pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick

Singleton {
    id: root
    readonly property string home: Quickshell.env("HOME")
    readonly property string state: home + "/.local/state/fosforo"
    readonly property string repo: Quickshell.shellDir + "/.."

    property var opt: ({})
    property var pal: ({})
    property var defaults: ({})
    readonly property bool ready: pal.bg !== undefined && defaults.font !== undefined
    readonly property string wallpaper: pal.wallpaper ?? ""

    function get(k) { return opt[k] !== undefined ? opt[k] : defaults[k]; }
    function set(k, v) { Quickshell.execDetached([repo + "/bin/fosforo", "set", k, String(v)]); }

    readonly property string font: get("font") ?? "monospace"
    readonly property string titleFont: get("title_font") ?? font
    readonly property int size: get("ui_size") ?? 14
    readonly property int radius: get("radius") ?? 12
    readonly property real opacity: Math.max(get("opacity") ?? 0.82, pal.min_opacity ?? 0)
    readonly property bool blur: get("blur") ?? true
    readonly property real glow: get("glow") ?? 0.5
    readonly property real scanlines: get("scanlines") ?? 0.4
    readonly property real motion: get("motion") ?? 1
    readonly property bool lively: motion > 0 && !(UPower.onBattery && get("save_on_battery"))
    readonly property bool effects: motion > 0 && !!get("effects")
    function ms(t) { return Math.round(t * motion); }

    // One animated value drives every colour, so a new wallpaper fades in as a whole.
    property var was: ({})
    property real t: 1
    function tone(k, fallback, t) {
        const to = Qt.color(pal[k] ?? fallback);
        if (t >= 1 || was[k] === undefined) return to;
        const from = Qt.color(was[k]);
        return Qt.rgba(from.r + (to.r - from.r) * t, from.g + (to.g - from.g) * t, from.b + (to.b - from.b) * t, 1);
    }
    function repaint(next) {
        was = pal;
        t = was.bg !== undefined && motion > 0 ? 0 : 1;
        pal = next;
        if (t === 0) fade.restart();
    }
    NumberAnimation { id: fade; target: root; property: "t"; from: 0; to: 1; duration: root.ms(700); easing.type: Easing.InOutQuad }

    readonly property color bg: tone("bg", "#100d0a", t)
    readonly property color surface: tone("surface", "#1a1510", t)
    readonly property color raised: tone("raised", "#2a221a", t)
    readonly property color line: tone("line", "#5a4634", t)
    readonly property color text: tone("text", "#efe6da", t)
    readonly property color dim: tone("dim", "#a89a8a", t)
    readonly property color accent: tone("accent", "#ffb454", t)
    readonly property color accent2: tone("accent2", "#ff8a4c", t)
    readonly property color accent3: tone("accent3", "#e6c27a", t)
    readonly property color alert: tone("alert", "#ff6b5e", t)
    readonly property color ok: tone("ok", "#8fce7a", t)
    readonly property color warn: tone("warn", "#f2c14e", t)
    readonly property color onAccent: tone("on_accent", "#170f06", t)
    readonly property color glass: Qt.rgba(bg.r, bg.g, bg.b, opacity)
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }

    function url(path) { return path ? "file://" + path.split("/").map(encodeURIComponent).join("/") : ""; }
    function parse(t, old) {
        try { return JSON.parse(t); } catch (e) { return old; }
    }
    FileView {
        path: root.state + "/palette.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.repaint(root.parse(text(), root.pal))
    }
    FileView {
        path: root.home + "/.config/fosforo/config.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.opt = root.parse(text(), root.opt)
    }
    FileView {
        path: root.repo + "/defaults.json"
        blockLoading: true
        onLoaded: root.defaults = root.parse(text(), {})
    }
}
