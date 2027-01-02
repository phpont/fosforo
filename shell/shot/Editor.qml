import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.core
import qs.parts

// Draw on a screenshot. Everything lives in picture pixels, so it is saved at full size.
LazyLoader {
    active: Shots.editing !== ""
    PanelWindow {
        id: win
        screen: Quickshell.screens.find(s => s.name === Shots.place) ?? Quickshell.screens[0]
        WlrLayershell.namespace: "fosforo-editor"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        BackgroundEffect.blurRegion: Look.blur ? whole : null
        Region { id: whole; item: back }

        readonly property var tools: [["arrow", "󰁜"], ["box", "󰝣"], ["pen", "󰏫"], ["marker", "󰙒"], ["blur", "󰂵"], ["text", "󰊄"]]
        readonly property var tones: [Look.alert, Look.accent, Look.warn, Look.ok, Look.text]
        property string tool: "arrow"
        property int tone: 0
        property int thick: 1
        property var marks: []
        property var undone: []
        property var draft: null
        property bool sure: false
        property bool saving: false
        // Bigger pictures get bigger strokes, or they vanish when seen whole.
        readonly property real unit: Math.max(1, Math.max(pic.implicitWidth, pic.implicitHeight) / 1920)
        readonly property real size: [3, 5, 9][thick] * unit

        function add(m) { marks = marks.concat([m]); undone = []; }
        function undo() {
            if (draft || !marks.length) return;
            undone = undone.concat([marks[marks.length - 1]]);
            marks = marks.slice(0, -1);
        }
        function redo() {
            if (draft || !undone.length) return;
            marks = marks.concat([undone[undone.length - 1]]);
            undone = undone.slice(0, -1);
        }
        function make(pts, text) { return { kind: tool, tone: String(tones[tone]), size: size, pts: pts, text: text ?? "" }; }
        function write() {
            if (!pen.visible) return;
            if (pen.text.trim()) add(make([Qt.point(pen.x, pen.y)], pen.text));
            pen.visible = false; pen.text = "";
            keys.forceActiveFocus();
        }
        function save() {
            write();
            if (saving) return;
            if (!marks.length) { Shots.editing = ""; return; }
            saving = true;
            const out = Shots.editing.replace(/( edited [\d-]+)?\.\w+$/, "") + " edited " + Qt.formatTime(new Date(), "HH-mm-ss") + ".png";
            const ok = sheet.grabToImage(r => {
                saving = false;
                if (r.saveToFile(out)) Shots.edited(out); else Ui.flash("󰀦", "failed", 0);
            }, Qt.size(sheet.width, sheet.height));
            if (!ok) saving = false;
        }
        function quit() {
            if (marks.length && !sure) { sure = true; calm.restart(); return; }
            Shots.editing = "";
        }
        Timer { id: calm; interval: 2500; onTriggered: win.sure = false }

        Rectangle {
            id: back
            anchors.fill: parent
            color: Look.alpha(Look.bg, 0.86)
            opacity: 0
            NumberAnimation on opacity { to: 1; duration: Look.ms(180) }
            MouseArea { anchors.fill: parent; onClicked: win.write() }
        }

        Item {
            id: view
            readonly property real fit: Math.min(
                2,
                (win.width - 120) / Math.max(1, sheet.width),
                (win.height - 170) / Math.max(1, sheet.height)
            )
            width: sheet.width; height: sheet.height
            scale: fit
            transformOrigin: Item.TopLeft
            x: Math.round((win.width - width * fit) / 2)
            y: Math.round((win.height - 84 - height * fit) / 2)
            opacity: back.opacity
            Rectangle {
                anchors.fill: parent
                anchors.margins: -border.width
                color: "transparent"
                border.width: 1 / view.fit
                border.color: Look.alpha(Look.accent, 0.6)
            }
            Item {
                id: sheet
                width: pic.implicitWidth; height: pic.implicitHeight
                clip: true
                Image { id: pic; source: Shots.url(Shots.editing); cache: false; mipmap: true }
                component Blur: ShaderEffectSource {
                    property var m
                    readonly property real block: Math.max(14, (m?.size ?? 5) * 4)
                    readonly property var a: m?.pts[0] ?? Qt.point(0, 0)
                    readonly property var b: m?.pts[m.pts.length - 1] ?? Qt.point(0, 0)
                    x: Math.round(Math.max(0, Math.min(a.x, b.x)))
                    y: Math.round(Math.max(0, Math.min(a.y, b.y)))
                    width: Math.max(1, Math.round(Math.min(sheet.width, Math.max(a.x, b.x))) - x)
                    height: Math.max(1, Math.round(Math.min(sheet.height, Math.max(a.y, b.y))) - y)
                    sourceItem: pic
                    sourceRect: Qt.rect(x, y, width, height)
                    textureSize: Qt.size(Math.max(1, Math.round(width / block)), Math.max(1, Math.round(height / block)))
                    smooth: false
                }
                // Blurs stay under everything else, whatever the order.
                Repeater {
                    model: ScriptModel { values: win.marks.filter(m => m.kind === "blur") }
                    Blur { required property var modelData; m: modelData }
                }
                Loader { active: win.draft?.kind === "blur"; sourceComponent: Blur { m: win.draft } }
                Repeater {
                    model: ScriptModel { values: win.marks.filter(m => m.kind !== "blur") }
                    Mark { required property var modelData; m: modelData }
                }
                Mark { m: win.draft?.kind === "blur" ? null : win.draft; visible: !!win.draft }
            }
            MouseArea {
                // Reaches past the picture, so things at its very edge are easy to catch.
                readonly property real extra: 50 / view.fit
                function at(m) {
                    return Qt.point(Math.max(0, Math.min(sheet.width, m.x - extra)), Math.max(0, Math.min(sheet.height, m.y - extra)));
                }
                anchors.fill: parent
                anchors.margins: -extra
                cursorShape: win.tool === "text" ? Qt.IBeamCursor : Qt.CrossCursor
                preventStealing: true
                onPressed: m => {
                    win.sure = false;
                    if (win.tool === "text") {
                        if (pen.visible) return win.write();
                        const t = at(m); pen.x = t.x; pen.y = t.y - pen.height / 2; pen.visible = true;
                        pen.forceActiveFocus();
                    } else win.draft = win.make([at(m)]);
                }
                onPositionChanged: m => {
                    if (!win.draft) return;
                    const p = win.draft.pts, a = p[0], z = p[p.length - 1];
                    let x = at(m).x, y = at(m).y;
                    const loose = win.tool === "pen" || win.tool === "marker";
                    if (m.modifiers & Qt.ShiftModifier) {
                        const dx = x - a.x, dy = y - a.y, s = Math.max(Math.abs(dx), Math.abs(dy));
                        if (win.tool === "box" || win.tool === "blur") { x = a.x + Math.sign(dx) * s; y = a.y + Math.sign(dy) * s; }
                        else if (Math.abs(dx) > Math.abs(dy)) y = a.y; else x = a.x;
                    }
                    if (loose && !(m.modifiers & Qt.ShiftModifier)) {
                        if (Math.hypot(x - z.x, y - z.y) * view.fit < 3) return;
                        win.draft = Object.assign({}, win.draft, { pts: p.concat([Qt.point(x, y)]) });
                    } else win.draft = Object.assign({}, win.draft, { pts: [a, Qt.point(x, y)] });
                }
                onReleased: {
                    const d = win.draft;
                    win.draft = null;
                    if (!d || d.pts.length < 2) return;
                    const a = d.pts[0], b = d.pts[d.pts.length - 1];
                    if (d.pts.length > 2 || Math.hypot(b.x - a.x, b.y - a.y) > 4) win.add(d);
                }
                onCanceled: win.draft = null
                onWheel: w => win.thick = Math.max(0, Math.min(2, win.thick + (w.angleDelta.y > 0 ? 1 : -1)))
            }
            TextInput {
                id: pen
                visible: false
                color: win.tones[win.tone]
                font.family: Look.font
                font.bold: true
                font.pixelSize: win.size * 5
                selectByMouse: true
                onAccepted: win.write()
                Keys.onEscapePressed: { text = ""; win.write(); }
                Rectangle {
                    anchors { fill: parent; margins: -4 }
                    z: -1
                    color: Look.alpha(Look.bg, 0.7)
                    border.width: 1
                    border.color: Look.alpha(Look.accent, 0.6)
                    radius: 4
                }
            }
        }

        Item {
            id: keys
            focus: true
            Keys.onPressed: e => {
                const ctrl = e.modifiers & Qt.ControlModifier, i = e.key - Qt.Key_1;
                e.accepted = true;
                if (e.key === Qt.Key_Escape) win.quit();
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || (ctrl && (e.key === Qt.Key_S || e.key === Qt.Key_C))) win.save();
                else if (ctrl && (e.key === Qt.Key_Y || (e.key === Qt.Key_Z && e.modifiers & Qt.ShiftModifier))) win.redo();
                else if (ctrl && e.key === Qt.Key_Z) win.undo();
                else if (e.key === Qt.Key_Tab) win.tone = (win.tone + 1) % win.tones.length;
                else if (i >= 0 && i < win.tools.length) win.tool = win.tools[i][0];
                else e.accepted = false;
            }
        }

        Pill {
            id: bar
            anchors.horizontalCenter: parent.horizontalCenter
            y: win.height - 92
            implicitHeight: 46
            spacing: 22
            opacity: back.opacity
            component Key: Item {
                id: key
                property alias icon: glyph.text
                property bool on: false
                property bool ready: true
                property string tag: ""
                signal hit
                width: 34; height: 46
                Glow {
                    id: glyph
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: key.tag ? -4 : 0
                    font.family: Look.font
                    px: Look.size + 5
                    strength: key.on ? 1 : 0
                    color: key.on ? Look.accent : near.containsMouse && key.ready ? Look.text : Look.dim
                    opacity: key.ready ? 1 : 0.35
                }
                Tx {
                    visible: key.tag !== ""
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 29
                    px: Look.size - 4
                    text: key.tag
                    color: key.on ? Look.accent : Look.dim
                }
                MouseArea { id: near; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: key.hit() }
            }
            Row {
                spacing: 4
                Repeater {
                    model: win.tools
                    Key {
                        required property var modelData
                        required property int index
                        icon: modelData[1]
                        tag: String(index + 1)
                        on: win.tool === modelData[0]
                        onHit: { win.write(); win.tool = modelData[0]; }
                    }
                }
            }
            Row {
                opacity: win.tool === "blur" ? 0.3 : 1
                Repeater {
                    model: win.tones
                    Item {
                        required property color modelData
                        required property int index
                        width: 26; height: 46
                        Rectangle {
                            anchors.centerIn: parent
                            width: win.tone === parent.index ? 18 : 12
                            height: width
                            radius: width / 2
                            color: parent.modelData
                            Behavior on width { NumberAnimation { duration: Look.ms(140); easing.type: Easing.OutBack } }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.tone = parent.index }
                    }
                }
            }
            Row {
                Repeater {
                    model: 3
                    Item {
                        required property int index
                        width: 26; height: 46
                        Rectangle {
                            anchors.centerIn: parent
                            width: 18
                            height: [2, 4, 8][parent.index]
                            radius: height / 2
                            color: win.thick === parent.index ? Look.accent : Look.dim
                            opacity: win.thick === parent.index ? 1 : 0.6
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.thick = parent.index }
                    }
                }
            }
            Row {
                spacing: 4
                Key { icon: "󰕌"; ready: win.marks.length > 0; onHit: win.undo() }
                Key { icon: "󰑎"; ready: win.undone.length > 0; onHit: win.redo() }
                Key { icon: "󰄬"; on: win.marks.length > 0; onHit: win.save() }
            }
        }
        Tx {
            anchors.horizontalCenter: parent.horizontalCenter
            y: win.height - 36
            px: Look.size - 2
            color: win.sure ? Look.warn : Look.dim
            text: win.sure
                ? "esc again throws the drawing away"
                : "enter saves and copies, esc leaves, wheel changes size, tab changes color"
        }
    }
}
