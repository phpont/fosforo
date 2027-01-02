import Quickshell
import Quickshell.Io
import QtQuick
import qs.core
import qs.parts

Sheet {
    id: root
    implicitWidth: 680
    implicitHeight: 74 + list.height + 30
    title: "run"
    note: field.text.startsWith("=") ? "math" : field.text.startsWith(">") ? "command" : list.count + " items"
    hints: "↵ open ── = math ── > command ── esc close"
    property var uses: ({})
    readonly property var places: [
        ["󰤨", "Wi-Fi", "wifi"], ["󰂯", "Bluetooth", "bluetooth"], ["󰕾", "Audio", "audio"], ["󰋩", "Wallpapers", "wallpaper"],
        ["󰇚", "Wallhaven", "wallhaven"], ["󰒓", "Rice settings", "settings"], ["󰅌", "Clipboard", "clipboard"], ["󰖐", "Weather", "weather"],
        ["󰂚", "Notifications", "notifications"], ["󰕮", "Dashboard", "center"], ["⏻", "Power", "power"]]
    FileView {
        id: store
        path: Look.state + "/usage.json"
        printErrors: false
        onLoaded: root.uses = Look.parse(text(), {})
    }
    function plain(s) { return s.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, ""); }
    function score(q, name, extra) {
        const n = plain(name);
        if (n.startsWith(q)) return 100;
        if (n.split(/[\s\-_.]+/).some(w => w.startsWith(q))) return 80;
        if (n.includes(q)) return 60;
        if (plain(extra).includes(q)) return 40;
        let i = 0;
        for (const c of n) if (c === q[i]) i++;
        return i === q.length && q.length > 1 ? 20 : 0;
    }
    function launch(app) {
        const u = Object.assign({}, uses);
        u[app.id] = (u[app.id] ?? 0) + 1;
        store.setText(JSON.stringify(u));
        if (app.terminal) Wm.launch(["fosforo-term"].concat(app.command));
        else Wm.launch(app.dir ? ["env", "-C", app.dir].concat(app.command) : app.command);
        Ui.close();
    }
    function calc(s) {
        if (!/^[\d\s+\-*/().,%^]+$/.test(s)) return "";
        try {
            const v = Function("return (" + s.replace(/,/g, ".").replace(/\^/g, "**") + ")")();
            return Number.isFinite(v) ? String(Math.round(v * 1e10) / 1e10) : "";
        } catch (e) { return ""; }
    }
    readonly property var results: {
        const t = field.text;
        if (t.startsWith("=")) {
            const v = calc(t.slice(1));
            return v
                ? [{ icon: "󰃬", label: v, right: "↵ copy", on: true, act: () => { Quickshell.execDetached(["wl-copy", v]); Ui.close(); } }]
                : [];
        }
        if (t.startsWith(">")) {
            const c = t.slice(1).trim();
            return c
                ? [
                    { icon: "", label: c, right: "↵ run", on: true, act: () => { Wm.launch(["sh", "-c", c]); Ui.close(); } },
                    {
                        icon: "",
                        label: c,
                        key: "term",
                        right: "in terminal",
                        act: () => { Wm.launch(["fosforo-term", "--hold", "sh", "-c", c]); Ui.close(); }
                    }
                ]
                : [];
        }
        const q = plain(t.trim());
        const apps = Apps.list
            .map(a => ({ a: a, s: q ? score(q, a.name, a.words) : 1 }))
            .filter(x => x.s > 0)
            .sort((x, y) => (y.s + Math.min(18, uses[y.a.id] ?? 0)) - (x.s + Math.min(18, uses[x.a.id] ?? 0)) || x.a.name.localeCompare(y.a.name))
            .map(x => ({
                key: "a" + x.a.id,
                image: x.a.icon,
                label: x.a.name,
                meta: x.a.generic !== x.a.name ? x.a.generic : "",
                act: () => launch(x.a)
            }));
        const pl = q
            ? places.filter(p => score(q, p[1], "") >= 60)
                .map(p => ({ icon: p[0], label: p[1], meta: "menu", on: true, act: () => Ui.open(p[2]) }))
            : [];
        return pl.concat(apps).slice(0, 60);
    }
    Column {
        width: parent.width
        spacing: 8
        Field {
            id: field
            width: parent.width
            focus: true
            hint: "what will it be?"
            onKeyed: e => list.key(e)
            onTextChanged: list.reset()
            Component.onCompleted: forceActiveFocus()
        }
        Rows { id: list; width: parent.width; height: Math.min(12, Math.max(1, count)) * rowHeight; items: root.results }
    }
}
