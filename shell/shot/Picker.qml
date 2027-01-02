import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.core
import qs.parts

// The frozen screen. What gets picked lights up and flies to the corner.
LazyLoader {
    id: root
    required property var modelData
    active: Shots.picking && (Shots.mode === "area" || Shots.place === modelData.name)
    PanelWindow {
        id: win
        screen: root.modelData
        WlrLayershell.namespace: "fosforo-shot"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: taken ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        mask: taken ? nothing : null
        Region { id: nothing }

        property bool taken: false
        property bool flown: false
        property bool held: false
        property point from
        property point to
        readonly property bool some: taken || held
        readonly property rect sel: Qt.rect(
            Math.min(from.x, to.x),
            Math.min(from.y, to.y),
            Math.abs(to.x - from.x),
            Math.abs(to.y - from.y)
        )
        readonly property real k: frozen.sourceSize.width / Math.max(1, width)
        readonly property rect goal: Shots.rest(sel.width, sel.height, width, height)

        // The window is born small, so the whole screen waits for its real size.
        readonly property bool settled: frozen.status === Image.Ready && width === screen?.width && height === screen?.height
        onSettledChanged: if (settled && Shots.mode === "screen") Qt.callLater(all)
        function all() { from = Qt.point(0, 0); to = Qt.point(width, height); accept(); }
        function accept() {
            if (taken || sel.width < 4 || sel.height < 4) return;
            taken = true;
            Shots.crop(
                root.modelData.name,
                Math.round(sel.x * k),
                Math.round(sel.y * k),
                Math.round(sel.width * k),
                Math.round(sel.height * k)
            );
            fly.start();
        }
        function land() { if (flown && Shots.path) { Shots.show(Shots.path, "copied"); leave.start(); } }
        Connections { target: Shots; function onPathChanged() { win.land(); } }
        // The thumbnail needs a moment to be on screen.
        Timer { id: leave; interval: 90; onTriggered: Shots.done() }

        Image {
            id: frozen
            anchors.fill: parent
            source: Shots.dir ? Shots.url(Shots.dir + "/" + root.modelData.name + ".ppm") : ""
            cache: false
            visible: !win.taken
            onStatusChanged: if (status === Image.Error) Shots.done()
        }
        // Everything outside the selection goes dark.
        Item {
            id: veil
            anchors.fill: parent
            opacity: win.taken ? 0 : shade
            property real shade: 0
            NumberAnimation on shade { from: 0; to: 1; duration: Look.ms(160) }
            Behavior on opacity { enabled: win.taken; NumberAnimation { duration: Look.ms(200) } }
            component Dark: Rectangle { color: Look.alpha(Look.bg, 0.62) }
            readonly property rect r: win.some ? win.sel : Qt.rect(0, 0, 0, 0)
            Dark { width: parent.width; height: veil.r.y }
            Dark { y: veil.r.y + veil.r.height; width: parent.width; height: parent.height - y }
            Dark { y: veil.r.y; width: veil.r.x; height: veil.r.height }
            Dark { y: veil.r.y; x: veil.r.x + veil.r.width; width: parent.width - x; height: veil.r.height }
        }
        component Hair: Rectangle { color: Look.alpha(Look.accent, 0.45); visible: !win.some && mouse.containsMouse }
        Hair { x: Math.round(mouse.mouseX); width: 1; height: parent.height }
        Hair { y: Math.round(mouse.mouseY); height: 1; width: parent.width }

        // Light around the selection, brighter at the corners.
        Item {
            visible: win.held && !win.taken
            x: win.sel.x; y: win.sel.y; width: win.sel.width; height: win.sel.height
            Repeater {
                model: 3
                Rectangle {
                    required property int index
                    anchors.fill: parent
                    anchors.margins: -1 - index * 2
                    color: "transparent"
                    radius: index * 2
                    border.width: index ? 2 : 1
                    border.color: Look.alpha(Look.accent, index ? 0.34 * Look.glow / index : 0.9)
                }
            }
            Repeater {
                model: 4
                Item {
                    required property int index
                    readonly property real arm: Math.min(18, parent.width / 3, parent.height / 3)
                    x: index % 2 ? parent.width + 2 : -2
                    y: index > 1 ? parent.height + 2 : -2
                    Rectangle {
                        color: Look.accent
                        height: 3
                        width: parent.arm
                        x: parent.index % 2 ? -width : 0
                        y: parent.index > 1 ? -3 : 0
                    }
                    Rectangle {
                        color: Look.accent
                        width: 3
                        height: parent.arm
                        x: parent.index % 2 ? -3 : 0
                        y: parent.index > 1 ? -height : 0
                    }
                }
            }
        }
        Pill {
            visible: !win.taken
            color: Look.alpha(Look.bg, 0.94)
            implicitHeight: 28
            x: win.held
                ? Math.max(8, Math.min(win.width - width - 8, win.sel.x + win.sel.width - width))
                : Math.round((win.width - width) / 2)
            y: !win.held ? win.height - 76
                : win.sel.y + win.sel.height + 46 < win.height ? win.sel.y + win.sel.height + 12
                : win.sel.y + win.sel.height - height - 12
            Tx {
                height: parent.height
                px: Look.size - 1
                text: win.held
                    ? Math.round(win.sel.width * win.k) + " × " + Math.round(win.sel.height * win.k)
                    : "drag to select, enter for the whole screen"
            }
        }

        // The picked piece: a line of light runs over it, then it goes to its corner.
        ShaderEffectSource {
            id: piece
            property real t: 0
            visible: win.taken
            sourceItem: frozen
            sourceRect: win.sel
            live: false
            function mix(a, b) { return a + (b - a) * t; }
            x: mix(win.sel.x, win.goal.x); y: mix(win.sel.y, win.goal.y)
            width: mix(win.sel.width, win.goal.width); height: mix(win.sel.height, win.goal.height)
            Rectangle {
                id: flash
                anchors.fill: parent
                color: Look.accent
                opacity: 0
            }
            Rectangle {
                id: ray
                property real t: 0
                width: parent.width
                height: Math.min(90, parent.height * 0.5)
                y: (parent.height + height) * t - height
                visible: t > 0 && t < 1
                clip: true
                gradient: Gradient {
                    GradientStop { position: 0; color: Look.alpha(Look.accent, 0) }
                    GradientStop { position: 0.97; color: Look.alpha(Look.accent, 0.4) }
                    GradientStop { position: 1; color: Look.text }
                }
            }
            layer.enabled: true
            Rectangle { anchors.fill: parent; color: "transparent"; border.width: 1; border.color: Look.alpha(Look.accent, 0.7) }
        }
        SequentialAnimation {
            id: fly
            ParallelAnimation {
                NumberAnimation {
                    target: flash
                    property: "opacity"
                    from: 0.5
                    to: 0
                    duration: Look.ms(240)
                    easing.type: Easing.OutCubic
                }
                NumberAnimation { target: ray; property: "t"; from: 0; to: 1; duration: Look.ms(260) }
            }
            NumberAnimation { target: piece; property: "t"; to: 1; duration: Look.ms(340); easing.type: Easing.InOutCubic }
            ScriptAction { script: { win.flown = true; win.land(); } }
        }

        Item {
            focus: true
            Keys.onEscapePressed: Shots.done()
            Keys.onReturnPressed: win.all()
            Keys.onEnterPressed: win.all()
            Keys.onSpacePressed: mouse.carry = true
            Keys.onReleased: e => { if (e.key === Qt.Key_Space && !e.isAutoRepeat) mouse.carry = false; }
        }
        MouseArea {
            id: mouse
            property bool carry: false
            property point last
            anchors.fill: parent
            hoverEnabled: true
            enabled: !win.taken
            cursorShape: Qt.CrossCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPressed: m => {
                if (m.button === Qt.RightButton) return Shots.done();
                win.from = win.to = last = Qt.point(m.x, m.y);
                win.held = true;
            }
            onPositionChanged: m => {
                if (!win.held) return;
                const x = Math.max(0, Math.min(width, m.x)), y = Math.max(0, Math.min(height, m.y));
                if (carry) win.from = Qt.point(win.from.x + x - last.x, win.from.y + y - last.y);
                win.to = Qt.point(x, y);
                last = Qt.point(x, y);
            }
            onReleased: { if (win.held) win.accept(); win.held = false; }
        }
    }
}
