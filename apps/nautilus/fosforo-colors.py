"""Repaints open Nautilus windows when fosforo rewrites the GTK4 colours."""
from pathlib import Path

import gi

gi.require_version("Gdk", "4.0")
gi.require_version("Gtk", "4.0")

from gi.repository import Gdk, Gio, GLib, GObject, Gtk, Nautilus

CSS = Path(GLib.get_user_config_dir()) / "gtk-4.0/noctalia.css"


class FosforoColors(GObject.GObject, Nautilus.MenuProvider):
    def __init__(self):
        super().__init__()
        self.provider = None
        self.pending = 0
        self.monitor = Gio.File.new_for_path(str(CSS)).monitor_file(Gio.FileMonitorFlags.WATCH_MOVES, None)
        self.monitor.connect("changed", self.changed)

    def changed(self, *_):
        if self.pending:
            GLib.source_remove(self.pending)
        self.pending = GLib.timeout_add(150, self.reload)

    def reload(self):
        self.pending = 0
        display = Gdk.Display.get_default()
        if display and CSS.exists():
            fresh = Gtk.CssProvider()
            fresh.load_from_path(str(CSS))
            Gtk.StyleContext.add_provider_for_display(display, fresh, Gtk.STYLE_PROVIDER_PRIORITY_USER + 1)
            if self.provider:
                Gtk.StyleContext.remove_provider_for_display(display, self.provider)
            self.provider = fresh
        return GLib.SOURCE_REMOVE

    def get_file_items(self, *_):
        return []

    def get_background_items(self, *_):
        return []
