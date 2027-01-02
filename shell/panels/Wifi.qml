import Quickshell
import Quickshell.Networking
import QtQuick
import qs.core
import qs.parts

Sheet {
    id: root
    spot: "side"
    implicitWidth: 480
    implicitHeight: col.height + 58
    title: page === "list" ? "network"
        : page === "more" ? "more options"
        : page === "saved" ? "saved networks"
        : target?.name || "hidden network"
    note: dev?.name ?? ""
    hints: page === "form" ? "↵ next ── f2 show password ── esc back"
        : page === "list" ? "↵ connect ── → details ── del forget ── esc close"
        : page === "saved" ? "↵ details ── del forget ── esc back"
        : "↵ select ── esc back"
    property string page: "list"
    property var trail: []
    property var target: null
    property var conf: ({})
    property var link: ({})
    property string shownKey: ""
    property bool sure: false
    property string trouble: ""
    property string good: ""
    property string tried: ""
    property string what: ""
    readonly property var dev: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wires: Networking.devices.values.filter(d => d.type === DeviceType.Wired)
    readonly property var nets: (dev?.networks.values ?? [])
        .filter(n => n.name)
        .slice()
        .sort((a, b) => b.connected - a.connected || b.known - a.known || b.signalStrength - a.signalStrength)
    readonly property var live: nets.find(n => n.name === target?.name) ?? null
    readonly property bool linked: target !== null && (live?.connected ?? false)
    readonly property bool eap: /eap/.test(conf["802-11-wireless-security.key-mgmt"] ?? "")

    function bars(s) { const n = Math.max(1, Math.ceil(s * 4)); return "▂▄▆█".slice(0, n) + "░".repeat(4 - n); }
    function kind(n) {
        switch (n.security) {
        case WifiSecurityType.Open: return "open";
        case WifiSecurityType.Owe: return "owe";
        case WifiSecurityType.Sae: return "sae";
        case WifiSecurityType.Wpa2Psk: case WifiSecurityType.WpaPsk: return "psk";
        case WifiSecurityType.Wpa2Eap: case WifiSecurityType.WpaEap: return "eap";
        case WifiSecurityType.Wpa3SuiteB192: return "eap192";
        }
        return "";
    }
    function word(n) {
        const k = kind(n);
        return n.stateChanging || Net.busy === n.name ? "connecting"
            : n.connected ? "connected"
            : n.known ? "saved"
            : k === "open" || k === "owe" ? "open"
            : k.startsWith("eap") ? "login"
            : "secured";
    }
    function clear() { trouble = ""; good = ""; sure = false; }
    function go(to) {
        clear();
        trail = trail.concat([[page, list.currentIndex]]);
        page = to;
        if (to !== "form") { list.reset(); list.forceActiveFocus(); }
    }
    function back() {
        clear();
        if (!trail.length) return Ui.close();
        const [to, row] = trail[trail.length - 1];
        trail = trail.slice(0, -1);
        page = to;
        list.forceActiveFocus();
        Qt.callLater(() => { list.currentIndex = Math.min(row, list.count - 1); list.reveal(); });
    }
    function home() { clear(); trail = []; page = "list"; list.reset(); list.forceActiveFocus(); }

    function pick(n) {
        clear();
        const k = kind(n);
        tried = n.name;
        if (n.connected || n.stateChanging) n.disconnect();
        else if (n.known || k === "open" || k === "owe") n.connect();
        else if (!k) trouble = n.name + " uses an old kind of security that isn't supported";
        else ask(n.name, "", k, {});
    }
    function details(name, uuid) {
        target = { name: name, uuid: uuid };
        conf = {};
        link = {};
        shownKey = "";
        go("net");
        load();
    }
    function open(n) {
        if (!n.known) return pick(n);
        if (!n.connected) return details(n.name, n.nmSettings[0]?.uuid ?? "");
        Net.device(dev.name, d => details(n.name, d["GENERAL.CON-UUID"]));
    }
    function load() {
        const id = target.uuid;
        Net.read(id, c => { if (target?.uuid === id) conf = c; });
        if (linked) Net.device(dev.name, d => { if (target?.uuid === id) link = d; });
    }
    function settle(err) { trouble = err; if (!err) good = "saved"; load(); }
    function change(args, reconnect) {
        clear();
        Net.modify(target.uuid, args, err => {
            if (err || !linked) settle(err);
            else if (reconnect) Net.up(target.uuid, e => settle(e ? Net.reason(e, eap) : ""));
            else Net.reapply(dev.name, settle);
        });
    }
    function copy(text) { clear(); Quickshell.execDetached(["wl-copy", "--", text]); good = "copied"; }

    function login(name, c, when) {
        const on = v => when(v) && v.advanced,
            had = !!c["802-1x.eap"],
            verify = !had || !!c["802-1x.ca-cert"] || c["802-1x.system-ca-certs"] === "yes";
        return [
            { id: "advanced", label: "Advanced", value: false, choices: [[false, "off"], [true, "on"]], when: when },
            {
                id: "method",
                label: "Method",
                value: c["802-1x.eap"] === "ttls" ? "ttls" : "peap",
                choices: [["peap", "PEAP"], ["ttls", "TTLS"]],
                when: on
            },
            {
                id: "inner",
                label: "Inner method",
                value: c["802-1x.phase2-auth"] || "mschapv2",
                choices: [["mschapv2", "MSCHAPv2"], ["pap", "PAP"], ["gtc", "GTC"]],
                when: on
            },
            { id: "verify", label: "Check the server", value: verify, choices: [[true, "on"], [false, "off"]], when: on },
            {
                id: "domain",
                label: "Server name",
                value: c["802-1x.domain-suffix-match"] ?? "",
                hint: Net.guess(name, "") || "university.edu",
                optional: true,
                when: v => on(v) && v.verify
            },
            {
                id: "anonymous",
                label: "Outer login",
                value: c["802-1x.anonymous-identity"] ?? "",
                hint: "optional",
                optional: true,
                when: on
            }
        ];
    }
    function ask(name, uuid, k, c) {
        target = { name: name, uuid: uuid, kind: k, ca: c["802-1x.ca-cert"] ?? "" };
        what = "join";
        const e = k.startsWith("eap");
        go("form");
        form.open((e ? [{
            id: "login",
            label: "Login",
            value: c["802-1x.identity"] ?? "",
            hint: name === "furb.br" ? "without @furb.br" : ""
        }] : []).concat(
            [{ id: "password", label: "Password", secret: true }],
            e ? login(name, c, () => true) : [],
            [{ id: "go", label: "Connect", button: true }]
        ));
    }
    function hidden() {
        target = { name: "", uuid: "", ca: "" };
        what = "join";
        go("form");
        form.open([
            { id: "ssid", label: "Name" },
            {
                id: "kind",
                label: "Security",
                value: "psk",
                choices: [["psk", "WPA2"], ["sae", "WPA3"], ["eap", "login"], ["open", "none"]]
            },
            { id: "login", label: "Login", when: v => v.kind === "eap" },
            { id: "password", label: "Password", secret: true, when: v => v.kind !== "open" }
        ].concat(login("", {}, v => v.kind === "eap"), [{ id: "go", label: "Connect", button: true }]));
    }
    function address() {
        what = "address";
        go("form");
        const manual = v => v.method === "manual";
        form.open([
            {
                id: "method",
                label: "IPv4",
                value: conf["ipv4.method"] === "manual" ? "manual" : "auto",
                choices: [["auto", "automatic"], ["manual", "manual"]]
            },
            { id: "ip", label: "Address", value: conf["ipv4.addresses"] ?? "", hint: "192.168.1.50/24", when: manual },
            { id: "gateway", label: "Router", value: conf["ipv4.gateway"] ?? "", hint: "192.168.1.1", optional: true, when: manual },
            { id: "dns", label: "DNS", value: conf["ipv4.dns"] ?? "", hint: "from the network", optional: true },
            {
                id: "six",
                label: "IPv6",
                value: conf["ipv6.method"] === "disabled" ? "disabled" : "auto",
                choices: [["auto", "automatic"], ["disabled", "off"]]
            },
            { id: "go", label: "Save", button: true }
        ]);
    }
    function submit() {
        const v = form.v;
        clear();
        if (what === "address") {
            const manual = v.method === "manual", ip = v.ip.trim(), dns = v.dns.trim(), own = dns ? "yes" : "no";
            if (manual && !ip) { trouble = "type the address"; return; }
            const args = [
                "ipv4.method",
                v.method,
                "ipv4.addresses",
                manual ? ip + (ip.includes("/") ? "" : "/24") : "",
                "ipv4.gateway",
                manual ? v.gateway.trim() : "",
                "ipv4.dns",
                dns,
                "ipv4.ignore-auto-dns",
                own,
                "ipv6.ignore-auto-dns",
                own
            ];
            if (v.six === "disabled" || conf["ipv6.method"] === "disabled") args.push("ipv6.method", v.six);
            Net.modify(
                target.uuid,
                args,
                err => { if (err) trouble = err; else { back(); if (linked) Net.reapply(dev.name, settle); else settle(""); } }
            );
            return;
        }
        if (Net.busy) return;
        const ssid = target.name || v.ssid || "", id = (v.login ?? "").trim();
        const s = {
            ssid: ssid,
            uuid: target.uuid,
            hidden: !target.name,
            kind: target.kind ?? v.kind,
            password: v.password,
            login: id,
            method: v.method,
            inner: v.inner,
            verify: v.verify,
            domain: (v.domain ?? "").trim() || Net.guess(ssid, id),
            anonymous: (v.anonymous ?? "").trim(),
            ca: target.ca
        };
        trouble = Net.invalid(s);
        if (!trouble) { tried = ssid; Net.join(s); }
    }

    function switches() {
        return [
            {
                icon: Networking.wifiEnabled ? "󰤨" : "󰤭",
                label: "Wi-Fi",
                right: Networking.wifiEnabled ? "[ on ]" : "[ off ]",
                on: Networking.wifiEnabled,
                act: () => Networking.wifiEnabled = !Networking.wifiEnabled
            }
        ].concat(wires.map(d => ({
            key: "w" + d.name,
            icon: "󰈀",
            label: "Wired",
            meta: d.name,
            on: d.connected,
            right: d.connected ? "connected" : "off",
            act: () => {
                clear();
                Net.run(["device", d.connected ? "disconnect" : "connect", d.name], (ok, out, err) => { if (!ok) trouble = Net.why(err); });
            }
        })));
    }
    function more() {
        return [
            { icon: "󰛐", label: "Hidden network", right: "…", act: () => hidden() },
            { icon: "󰆓", label: "Saved networks", right: String(Net.saved.length), act: () => go("saved") }
        ].concat(
            Net.vpns.length ? [{ head: "vpn" }] : [],
            Net.vpns.map(p => ({
                key: p.uuid,
                icon: "󰦝",
                label: p.name,
                on: p.active,
                right: p.active ? "[ on ]" : "[ off ]",
                act: () => {
                    clear();
                    if (p.active) Net.down(p.uuid, e => trouble = e);
                    else Net.up(p.uuid, e => trouble = e ? Net.why(e) : "");
                }
            }))
        );
    }
    function cycle(key, all) {
        const i = all.indexOf(conf[key] ?? "");
        return () => change([key, all[(i + 1) % all.length]], key === "802-11-wireless.cloned-mac-address");
    }
    function sheet() {
        const c = conf,
            d = link,
            auto = c["connection.autoconnect"] === "yes",
            mac = c["802-11-wireless.cloned-mac-address"] ?? "",
            met = c["connection.metered"] ?? "",
            locked = !!c["802-11-wireless-security.key-mgmt"];
        const info = [
            ["Address", d["IP4.ADDRESS[1]"]],
            ["Router", d["IP4.GATEWAY"]],
            ["DNS", d["IP4.DNS[1]"]],
            ["IPv6", d["IP6.ADDRESS[1]"]],
            ["Band", d.freq ? (d.freq < 3000 ? "2.4" : d.freq < 5925 ? "5" : "6") + " GHz, channel " + d.chan : ""],
            ["Speed", d.rate],
            ["Access point", d.bssid],
            ["MAC", d["GENERAL.HWADDR"]]
        ].filter(r => r[1]);
        return []
            .concat(
                live
                    ? [
                        {
                            icon: linked ? "●" : "󰤨",
                            label: linked ? "Disconnect" : "Connect",
                            on: linked,
                            right: word(live) + "  " + bars(live.signalStrength),
                            act: () => pick(live)
                        }
                    ]
                    : [],
                linked && !locked && c["connection.id"]
                    ? [
                        {
                            icon: "󰖟",
                            label: "Open the sign-in page",
                            act: () => { Wm.launch(["xdg-open", "http://neverssl.com"]); Ui.close(); }
                        }
                    ]
                    : [],
                !c["connection.id"]
                    ? []
                    : [
                        {
                            icon: "󰑓",
                            label: "Connect automatically",
                            right: auto ? "[ on ]" : "[ off ]",
                            act: () => change(["connection.autoconnect", auto ? "no" : "yes"])
                        }
                    ],
                !locked
                    ? []
                    : [
                        {
                            icon: "󰈈",
                            label: "Password",
                            meta: shownKey,
                            right: shownKey ? "hide" : "show",
                            act: () => {
                                if (shownKey) shownKey = "";
                                else Net.secret(target.uuid, eap, p => { shownKey = p; if (!p) trouble = "no password saved"; });
                            }
                        },
                        {
                            icon: "󰌋",
                            label: eap ? "Change login" : "Change password",
                            meta: eap ? c["802-1x.identity"] : "",
                            right: "…",
                            act: () => {
                                const m = c["802-11-wireless-security.key-mgmt"];
                                ask(
                                    target.name,
                                    target.uuid,
                                    m === "wpa-eap-suite-b-192" ? "eap192" : eap ? "eap" : m === "sae" ? "sae" : "psk",
                                    c
                                );
                            }
                        }
                    ],
                !c["connection.id"]
                    ? []
                    : [
                        {
                            icon: "󰩟",
                            label: "IP and DNS",
                            right: c["ipv4.method"] === "manual" ? "manual" : c["ipv4.dns"] ? "own dns" : "automatic",
                            act: () => address()
                        },
                        {
                            icon: "󰒃",
                            label: "MAC address",
                            right: mac === "" ? "default" : mac === "stable" ? "one per network" : mac === "random" ? "always random" : mac,
                            act: cycle("802-11-wireless.cloned-mac-address", ["", "stable", "random"])
                        },
                        {
                            icon: "󰓅",
                            label: "Metered",
                            right: met === "yes" || met === "no" ? met : "automatic",
                            act: cycle("connection.metered", ["unknown", "yes", "no"])
                        },
                        {
                            icon: "󰆴",
                            label: sure ? "Press again to forget" : "Forget network",
                            tone: Look.alert,
                            on: sure,
                            act: () => { if (!sure) { clear(); sure = true; return; } Net.forget(target.uuid); home(); }
                        }
                    ],
                info.length ? [{ head: "connection" }] : [],
                info.map(r => ({ key: "i" + r[0], icon: " ", label: r[0], right: r[1], act: () => copy(r[1]) }))
            );
    }

    onLinkedChanged: if (page === "net") { link = {}; load(); }
    Component.onCompleted: { if (dev) dev.scannerEnabled = true; Machine.watchers++; Net.refresh(); list.forceActiveFocus(); }
    Component.onDestruction: { if (dev) dev.scannerEnabled = false; Machine.watchers--; }
    Column {
        id: col
        width: parent.width
        spacing: 8
        Row {
            visible: root.page === "list"
            spacing: 12
            Spark { samples: Machine.netHist; peak: 65536; px: Look.size + 1 }
            Tx { text: "↓ " + Machine.rate(Machine.down) + "  ↑ " + Machine.rate(Machine.up); color: Look.dim; px: Look.size - 1 }
        }
        Rows {
            id: list
            visible: root.page !== "form"
            width: parent.width
            height: Math.min(full, root.page === "net" ? 560 : 414)
            focus: true
            Keys.onPressed: e => {
                const it = items[currentIndex];
                if (e.key === Qt.Key_Escape || (e.key === Qt.Key_Left && root.trail.length)) root.back();
                else if (e.key === Qt.Key_Right && it?.alt) it.alt();
                else if (e.key === Qt.Key_Delete && it?.net?.known) it.net.forget();
                else if (e.key === Qt.Key_Delete && it?.uuid) Net.forget(it.uuid);
                else { key(e); return; }
                e.accepted = true;
            }
            items: root.page === "more" ? root.more()
                : root.page === "saved" ? Net.saved.map(p => ({
                    key: p.uuid,
                    uuid: p.uuid,
                    icon: p.active ? "●" : " ",
                    label: p.name,
                    on: p.active,
                    act: () => root.details(p.name, p.uuid)
                }))
                : root.page === "net" ? root.sheet()
                : root.switches().concat(root.nets.slice(0, 14).map(n => ({
                    key: "n" + n.name, net: n, icon: n.connected ? "●" : " ", label: n.name, on: n.connected,
                    right: root.word(n) + "  " + root.bars(n.signalStrength), act: () => root.pick(n), alt: () => root.open(n) })))
                .concat([{ icon: "󰒓", label: "More options", right: "…", act: () => root.go("more"), alt: () => root.go("more") }])
        }
        Form {
            id: form
            visible: root.page === "form"
            width: parent.width
            onSubmitted: root.submit()
            Keys.onEscapePressed: root.back()
        }
        Tx {
            readonly property bool wait: root.page === "form" && Net.busy !== ""
            visible: text !== ""
            width: parent.width
            wrapMode: Text.Wrap
            leftPadding: 10
            text: wait ? "connecting to " + Net.busy + "…" : root.trouble || root.good
            color: root.trouble && !wait ? Look.alert : Look.dim
            px: Look.size - 1
        }
    }
    Connections {
        target: Net
        function onJoined(ssid, error) {
            if (root.tried !== ssid) return;
            if (!error && root.page === "form") root.home(); else root.trouble = error;
        }
    }
    Instantiator {
        model: root.nets
        delegate: Connections {
            required property var modelData
            target: modelData
            function onConnectionFailed(reason) {
                const n = modelData;
                if (root.tried !== n.name || Net.busy || root.page === "form") return;
                if (reason !== ConnectionFailReason.NoSecrets || !n.known) {
                    root.trouble = "could not connect to " + n.name + ": " + ConnectionFailReason.toString(reason);
                    return;
                }
                const id = n.nmSettings[0]?.uuid ?? "";
                Net.read(id, c => { root.ask(n.name, id, root.kind(n), c); root.trouble = "the saved password didn't work"; });
            }
        }
    }
}
