import Quickshell
import QtQuick
import qs.core
import qs.parts

Sheet {
    id: root
    implicitWidth: 760
    implicitHeight: 640
    title: "settings"
    note: "fosforo"
    hints: "↑↓ move ── ←→ adjust ── ↵ toggle ── esc close"
    Component.onCompleted: list.forceActiveFocus()
    // Keeps the slider smooth and writes the file only when it settles.
    property var draft: ({})
    function val(k) { return draft[k] !== undefined ? draft[k] : Look.get(k) ?? 0; }
    function put(k, v) { const d = Object.assign({}, draft); d[k] = v; draft = d; save.restart(); }
    Timer { id: save; interval: 260; onTriggered: { for (const k in root.draft) Look.set(k, root.draft[k]); wipe.restart(); } }
    Timer { id: wipe; interval: 700; onTriggered: root.draft = {} }
    function num(icon, label, k, min, max, step, fmt) {
        const fit = n => Math.round(Math.max(min, Math.min(max, Math.round(n / step) * step)) * 100) / 100;
        return {
            icon: icon,
            label: label,
            value: (val(k) - min) / (max - min),
            right: fmt ? fmt(val(k)) : String(val(k)),
            slide: v => put(k, fit(min + v * (max - min))),
            nudge: d => put(k, fit(val(k) + d * step))
        };
    }
    function sw(icon, label, k, meta) {
        const v = val(k);
        return { icon: icon, label: label, meta: meta ?? "", right: v ? "[ on ]" : "[ off ]", on: !!v, act: () => put(k, !v) };
    }
    readonly property var pct: v => Math.round(v * 100) + "%"
    readonly property var trips: ["random"].concat(Ui.worlds)
    readonly property var fonts: ["BlexMono Nerd Font Mono", "CommitMono Nerd Font Mono", "Iosevka Nerd Font Mono"]
        .filter(f => Qt.fontFamilies().includes(f))
    Rows {
        id: list
        anchors { fill: parent; bottomMargin: 42 }
        focus: true
        Keys.onPressed: e => {
            if (e.key >= Qt.Key_F1 && e.key <= Qt.Key_F6) { moods.pick(e.key - Qt.Key_F1); e.accepted = true; } else key(e);
        }
        items: [
            { head: "look" },
            root.num("󰌵", "Glow", "glow", 0, 1, 0.05, root.pct),
            root.num("󰍹", "Scanlines", "scanlines", 0, 1, 0.05, root.pct),
            root.num("󰗌", "Opacity", "opacity", 0.5, 1, 0.02, root.pct),
            root.sw("󰂵", "Blur behind glass", "blur"),
            root.sw("󰆍", "Terminal CRT glow", "terminal_crt"),
            root.sw("󰎈", "Bar visualizer", "visualizer"),
            root.sw("󰂀", "Save on battery", "save_on_battery", "stops visualizer and planet"),
            root.sw("󰕮", "Widgets on empty workspaces", "home"),
            { head: "shape" },
            root.num("󰃇", "Corners", "radius", 0, 24, 1),
            root.num("󰕴", "Window gaps", "gaps", 0, 32, 2),
            root.num("󰅐", "Animation length", "motion", 0, 2, 0.1, v => v === 0 ? "off" : v + "×"),
            root.sw("󱐋", "Light beams", "effects", "workspaces, focus, overview and lock"),
            { head: "text" },
            {
                icon: "󰛖",
                label: "Font",
                right: String(root.val("font")).replace(" Nerd Font Mono", ""),
                on: true,
                act: () => root.put("font", root.fonts[(root.fonts.indexOf(root.val("font")) + 1) % root.fonts.length])
            },
            root.num("󰛂", "Menu size", "ui_size", 11, 20, 1, v => v + " px"),
            root.num("󰞷", "Terminal size", "font_size", 8, 18, 0.5, v => v + " pt"),
            { head: "system" },
            root.sw("󰏘", "Theme apps", "theme_apps", "GTK, Qt, Firefox, nvim…"),
            root.sw("󰖐", "Weather", "weather", "forecast from open-meteo"),
            root.sw("󰓾", "Follow my location", "locate", "sends nearby Wi-Fi to beaconDB"),
            root.num("󱄄", "Screen saver after", "saver_minutes", 0, 60, 1, v => v ? v + " min" : "never"),
            {
                icon: "󰇧",
                label: "Screen saver world",
                right: root.val("saver_world"),
                on: true,
                act: () => root.put("saver_world", root.trips[(root.trips.indexOf(root.val("saver_world")) + 1) % root.trips.length])
            },
            root.num("󰌾", "Lock after", "lock_minutes", 0, 60, 1, v => v ? v + " min" : "never"),
            root.num("󰶐", "Screen off after", "screen_off_minutes", 0, 60, 1, v => v ? v + " min" : "never")
        ]
    }
    Moods { id: moods; anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } }
}
