# fosforo

My niri desktop: retro terminal glow, rounded glass, and every color taken from the wallpaper.

## Install

```
./install.sh
```

Then log out and pick **Fosforo (niri)**. Your other sessions stay as they are: app theme files are backed up on login and put back on logout.
`./install.sh remove` undoes it. If the machine dies mid-session, `fosforo restore` puts the files back.

Made for Debian 13 with niri 26.04+.

The lock and the login (SDDM) share one screen saver scene, `login/Scene.qml`. It only uses plain QtQuick, and SDDM falls back to its own theme if ours ever breaks.
VS Code gets a **Fosforo** theme that recolors live.

## Keys

| | |
|---|---|
| Super+Space | launcher (`=` math, `>` command) |
| Super+Enter / Super+' | terminal / drop-down terminal |
| Super+E / Super+Alt+E | Nautilus / Yazi |
| Super+B | Firefox |
| Super+Q | close window |
| Super+Alt+P / Super+Alt+L | power / lock |
| Super+S / Super+Shift+S | settings / dashboard |
| Super+Shift+W / Super+Ctrl+W | wallpapers / Wallhaven |
| Super+Alt+W, B, A, V, M | wifi, bluetooth, audio, clipboard, btop |
| Super+N | notifications |

Run `fosforo-keys` (or `fosforo-keys word`) for the full list.

## Colors

`fosforo wallpaper pic.jpg` repaints everything. `fosforo mood neon` changes the mood: faithful, neon, phosphor, duotone, mist, amber.
Text always keeps at least 4.5:1 contrast on the palette, and glass gets more solid over bright wallpapers.

Settings live in `~/.config/fosforo/config.json` (defaults in `defaults.json`). If the interface acts up, check `~/.local/state/fosforo/shell.log`.
