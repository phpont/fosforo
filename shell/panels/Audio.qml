import Quickshell
import QtQuick
import qs.core
import qs.parts

Sheet {
    id: root
    spot: "side"
    implicitWidth: 560
    implicitHeight: list.height + 58
    title: "audio"
    hints: "←→ volume ── ↵ mute or pick ── esc close"
    Component.onCompleted: list.forceActiveFocus()
    function gauge(n, icon, label) {
        return {
            key: "v" + n.id,
            icon: n.audio.muted ? "󰝟" : icon,
            label: label.slice(0, 24),
            value: n.audio.muted ? 0 : Math.min(1, n.audio.volume),
            on: true,
            right: n.audio.muted ? "muted" : Math.round(n.audio.volume * 100) + "%",
            act: () => n.audio.muted = !n.audio.muted,
            slide: v => { n.audio.muted = false; n.audio.volume = v; }
        };
    }
    function dev(n, cur) {
        return { key: "d" + n.id, icon: n === cur ? "●" : "○", label: Sound.name(n), on: n === cur, act: () => Sound.use(n) };
    }
    Rows {
        id: list
        width: parent.width
        height: Math.min(full, 560)
        focus: true
        Keys.onPressed: e => key(e)
        items: [].concat(
            [{ head: "levels" }],
            Sound.sink?.audio ? [root.gauge(Sound.sink, "󰕾", "Output")] : [],
            Sound.source?.audio ? [root.gauge(Sound.source, "󰍬", "Microphone")] : [],
            Sound.streams.length ? [{ head: "apps" }] : [],
            Sound.streams.map(n => root.gauge(n, "󰝚", n.properties["application.name"] ?? Sound.name(n))),
            [{ head: "outputs" }], Sound.sinks.map(n => root.dev(n, Sound.sink)),
            [{ head: "inputs" }], Sound.sources.map(n => root.dev(n, Sound.source)))
    }
}
