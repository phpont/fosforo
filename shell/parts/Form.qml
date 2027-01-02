import QtQuick
import qs.core

// Field: { id, label, value, hint, secret, optional, choices: [[value, text]], button, when(v) }
FocusScope {
    id: root
    property var fields: []
    property var v: ({})
    property int at: 0
    property bool reveal: false
    signal submitted
    implicitHeight: col.height

    function open(list) {
        const m = {};
        list.forEach(f => m[f.id] = f.value ?? "");
        reveal = false;
        v = m;
        fields = list;
        at = Math.max(0, list.findIndex(f => !f.choices && !m[f.id]));
        Qt.callLater(grab);
    }
    function grab() { lines.itemAt(at)?.grab(); }
    function put(id, value) { if (v[id] !== value) v = Object.assign({}, v, { [id]: value }); }
    function shown(f) { return !f.when || f.when(v); }
    function step(d) {
        let i = at;
        do { i = (i + d + fields.length) % fields.length; } while (!shown(fields[i]) && i !== at);
        at = i;
        grab();
    }
    function turn(f, d) {
        const i = f.choices.findIndex(c => c[0] === v[f.id]);
        put(f.id, f.choices[(i + d + f.choices.length) % f.choices.length][0]);
    }
    function enter() {
        const f = fields[at];
        if (f.choices) return turn(f, 1);
        const next = fields.findIndex((g, i) => i > at && shown(g) && !g.choices && !g.button && !g.optional && !v[g.id]);
        if (f.button || next < 0) submitted(); else { at = next; grab(); }
    }
    function key(e) {
        const f = fields[at];
        if (e.key === Qt.Key_Down || (e.key === Qt.Key_Tab && !(e.modifiers & Qt.ShiftModifier))) step(1);
        else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) step(-1);
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) enter();
        else if (e.key === Qt.Key_F2) reveal = !reveal;
        else if (f?.choices && (e.key === Qt.Key_Right || e.key === Qt.Key_Space)) turn(f, 1);
        else if (f?.choices && e.key === Qt.Key_Left) turn(f, -1);
        else return;
        e.accepted = true;
    }
    Column {
        id: col
        width: parent.width
        Repeater {
            id: lines
            model: root.fields
            FocusScope {
                id: line
                required property var modelData
                required property int index
                readonly property bool here: root.at === index
                function grab() { if (input.visible) input.forceActiveFocus(); else line.forceActiveFocus(); }
                visible: root.shown(modelData)
                width: root.width
                height: 34
                Keys.onPressed: e => root.key(e)
                Rectangle {
                    visible: line.here
                    anchors { fill: parent; margins: 1 }
                    radius: 6
                    color: Look.alpha(Look.accent, 0.17)
                    border.width: 1
                    border.color: Look.alpha(Look.accent, 0.45)
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: input.visible ? Qt.IBeamCursor : Qt.PointingHandCursor
                    onClicked: { root.at = line.index; line.grab(); if (!input.visible) root.enter(); }
                }
                Tx { x: 10; text: "▸"; color: Look.accent; visible: line.here; anchors.verticalCenter: parent.verticalCenter }
                Tx {
                    x: 30
                    text: line.modelData.label
                    color: line.modelData.button ? Look.accent : line.here ? Look.text : Look.dim
                    anchors.verticalCenter: parent.verticalCenter
                }
                Tx {
                    visible: !!line.modelData.choices
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    text: "[ " + (line.modelData.choices?.find(c => c[0] === root.v[line.modelData.id])?.[1] ?? "") + " ]"
                    color: line.here ? Look.accent : Look.dim
                    px: Look.size - 1
                }
                TextInput {
                    id: input
                    visible: !line.modelData.choices && !line.modelData.button
                    anchors { left: parent.left; leftMargin: 150; right: eye.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    clip: true
                    color: Look.text
                    selectionColor: Look.accent
                    selectedTextColor: Look.onAccent
                    selectByMouse: true
                    font.family: Look.font
                    font.pixelSize: Look.size
                    echoMode: line.modelData.secret && !root.reveal ? TextInput.Password : TextInput.Normal
                    passwordCharacter: "█"
                    inputMethodHints: line.modelData.secret ? Qt.ImhSensitiveData | Qt.ImhNoPredictiveText : Qt.ImhNone
                    cursorDelegate: Rectangle { width: 8; color: Look.accent; visible: input.activeFocus; opacity: 0.8 }
                    Component.onCompleted: text = line.modelData.value ?? ""
                    onTextEdited: root.put(line.modelData.id, text)
                    onActiveFocusChanged: if (activeFocus) root.at = line.index
                    Keys.onPressed: e => root.key(e)
                    Tx {
                        visible: input.text === ""
                        x: 12
                        text: line.modelData.hint ?? ""
                        color: Look.dim
                        px: Look.size - 1
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                Tx {
                    id: eye
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    width: visible ? implicitWidth : 0
                    visible: !!line.modelData.secret
                    text: root.reveal ? "hide" : "show"
                    color: Look.dim
                    px: Look.size - 2
                    MouseArea {
                        anchors { fill: parent; margins: -8 }
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.reveal = !root.reveal
                    }
                }
            }
        }
    }
}
