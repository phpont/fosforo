import Quickshell
import QtQuick
import qs.core
import qs.parts

Sheet {
    id: root
    implicitWidth: 760
    implicitHeight: 236
    title: "power"
    hints: armed >= 0 ? "↵ again to confirm ── esc close" : "←→ pick ── ↵ confirm ── esc close"
    property int at: 0
    property int armed: -1
    readonly property var acts: [
        { n: "lock", k: "L", art: " ┌──┐ \n┌┴──┴┐\n│ ▪▪ │\n└────┘", run: () => Ui.lock() },
        {
            n: "suspend",
            k: "S",
            art: "  z Z \n ╭──╮z\n │  │ \n ╰──╯ ",
            run: () => { Ui.lock(); Quickshell.execDetached(["systemctl", "suspend"]); }
        },
        { n: "exit", k: "E", ask: true, art: "┌───┐ \n│  ─┼▶\n│   │ \n└───┘ ", run: () => Wm.quit() },
        {
            n: "reboot",
            k: "R",
            ask: true,
            art: " ╭──▶ \n │  ╷ \n ╵  │ \n ◀──╯ ",
            run: () => Quickshell.execDetached(["systemctl", "reboot"])
        },
        { n: "shut down", k: "D", ask: true, art: "  ╷   \n╭ │ ╮ \n│ ╵ │ \n╰───╯ ", run: () => Quickshell.execDetached(["systemctl", "poweroff"]) }]
    function go(i) {
        at = i;
        const a = acts[i];
        if (a.ask && armed !== i) { armed = i; return; }
        Ui.close();
        a.run();
    }
    Component.onCompleted: forceActiveFocus()
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Right || e.key === Qt.Key_Tab) { at = (at + 1) % acts.length; armed = -1; }
        else if (e.key === Qt.Key_Left || e.key === Qt.Key_Backtab) { at = (at + acts.length - 1) % acts.length; armed = -1; }
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) go(at);
        else { const i = acts.findIndex(a => a.k === e.text.toUpperCase()); if (i < 0) return; go(i); }
        e.accepted = true;
    }
    Row {
        anchors.centerIn: parent
        spacing: 12
        Repeater {
            model: root.acts
            Rectangle {
                id: tile
                required property var modelData
                required property int index
                readonly property bool here: root.at === index
                readonly property color tone: root.armed === index ? Look.alert : Look.accent
                width: 130; height: 160; radius: 9
                color: here ? Look.alpha(tone, 0.16) : "transparent"
                border.width: 1
                border.color: here ? tone : Look.alpha(Look.line, 0.7)
                Behavior on color { ColorAnimation { duration: Look.ms(140) } }
                Column {
                    anchors.centerIn: parent
                    spacing: 12
                    Glow {
                        text: tile.modelData.art
                        font.family: Look.font
                        px: Look.size + 1
                        color: tile.here ? tile.tone : Look.dim
                        strength: tile.here ? 1 : 0
                        anchors.horizontalCenter: parent.horizontalCenter
                    }
                    Tx {
                        text: root.armed === tile.index ? "sure?" : tile.modelData.n
                        color: tile.here ? tile.tone : Look.text
                        anchors.horizontalCenter: parent.horizontalCenter
                    }
                    Tx {
                        text: "[" + tile.modelData.k + "]"
                        color: Look.dim
                        px: Look.size - 2
                        anchors.horizontalCenter: parent.horizontalCenter
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: { if (root.at !== tile.index) root.armed = -1; root.at = tile.index; }
                    onClicked: root.go(tile.index)
                }
            }
        }
    }
}
