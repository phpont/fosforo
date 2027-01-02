//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.core
import qs.shot

ShellRoot {
    Variants { model: Quickshell.screens; Wall {} }
    Variants { model: Quickshell.screens; Wall { backdrop: true } }
    Variants { model: Quickshell.screens; Home {} }
    Variants { model: Quickshell.screens; Bar {} }
    Variants { model: Quickshell.screens; Motion {} }
    Host {}
    Toasts {}
    Osd {}
    Variants { model: Quickshell.screens; Picker {} }
    Mini {}
    Drop { id: drop }
    Editor {}
    Variants { model: Quickshell.screens; Saver {} }
    Lock {}
    Auth {}
    Idle {}
    Component.onCompleted: Apps.wake()

    IpcHandler {
        target: "ui"
        function toggle(panel: string): void { Ui.toggle(panel); }
        function close(): void { Ui.close(); Ui.wake(); }
        function lock(): void { Ui.lock(); }
        function saver(world: string): void { Ui.rest(world); }
        function shot(what: string): void { if (what === "edit") Shots.edit(""); else Shots.take(what || "area"); }
        function drop(): void { drop.toggle(); }
        function locked(): bool { return Ui.locked; }
        function volume(what: string): void {
            if (what === "mute") Sound.toggle(); else Sound.step(what === "up" ? 0.05 : -0.05);
            Ui.flash(Sound.muted ? "󰝟" : "󰕾", Sound.muted ? "muted" : Math.round(Sound.volume * 100) + "%", Sound.muted ? 0 : Sound.volume);
        }
        function brightness(what: string): void {
            Machine.setBrightness(what === "up" ? 5 : -5);
            bright.restart();
        }
        function dump(): string { return Ui.panel; }
        function dnd(): void { Alerts.dnd = !Alerts.dnd; }
    }
    Timer { id: bright; interval: 180; onTriggered: Ui.flash("󰃠", Math.round(Machine.brightness * 100) + "%", Machine.brightness) }
}
