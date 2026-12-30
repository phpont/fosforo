pragma Singleton
import Quickshell
import Quickshell.Services.Notifications
import QtQuick

Singleton {
    id: root
    property bool dnd: false
    property var popups: []
    readonly property var all: server.trackedNotifications.values.slice().reverse()
    function clear() { server.trackedNotifications.values.slice().forEach(n => n.dismiss()); }
    function hide(n) { popups = popups.filter(p => p !== n); }

    NotificationServer {
        id: server
        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: false
        imageSupported: true
        actionsSupported: true
        persistenceSupported: true
        onNotification: n => {
            // The thumbnail already says it.
            if (n.appName === "niri" && n.summary === "Screenshot captured") return;
            n.tracked = true;
            n.closed.connect(() => root.hide(n));
            if (!root.dnd || n.urgency === NotificationUrgency.Critical)
                root.popups = [n].concat(root.popups).slice(0, 4);
        }
    }
}
