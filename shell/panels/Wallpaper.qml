import Quickshell
import Quickshell.Io
import QtQuick
import qs.core
import qs.parts

Sheet {
    id: root
    implicitWidth: 980
    implicitHeight: 640
    title: "wallpapers"
    note: grid.count + " images"
    hints: "↵ apply ── F1 to F6 mood ── w wallhaven ── esc close"
    property var pics: []
    Process {
        running: true
        command: [Look.repo + "/bin/fosforo", "thumbs"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.pics = text.split("\n").filter(l => l).map(l => {
                    const [p, t] = l.split("\t");
                    return { path: p, thumb: "file://" + t.split("/").map(encodeURIComponent).join("/") };
                });
                Qt.callLater(() => {
                    grid.currentIndex = Math.max(0, root.pics.findIndex(p => p.path === Look.wallpaper));
                    grid.positionViewAtIndex(grid.currentIndex, GridView.Contain);
                });
            }
        }
    }
    Component.onCompleted: grid.forceActiveFocus()
    WallGrid {
        id: grid
        anchors { fill: parent; bottomMargin: 42 }
        focus: true
        items: root.pics
        current: Look.wallpaper
        onPick: it => Quickshell.execDetached([Look.repo + "/bin/fosforo", "wallpaper", it.path])
        Keys.onPressed: e => {
            if (e.key >= Qt.Key_F1 && e.key <= Qt.Key_F6) { moods.pick(e.key - Qt.Key_F1); e.accepted = true; }
            else if (e.key === Qt.Key_W) { Ui.open("wallhaven"); e.accepted = true; }
            else key(e);
        }
    }
    Moods { id: moods; anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } }
}
