import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.core
import qs.parts

// What was just taken. Click to draw on it.
PanelWindow {
    id: root
    readonly property bool on: Shots.mini && !Ui.locked
    readonly property rect spot: Shots.rest(pic.implicitWidth || 16, pic.implicitHeight || 9, 0, 0)
    screen: Quickshell.screens.find(s => s.name === Shots.place) ?? Quickshell.screens[0]
    visible: (on || away.running) && !Shots.hush
    WlrLayershell.namespace: "fosforo-mini"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    anchors { bottom: true; right: true }
    margins { bottom: 20; right: 20 }
    implicitWidth: spot.width + 16
    implicitHeight: spot.height + 46
    color: "transparent"
    BackgroundEffect.blurRegion: Look.blur && on ? blurs : null
    Region { id: blurs; item: card; radius: Look.radius + 2 }
    onOnChanged: if (on) { away.stop(); card.x = 0; card.opacity = 1; } else if (visible) away.restart()

    Rectangle {
        id: card
        width: root.width; height: root.height
        radius: Look.radius + 2
        color: Look.glass
        border.width: 1
        border.color: Look.alpha(Look.accent, over.hovered ? 0.8 : 0.4)
        Behavior on border.color { ColorAnimation { duration: Look.ms(160) } }
        ParallelAnimation {
            id: away
            NumberAnimation { target: card; property: "x"; to: 60; duration: Look.ms(200); easing.type: Easing.InCubic }
            NumberAnimation { target: card; property: "opacity"; to: 0; duration: Look.ms(200) }
        }
        Image {
            id: pic
            x: 8; y: 8
            width: root.spot.width; height: root.spot.height
            source: Shots.url(Shots.path)
            fillMode: Image.PreserveAspectFit
            cache: false
            smooth: true
            mipmap: true
        }
        TapHandler { onTapped: Shots.edit() }
        HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
        Tx {
            x: 12; y: root.height - 34; height: 30
            visible: !over.hovered
            px: Look.size - 2
            text: Shots.said
            color: Look.accent
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.height - 34; height: 30
            visible: over.hovered
            component Act: Item {
                id: act
                property alias icon: glyph.text
                signal hit
                width: 28; height: 30
                Tx { id: glyph; anchors.centerIn: parent; px: Look.size + 2; color: spot.containsMouse ? Look.accent : Look.dim }
                MouseArea { id: spot; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: act.hit() }
            }
            Act { icon: "󰏫"; onHit: Shots.edit() }
            Act { icon: "󰝰"; onHit: Shots.folder() }
            Act { icon: "󰩺"; onHit: Shots.trash() }
            Act { icon: "󰅖"; onHit: Shots.mini = false }
        }
        Timer { interval: 6000; running: root.on && !over.hovered; onTriggered: Shots.mini = false }
    }
}
