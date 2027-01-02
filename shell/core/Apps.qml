pragma Singleton
import Quickshell
import QtQuick

// Entries arrive one by one, so the menus only see the list once it settles.
Singleton {
    id: root
    property var list: []
    function wake() { settle.restart(); }
    readonly property int raw: DesktopEntries.applications.values.length
    onRawChanged: settle.restart()
    Timer {
        id: settle
        interval: 200
        onTriggered: root.list = DesktopEntries.applications.values.filter((a, i, all) =>
            !a.noDisplay && all.findIndex(b => !b.noDisplay && b.name === a.name && b.genericName === a.genericName) === i
        ).map(a => ({
            id: a.id,
            name: a.name,
            generic: a.genericName ?? "",
            words: (a.genericName ?? "") + " " + a.keywords.join(" "),
            icon: Quickshell.iconPath(a.icon, "application-x-executable"),
            command: a.command,
            dir: a.workingDirectory,
            terminal: a.runInTerminal
        }))
    }
}
