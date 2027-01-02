import Quickshell
import Quickshell.Io
import QtQuick
import qs.core
import qs.parts

Sheet {
    id: root
    implicitWidth: 980
    implicitHeight: 680
    title: "wallhaven"
    note: busy ? "searching…" : trouble || (pics.length + " of " + total)
    hints: "tab search or grid ── ↵ download and apply ── esc close"
    property var pics: []
    property int total: 0
    property int page: 1
    property bool busy: false
    property string trouble: ""
    property int ticket: 0
    function search(more) {
        if (busy && more) return;
        page = more ? page + 1 : 1;
        const mine = ++ticket, q = field.text.trim(), x = new XMLHttpRequest();
        busy = true;
        trouble = "";
        x.onreadystatechange = () => {
            if (x.readyState !== XMLHttpRequest.DONE || mine !== ticket) return;
            busy = false;
            if (x.status !== 200) { trouble = x.status === 429 ? "too many searches, wait a bit" : "no answer"; return; }
            const d = JSON.parse(x.responseText);
            total = d.meta.total;
            const got = d.data.map(p => ({ id: p.id, url: p.path, thumb: p.thumbs.large, path: "" }));
            pics = more ? pics.concat(got) : got;
            if (!more) grid.reset();
        };
        x.open("GET", "https://wallhaven.cc/api/v1/search?categories=110&purity=100&atleast=1920x1080&ratios=landscape&page=" + page
            + (q ? "&sorting=relevance&q=" + encodeURIComponent(q) : "&sorting=toplist&topRange=1M"));
        x.send();
    }
    Process {
        id: fetch
        property string dest: ""
        onExited: code => {
            if (code === 0) Quickshell.execDetached([Look.repo + "/bin/fosforo", "wallpaper", dest]);
            root.trouble = code === 0 ? "applied" : "download failed";
        }
    }
    Component.onCompleted: { field.forceActiveFocus(); search(false); }
    Timer { id: wait; interval: 450; onTriggered: root.search(false) }
    Field {
        id: field
        width: parent.width
        hint: "search: city, forest, retro…"
        onTextChanged: wait.restart()
        onKeyed: e => {
            if (e.key === Qt.Key_Tab || e.key === Qt.Key_Down) grid.forceActiveFocus();
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.search(false);
            else return;
            e.accepted = true;
        }
    }
    WallGrid {
        id: grid
        anchors { fill: parent; topMargin: 42 }
        items: root.pics
        onAtYEndChanged: if (atYEnd && count > 0 && count < root.total) root.search(true)
        onPick: it => {
            if (fetch.running) return;
            root.trouble = "downloading " + it.id + "…";
            const dir = (Look.get("wallpaper_dir") ?? "").replace(/^~/, Look.home);
            fetch.dest = dir + "/" + it.url.split("/").pop();
            fetch.command = [
                "sh",
                "-c",
                'mkdir -p "$2" && { [ -s "$3" ] || { curl -sfL -m 90 -o "$3.part" "$1" && mv "$3.part" "$3"; }; }',
                "sh",
                it.url,
                dir,
                fetch.dest
            ];
            fetch.running = true;
        }
        Keys.onPressed: e => {
            if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) { field.forceActiveFocus(); e.accepted = true; } else key(e);
        }
    }
}
