import Quickshell
import QtQuick
import qs.core
import qs.parts

Sheet {
    id: root
    implicitWidth: 760
    implicitHeight: 640
    title: "configurações"
    note: "fósforo"
    hints: "↑↓ andar ── ←→ ajustar ── ↵ alternar ── esc sair"
    Component.onCompleted: list.forceActiveFocus()
    // Keeps the slider smooth and writes the file only when it settles.
    property var draft: ({})
    function val(k) { return draft[k] !== undefined ? draft[k] : Look.get(k) ?? 0; }
    function put(k, v) { const d = Object.assign({}, draft); d[k] = v; draft = d; save.restart(); }
    Timer { id: save; interval: 260; onTriggered: { for (const k in root.draft) Look.set(k, root.draft[k]); wipe.restart(); } }
    Timer { id: wipe; interval: 700; onTriggered: root.draft = {} }
    function num(icon, label, k, min, max, step, fmt) {
        return { icon: icon, label: label, value: (val(k) - min) / (max - min), right: fmt ? fmt(val(k)) : String(val(k)),
            slide: v => {
                let n = Math.round((min + v * (max - min)) / step) * step;
                const cur = val(k);
                if (n === cur && Math.abs(v - (cur - min) / (max - min)) > 0.001) n = cur + (v > (cur - min) / (max - min) ? step : -step);
                put(k, Math.round(Math.max(min, Math.min(max, n)) * 100) / 100);
            }, act: () => {} };
    }
    function sw(icon, label, k, meta) { const v = val(k); return { icon: icon, label: label, meta: meta ?? "", right: v ? "[ sim ]" : "[ não ]", on: !!v, act: () => put(k, !v) }; }
    readonly property var pct: v => Math.round(v * 100) + "%"
    readonly property var fonts: ["BlexMono Nerd Font Mono", "CommitMono Nerd Font Mono", "Iosevka Nerd Font Mono"]
    Rows {
        id: list
        anchors { fill: parent; bottomMargin: 42 }
        focus: true
        Keys.onPressed: e => { if (e.key >= Qt.Key_F1 && e.key <= Qt.Key_F6) { moods.pick(e.key - Qt.Key_F1); e.accepted = true; } else key(e); }
        model: [
            { head: "aparência" },
            root.num("󰌵", "Glow", "glow", 0, 1, 0.05, root.pct),
            root.num("󰍹", "Linhas de tubo", "scanlines", 0, 1, 0.05, root.pct),
            root.num("󰗌", "Opacidade", "opacity", 0.5, 1, 0.02, root.pct),
            root.sw("󰂵", "Blur atrás do vidro", "blur"),
            root.sw("󰆍", "Fósforo no terminal", "terminal_crt"),
            root.sw("󰎈", "Espectro na barra", "visualizer"),
            root.sw("󰂀", "Poupar na bateria", "save_on_battery", "para espectro e planeta"),
            { head: "forma" },
            root.num("󰃇", "Cantos", "radius", 0, 24, 1),
            root.num("󰕴", "Espaço entre janelas", "gaps", 0, 32, 2),
            root.num("󰅐", "Duração das animações", "motion", 0, 2, 0.1, v => v === 0 ? "sem" : v + "×"),
            { head: "texto" },
            { icon: "󰛖", label: "Fonte", right: String(root.val("font")).replace(" Nerd Font Mono", ""), on: true, act: () => root.put("font", root.fonts[(root.fonts.indexOf(root.val("font")) + 1) % root.fonts.length]) },
            root.num("󰛂", "Tamanho nos menus", "ui_size", 11, 20, 1, v => v + " px"),
            root.num("", "Tamanho no terminal", "font_size", 8, 18, 0.5, v => v + " pt"),
            { head: "sistema" },
            root.sw("󰏘", "Pintar os aplicativos", "theme_apps", "GTK, Qt, Firefox, nvim…"),
            root.num("󰌾", "Bloquear depois de", "lock_minutes", 0, 60, 1, v => v ? v + " min" : "nunca"),
            root.num("󰶐", "Apagar a tela depois de", "screen_off_minutes", 0, 60, 1, v => v ? v + " min" : "nunca")
        ]
    }
    Moods { id: moods; anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } }
}
