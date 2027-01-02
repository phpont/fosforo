import QtQuick
import qs.core

FocusScope {
    id: root
    property alias text: input.text
    property string hint: ""
    property bool secret: false
    signal accepted
    signal keyed(var event)
    implicitHeight: 34
    function clear() { input.text = ""; }
    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10
        Glow { text: "▸"; font.family: Look.font; px: Look.size + 2 }
        Item {
            width: root.width - 40
            height: input.height
            TextInput {
                id: input
                focus: true
                width: parent.width
                clip: true
                color: Look.text
                selectionColor: Look.accent
                selectedTextColor: Look.onAccent
                font.family: Look.font
                font.pixelSize: Look.size + 1
                echoMode: root.secret ? TextInput.Password : TextInput.Normal
                passwordCharacter: "█"
                cursorDelegate: Rectangle {
                    width: 9
                    color: Look.accent
                    SequentialAnimation on opacity {
                        running: input.activeFocus
                        loops: 20
                        PropertyAnimation { to: 1; duration: 0 }
                        PauseAnimation { duration: 550 }
                        PropertyAnimation { to: 0.15; duration: 0 }
                        PauseAnimation { duration: 450 }
                        onStopped: parent.opacity = 1
                    }
                }
                Keys.onPressed: e => root.keyed(e)
                onAccepted: root.accepted()
            }
            Tx {
                visible: input.text === ""
                text: root.hint
                color: Look.dim
                x: 14
                px: Look.size
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
}
