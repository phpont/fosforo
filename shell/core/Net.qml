pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// What Quickshell.Networking can't do: enterprise logins, hidden networks, addresses and VPNs, all through nmcli.
Singleton {
    id: root
    property string busy: ""
    property var profiles: []
    property string ca: ""
    readonly property var vpns: profiles.filter(p => p.type === "vpn" || p.type === "wireguard")
    readonly property var saved: profiles.filter(p => p.type === "802-11-wireless").sort((a, b) => a.name.localeCompare(b.name))
    signal joined(string ssid, string error)

    Component {
        id: job
        Process {
            id: proc
            property var done: null
            property string feed: ""
            property string out: ""
            property string err: ""
            stdinEnabled: feed !== ""
            stdout: StdioCollector { onStreamFinished: proc.out = text }
            stderr: StdioCollector { onStreamFinished: proc.err = text }
            onStarted: if (feed !== "") { write(feed); feed = ""; }
            onExited: code => Qt.callLater(() => { if (proc.done) proc.done(code === 0, proc.out, proc.err); proc.destroy(); })
        }
    }
    function run(args, done, feed) {
        job.createObject(
            root,
            { command: ["env", "LC_ALL=C.UTF-8", "nmcli"].concat(args), done: done ?? null, feed: feed ?? "" }
        ).running = true;
    }
    function why(text) { return text.trim().split("\n")[0].replace(/^Error: /, ""); }

    Process {
        running: true
        command: [
            "sh",
            "-c",
            "for f in /etc/ssl/certs/ca-certificates.crt /etc/pki/tls/certs/ca-bundle.crt /etc/ssl/ca-bundle.pem; do [ -e $f ] && echo $f && break; done"
        ]
        stdout: StdioCollector { onStreamFinished: root.ca = text.trim() }
    }

    function refresh() {
        run(["-t", "-e", "yes", "-f", "UUID,TYPE,ACTIVE,NAME", "connection", "show"], (ok, out) => {
            if (ok) profiles = out.split("\n").filter(l => l).map(l => {
                const f = l.split(":");
                return { uuid: f[0], type: f[1], active: f[2] === "yes", name: f.slice(3).join(":").replace(/\\(.)/g, "$1") };
            });
        });
    }
    function pairs(out) {
        const m = {};
        out.split("\n").forEach(l => { const i = l.indexOf(":"); if (i > 0) m[l.slice(0, i)] = l.slice(i + 1); });
        return m;
    }
    function read(uuid, done) {
        run(
            ["-t", "-e", "no", "-f", "connection,802-11-wireless,802-11-wireless-security,802-1x,ipv4,ipv6", "connection", "show", uuid],
            (ok, out) => done(ok ? pairs(out) : {})
        );
    }
    function device(name, done) {
        run(["-t", "-e", "no", "-f", "GENERAL,IP4,IP6", "device", "show", name], (ok, out) => {
            const d = pairs(out);
            run(["-t", "-e", "yes", "-f", "ACTIVE,CHAN,FREQ,RATE,BSSID", "device", "wifi", "list", "ifname", name, "--rescan", "no"], (ok, out) => {
                const f = (out.split("\n").find(l => l.startsWith("yes:")) ?? "").split(":");
                if (f.length > 4) Object.assign(
                    d,
                    { chan: f[1], freq: parseInt(f[2]), rate: f[3], bssid: f.slice(4).join(":").replace(/\\/g, "") }
                );
                done(d);
            });
        });
    }
    function secret(uuid, eap, done) {
        run(
            ["-s", "-e", "no", "-g", eap ? "802-1x.password" : "802-11-wireless-security.psk", "connection", "show", uuid],
            (ok, out) => done(out.replace(/\n$/, ""))
        );
    }
    function modify(uuid, args, done) { run(["connection", "modify", uuid].concat(args), (ok, out, err) => done(ok ? "" : why(err))); }
    function reapply(dev, done) { run(["device", "reapply", dev], (ok, out, err) => done(ok ? "" : why(err))); }
    function up(uuid, done) { run(["-w", "45", "connection", "up", uuid], (ok, out, err) => { refresh(); done(ok ? "" : err); }); }
    function down(uuid, done) { run(["connection", "down", uuid], (ok, out, err) => { refresh(); done(ok ? "" : why(err)); }); }
    function forget(uuid) { run(["connection", "delete", uuid], () => refresh()); }

    // The server name the certificate must carry. Without one, any valid certificate on the internet would pass.
    function guess(ssid, login) {
        const at = login.indexOf("@");
        if (/^[\w-]+(\.[\w-]+)+$/.test(ssid)) return ssid.toLowerCase();
        return at >= 0 ? login.slice(at + 1).toLowerCase() : "";
    }
    function invalid(s) {
        if (!s.ssid) return "type the network name";
        if (s.kind === "open" || s.kind === "owe") return "";
        if (!s.password) return "type the password";
        if (s.password !== s.password.trim()) return "a password can't start or end with a space here";
        if (s.kind === "psk" && !/^([\x20-\x7e]{8,63}|[0-9a-fA-F]{64})$/.test(s.password)) return "the password has 8 to 63 characters, without accents";
        if (s.kind !== "eap" && s.kind !== "eap192") return "";
        if (!s.login) return "type your login";
        if (s.verify && !s.domain) return "advanced: type the server name, or turn the check off";
        return "";
    }
    function fields(s) {
        const mgmt = { psk: "wpa-psk", sae: "sae", owe: "owe", eap: "wpa-eap", eap192: "wpa-eap-suite-b-192" }[s.kind];
        const a = mgmt ? ["802-11-wireless-security.key-mgmt", mgmt] : [];
        if (s.kind !== "eap" && s.kind !== "eap192") return a;
        const ca = s.ca || root.ca;
        return a.concat([
            "802-1x.eap",
            s.method,
            "802-1x.phase2-auth",
            s.inner,
            "802-1x.identity",
            s.login,
            "802-1x.anonymous-identity",
            s.anonymous,
            "802-1x.ca-cert",
            s.verify ? ca : "",
            "802-1x.system-ca-certs",
            s.verify && !ca ? "yes" : "no",
            "802-1x.domain-suffix-match",
            s.verify ? s.domain : ""
        ]);
    }
    function reason(err, eap) {
        if (/secrets|802\.1X/i.test(err)) return eap ? "sign-in refused: check login, password and server name" : "wrong password";
        if (/could not be found|not available|no suitable device/i.test(err)) return "network not found, is it in range?";
        if (/IP configuration/i.test(err)) return "no address from the network";
        if (/timeout/i.test(err)) return "the network took too long to answer";
        return why(err);
    }
    // The password goes in through stdin, arguments are visible to every process.
    function join(s) {
        const eap = s.kind === "eap" || s.kind === "eap192", fresh = !s.uuid;
        busy = s.ssid;
        const finish = (uuid, error) => {
            if (error && fresh && uuid) run(["connection", "delete", uuid], () => refresh()); else refresh();
            busy = "";
            if (error && Ui.panel !== "wifi") Quickshell.execDetached(["notify-send", "-a", "network", "-i", "network-wireless", "Could not connect to " + s.ssid, error]);
            joined(s.ssid, error);
        };
        const start = uuid => up(uuid, err => {
            if (err) finish(uuid, reason(err, eap));
            else if (fresh) modify(uuid, ["connection.autoconnect", "yes"], () => finish(uuid, ""));
            else finish(uuid, "");
        });
        const fill = uuid => {
            if (s.kind === "open" || s.kind === "owe") return start(uuid);
            run(["connection", "edit", uuid], (ok, out) => {
                if (ok && /successfully updated/.test(out)) start(uuid); else finish(uuid, "the password was not accepted");
            }, "set " + (eap ? "802-1x.password " : "802-11-wireless-security.psk ") + s.password + "\nsave persistent\nquit\n");
        };
        if (!fresh) return modify(s.uuid, fields(s), err => err ? finish(s.uuid, err) : fill(s.uuid));
        run(
            [
                "connection",
                "add",
                "type",
                "wifi",
                "con-name",
                s.ssid,
                "ifname",
                "*",
                "ssid",
                s.ssid,
                "connection.autoconnect",
                "no",
                "802-11-wireless.hidden",
                s.hidden ? "yes" : "no"
            ].concat(fields(s), eap ? ["connection.permissions", "user:" + Quickshell.env("USER")] : []),
            (ok, out, err) => {
                const id = out.match(/\(([0-9a-f-]{36})\) successfully added/);
                if (ok && id) fill(id[1]);
                else finish("", why(err));
            }
        );
    }
}
