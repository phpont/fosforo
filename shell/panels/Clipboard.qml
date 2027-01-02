import Quickshell
import Quickshell.Io
import QtQuick
import qs.core
import qs.parts

Sheet {
    id: root
    implicitWidth: 760
    implicitHeight: 74 + list.height + 30
    title: "clipboard"
    note: list.count + " items"
    hints: "↵ copy ── del delete ── esc close"
    property var items: []
    Process {
        id: load
        running: true
        command: ["cliphist", "list"]
        stdout: StdioCollector { onStreamFinished: root.items = text.split("\n").filter(l => l).slice(0, 300) }
    }
    Column {
        width: parent.width
        spacing: 8
        Field {
            id: field
            width: parent.width; focus: true; hint: "filter"
            Component.onCompleted: forceActiveFocus()
            onTextChanged: list.reset()
            onKeyed: e => {
                const it = list.items[list.currentIndex];
                if (e.key === Qt.Key_Delete && it) {
                    Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" | cliphist delete', "sh", it.raw]);
                    root.items = root.items.filter(l => l !== it.raw);
                    e.accepted = true;
                } else list.key(e);
            }
        }
        Rows {
            id: list
            width: parent.width
            height: Math.min(12, Math.max(1, count)) * rowHeight
            items: root.items.filter(l => !field.text || l.toLowerCase().includes(field.text.toLowerCase())).slice(0, 80).map(l => {
                const body = l.slice(l.indexOf("\t") + 1), img = body.startsWith("[[ binary data");
                return {
                    key: l,
                    raw: l,
                    icon: img ? "󰋩" : "󰅌",
                    label: img ? body.replace(/\[\[ binary data |\]\]/g, "image ") : body.replace(/\s+/g, " ").slice(0, 90),
                    act: () => {
                        Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" | cliphist decode | wl-copy', "sh", l]);
                        Ui.close();
                    }
                };
            })
        }
    }
}
