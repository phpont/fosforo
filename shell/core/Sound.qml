pragma Singleton
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import QtQuick

Singleton {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? true
    readonly property var nodes: Pipewire.nodes.values.filter(n => n.audio)
    readonly property var sinks: nodes.filter(n => n.isSink && !n.isStream)
    readonly property var sources: nodes.filter(n => !n.isSink && !n.isStream)
    readonly property var streams: nodes.filter(n => n.isStream && n.isSink)
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    function name(n) { return n ? (n.description || n.nickname || n.name) : "no device"; }
    function step(d) {
        if (!sink?.audio) return;
        sink.audio.muted = false;
        sink.audio.volume = Math.max(0, Math.min(1, Math.round((sink.audio.volume + d) * 100) / 100));
    }
    function toggle() { if (sink?.audio) sink.audio.muted = !sink.audio.muted; }
    function use(n) { if (n.isSink) Pipewire.preferredDefaultAudioSink = n; else Pipewire.preferredDefaultAudioSource = n; }
    PwObjectTracker { objects: root.nodes }
}
