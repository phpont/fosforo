import QtQuick
import qs.core
import qs.parts
import qs.scene

// The screen saver itself, the same over the desktop and over the lock. It only draws, waking up is up to whoever shows it.
Item {
    id: root
    property bool covered: false
    signal wake
    readonly property real unit: Math.max(0.6, Math.min(width / 1920, height / 1080))

    Ascii {
        id: art
        anchors.fill: parent
        visible: root.covered
        world: Ui.world
        seed: Ui.seed
        mono: Look.font
        px: Math.round(13 * root.unit)
        glow: Look.glow
        scan: Look.scanlines
        picture: Look.wallpaper ? "file://" + Look.wallpaper.split("/").map(encodeURIComponent).join("/") : ""
        wet: Weather.ready && ["rain", "storm", "snow"].includes(Weather.kind(Weather.now.code)) ? 1 : (Ui.seed * 7.3) % 1 > 0.65 ? 0.7 : 0
        bg: Look.bg
        tones: [Look.line, Look.dim, Look.accent, Look.accent2, Look.accent3, Look.text, Look.alert, Look.warn]
        // Characters don't need 60 frames, and the battery thanks.
        Timer {
            interval: Look.lively ? 40 : 90
            running: root.covered && !Ui.dark
            repeat: true
            triggeredOnStart: true
            onTriggered: art.time = (Date.now() - Ui.born) / 1000
        }
    }

    Column {
        visible: root.covered
        anchors { left: parent.left; bottom: parent.bottom; leftMargin: 52 * root.unit; bottomMargin: 48 * root.unit }
        spacing: 14 * root.unit
        Digits { value: clock.time; cell: 11 * root.unit }
        Text {
            text: clock.day
            color: Look.text
            font.family: Look.titleFont
            font.pixelSize: 15 * root.unit
            style: Text.Outline
            styleColor: Look.bg
            textFormat: Text.PlainText
        }
    }
    Timer {
        id: clock
        property string time: ""
        property string day: ""
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { const d = new Date(); time = Qt.formatTime(d, "HH:mm"); day = Qt.locale("en_US").toString(d, "dddd, d MMMM"); }
    }

    Curtain {
        id: tube
        anchors.fill: parent
        bg: Look.bg
        tone: Look.accent
        mono: Look.font
        px: 12 * root.unit
    }
    // Shuts over whatever is there, swaps it, opens.
    SequentialAnimation {
        id: turn
        NumberAnimation { target: tube; property: "gap"; to: 0; duration: Look.ms(380); easing.type: Easing.InCubic }
        ScriptAction { script: { if (root.covered) Ui.nextWorld(); root.covered = true; } }
        PauseAnimation { duration: 120 }
        NumberAnimation { target: tube; property: "gap"; to: 1; duration: Look.ms(700); easing.type: Easing.OutCubic }
    }
    Timer { interval: 170000; running: root.covered && !Ui.dark; repeat: true; onTriggered: turn.restart() }
    Component.onCompleted: { if (!covered) turn.start(); forceActiveFocus(); }

    Keys.onPressed: e => { e.accepted = true; root.wake(); }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.AllButtons
        cursorShape: Qt.BlankCursor
        property point first: Qt.point(-1, -1)
        onPositionChanged: m => {
            if (first.x < 0) first = Qt.point(m.x, m.y);
            else if (Math.abs(m.x - first.x) + Math.abs(m.y - first.y) > 12) root.wake();
        }
        onPressed: root.wake()
        onWheel: root.wake()
    }
}
