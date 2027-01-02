pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Everything the shell knows about the compositor lives here.
Singleton {
    id: root
    property var workspaces: []
    property var windows: ({})
    property int focusedId: -1
    property bool overview: false
    property bool known: false
    property int lastFocused: -1
    signal switched(string output, int dir)
    signal captured(string path)
    signal refocused(string output, int dir)
    readonly property var focused: windows[focusedId] ?? null
    readonly property string output: (workspaces.find(w => w.is_focused) ?? {}).output ?? ""
    readonly property bool online: stream.connected

    function on(name) { return workspaces.filter(w => w.output === name).sort((a, b) => a.idx - b.idx); }
    function empty(name) {
        const w = workspaces.find(w => w.output === name && w.is_active);
        return online && known && !!w && count(w.id) === 0;
    }
    function count(wsId) { return Object.values(windows).filter(w => w.workspace_id === wsId).length; }
    function action(args) { Quickshell.execDetached(["niri", "msg", "action"].concat(args)); }
    // Started by the compositor, so apps get the session environment and not the shell's.
    function launch(cmd) { action(["spawn", "--"].concat(cmd)); }
    function focusWorkspace(idx) { action(["focus-workspace", String(idx)]); }
    function screensOff() { action(["power-off-monitors"]); }
    function quit() { action(["quit", "--skip-confirmation"]); }

    function handle(e) {
        if (e.WorkspacesChanged) workspaces = e.WorkspacesChanged.workspaces;
        else if (e.WorkspaceActivated) {
            const a = e.WorkspaceActivated, t = workspaces.find(w => w.id === a.id);
            const from = t ? workspaces.find(w => w.output === t.output && w.is_active) : null;
            if (from && from.id !== t.id) switched(t.output, t.idx > from.idx ? 1 : -1);
            if (t) workspaces = workspaces.map(w => Object.assign({}, w, {
                is_active: w.output === t.output ? w.id === a.id : w.is_active,
                is_focused: a.focused ? w.id === a.id : w.is_focused
            }));
        } else if (e.WorkspaceUrgencyChanged) {
            const u = e.WorkspaceUrgencyChanged;
            workspaces = workspaces.map(w => w.id === u.id ? Object.assign({}, w, { is_urgent: u.urgent }) : w);
        } else if (e.WindowsChanged) {
            const m = {};
            e.WindowsChanged.windows.forEach(w => { m[w.id] = w; if (w.is_focused) focusedId = lastFocused = w.id; });
            windows = m;
            known = true;
        } else if (e.WindowOpenedOrChanged) {
            const w = e.WindowOpenedOrChanged.window, m = Object.assign({}, windows);
            // A new window already has its own animation.
            if (w.is_focused && !windows[w.id]) lastFocused = w.id;
            m[w.id] = w;
            windows = m;
            if (w.is_focused) focusedId = w.id;
        } else if (e.WindowClosed) {
            const m = Object.assign({}, windows);
            delete m[e.WindowClosed.id];
            windows = m;
        } else if (e.WindowLayoutsChanged) {
            e.WindowLayoutsChanged.changes.forEach(c => { if (windows[c[0]]) windows[c[0]].layout = c[1]; });
        } else if (e.WindowFocusChanged) {
            focusedId = e.WindowFocusChanged.id ?? -1;
            // Menus take the focus away for a moment, so the last real window is what counts.
            if (focusedId < 0) return;
            const a = windows[lastFocused],
                b = windows[focusedId],
                p = a?.layout?.pos_in_scrolling_layout,
                q = b?.layout?.pos_in_scrolling_layout;
            if (a && b && a.id !== b.id && a.workspace_id === b.workspace_id)
                refocused(
                    workspaces.find(w => w.id === b.workspace_id)?.output ?? "",
                    p && q ? (q[0] - p[0] || q[1] - p[1]) < 0 ? -1 : 1 : 1
                );
            lastFocused = focusedId;
        }
        if (e.ScreenshotCaptured) captured(e.ScreenshotCaptured.path ?? "");
        if (e.OverviewOpenedOrClosed) overview = e.OverviewOpenedOrClosed.is_open;
    }

    Socket {
        id: stream
        path: Quickshell.env("NIRI_SOCKET") ?? ""
        connected: path !== ""
        onConnectedChanged: if (connected) { write('"EventStream"\n'); flush(); } else retry.start()
        parser: SplitParser {
            onRead: line => { try { root.handle(JSON.parse(line)); } catch (err) { console.warn("niri:", err); } }
        }
    }
    Timer { id: retry; interval: 2000; onTriggered: stream.connected = true }
}
