import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.core
import qs.scene

// Light that follows what the compositor does. The windows only exist while something moves.
Scope {
    id: root
    required property var modelData
    readonly property bool on: Look.motion > 0 && !!Look.get("effects")

    // Whole screen: workspaces, overview and the way out of the lock.
    PanelWindow {
        id: full
        screen: root.modelData
        property string kind: ""
        property int dir: 1
        property real t: 0
        visible: kind !== ""
        WlrLayershell.namespace: "fosforo-motion"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        mask: Region {}
        function play(what, d, ms) {
            run.stop();
            kind = what; dir = d; t = 0;
            run.duration = Look.ms(ms);
            run.start();
            over.interval = Look.ms(ms) + 80;
            over.restart();
        }
        // Shut and already mapped under the lock, so the desktop never flashes before it opens.
        function ready() {
            run.stop();
            kind = "unlock"; t = 0;
            over.interval = 1500;
            over.restart();
        }
        NumberAnimation { id: run; target: full; property: "t"; from: 0; to: 1; easing.type: Easing.OutCubic }
        // Does not depend on the animation: this window must never stay up.
        Timer { id: over; onTriggered: { run.stop(); full.kind = ""; } }
        Beam {
            visible: full.kind === "workspace"
            width: parent.width
            y: parent.height * (full.dir > 0 ? 1 - full.t : full.t)
            flip: full.dir < 0
            tone: Look.accent
            mono: Look.font
            opacity: 0.6 * Math.sin(Math.PI * Math.min(1, full.t + 0.08))
        }
        Curtain {
            anchors.fill: parent
            visible: (full.kind === "overview" || full.kind === "unlock") && gap < 1
            solid: full.kind === "unlock"
            gap: full.kind === "unlock" || full.dir > 0 ? full.t : 1 - full.t
            opacity: solid ? 1 : 0.6
            bg: Look.bg
            tone: Look.accent
            mono: Look.font
        }
    }

    // Focus: a streak through the gap under the bar, towards the window that got it.
    PanelWindow {
        id: thin
        screen: root.modelData
        property int dir: 1
        property real t: 0
        visible: false
        WlrLayershell.namespace: "fosforo-focus"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; left: true; right: true }
        margins.top: 42
        implicitHeight: Math.max(12, Look.get("gaps") ?? 12)
        color: "transparent"
        mask: Region {}
        function play(d) {
            streak.stop();
            dir = d; t = 0; visible = true;
            streak.start();
            done.restart();
        }
        NumberAnimation { id: streak; target: thin; property: "t"; from: 0; to: 1; duration: Look.ms(320); easing.type: Easing.InOutQuad }
        Timer { id: done; interval: Look.ms(320) + 80; onTriggered: thin.visible = false }
        Text {
            id: comet
            readonly property string tail: "· · ··.·..:.::-:--=-==+=++*+**#*##%#%%@%@@"
            anchors.verticalCenter: parent.verticalCenter
            x: thin.dir > 0 ? -width + (thin.width + width) * thin.t : thin.width - (thin.width + width) * thin.t
            text: thin.dir > 0 ? tail : tail.split("").reverse().join("")
            color: Look.accent
            opacity: Math.min(1, 3 * Math.sin(Math.PI * thin.t))
            font.family: Look.font
            font.pixelSize: 11
            font.bold: true
            textFormat: Text.PlainText
        }
    }

    Connections {
        target: Wm
        enabled: root.on && !Ui.locked
        function onSwitched(output, d) { if (output === root.modelData.name && !Wm.overview) full.play("workspace", d, 300); }
        function onRefocused(output, d) { if (output === root.modelData.name && !Wm.overview) thin.play(d); }
        function onOverviewChanged() { full.play("overview", Wm.overview ? 1 : -1, 340); }
    }
    Connections {
        target: Ui
        enabled: root.on
        function onLeaving() { full.ready(); }
        function onWoke() { full.play("unlock", 1, 380); }
        function onLockedChanged() { if (!Ui.locked) full.play("unlock", 1, 380); }
    }
}
