"""Dresses Nautilus in the fosforo look and repaints open windows when the palette changes."""
import os
from pathlib import Path

import gi

gi.require_version("Gdk", "4.0")
gi.require_version("Gtk", "4.0")

from gi.repository import Gdk, Gio, GLib, GObject, Gtk, Nautilus

COMMON = Path(GLib.get_user_config_dir()) / "gtk-4.0/noctalia.css"
OWN = Path.home() / ".local/state/fosforo/nautilus.css"


class FosforoColors(GObject.GObject, Nautilus.MenuProvider):
    def __init__(self):
        super().__init__()
        self.provider = None
        self.pending = GLib.idle_add(self.reload)
        if os.environ.get("FOSFORO_RESIDENT"):
            GLib.idle_add(self.stay)
        self.monitors = [Gio.File.new_for_path(str(f)).monitor_file(Gio.FileMonitorFlags.WATCH_MOVES, None) for f in (COMMON, OWN)]
        for m in self.monitors:
            m.connect("changed", self.changed)

    def stay(self):
        app = Gio.Application.get_default()
        if app:
            app.hold()
        return GLib.SOURCE_REMOVE

    def changed(self, *_):
        if self.pending:
            GLib.source_remove(self.pending)
        self.pending = GLib.timeout_add(150, self.reload)

    def reload(self):
        self.pending = 0
        display = Gdk.Display.get_default()
        if display:
            fresh = Gtk.CssProvider()
            fresh.load_from_string("\n".join(f.read_text() for f in (COMMON, OWN) if f.exists()))
            Gtk.StyleContext.add_provider_for_display(display, fresh, Gtk.STYLE_PROVIDER_PRIORITY_USER + 1)
            if self.provider:
                Gtk.StyleContext.remove_provider_for_display(display, self.provider)
            self.provider = fresh
        return GLib.SOURCE_REMOVE

    def get_file_items(self, *_):
        return []

    def get_background_items(self, *_):
        return []
