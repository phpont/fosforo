# fosforo

my niri desktop. looks like an old terminal, colors come from the wallpaper

![empty workspace](assets/shots/empty.jpg)

![animations](assets/shots/motion.gif)

change the wallpaper and everything changes with it. terminal, bar, gtk, nautilus, vscode, firefox, nvim, the lock screen, all of it. no logout

![palettes](assets/shots/palettes.jpg)

if the colors come out ugly try another mood, theres `faithful` `neon` `phosphor` `duotone` `mist` `amber`

## pics

| | |
|---|---|
| ![desktop](assets/shots/desktop.jpg) | ![dashboard](assets/shots/center.jpg) |
| kitty and nautilus | dashboard |
| ![settings](assets/shots/settings.jpg) | ![wallpapers](assets/shots/wallpaper.jpg) |
| settings | wallpapers, can search wallhaven too |
| ![lock](assets/shots/lock.jpg) | ![password](assets/shots/typed.jpg) |
| lock | typing the password |

screen saver, starts after 5 min. if its raining outside it rains in the city too

| | | |
|---|---|---|
| ![city](assets/shots/saver-city.jpg) | ![cosmos](assets/shots/saver-cosmos.jpg) | ![journey](assets/shots/saver-journey.jpg) |

screenshots get copied and saved right away. click the thumbnail if you want to draw on it or blur something. the original stays in the folder without the blur btw

![screenshot editor](assets/shots/shot.jpg)

grub and boot, optional

| | |
|---|---|
| ![boot menu](assets/shots/boot.jpg) | ![starting](assets/shots/starting.jpg) |

## install

```
git clone https://github.com/phpont/fosforo
cd fosforo
./install.sh
```

then log out and pick **Fosforo (niri)**. dont move the folder after, it runs from there

i use it on debian 13. it should install on arch and fedora but i never really used it there, open an issue if it breaks

on debian it has to compile niri so it takes a while

other stuff the installer does:

```
./install.sh --home         # my zsh and nvim, renames yours to .before-fosforo
./install.sh --boot         # grub + boot animation, debian only
./install.sh --boot-remove
./install.sh remove         # uninstall
```

`--boot` doesnt touch the kernel, initramfs or efi. if the theme breaks you get the normal grub menu and it still boots

your app themes get backed up when you log in and put back when you log out. if the session crashed and they got stuck, run `fosforo restore`

firefox needs the [pywalfox](https://addons.mozilla.org/firefox/addon/pywalfox/) extension

## keys

| | |
|---|---|
| `Super+Space` | launcher |
| `Super+Enter` | terminal |
| `Super+'` | dropdown terminal |
| `Super+E` / `Super+Alt+E` | nautilus / yazi |
| `Super+Q` | close window |
| `Super+S` / `Super+Shift+S` | settings / dashboard |
| `Super+Shift+W` / `Super+Ctrl+W` | wallpapers / wallhaven |
| `Super+Alt+` `W` `B` `A` `V` `M` | wifi, bluetooth, audio, clipboard, btop |
| `Super+N` | notifications |
| `Super+Alt+L` / `Super+Alt+P` | lock / power |
| `Super+Alt+Z` | screen saver |
| `Print` / `Super+Print` / `Alt+Print` | screenshot of an area / screen / window |
| `Shift+Print` | edit the last screenshot |

run `cheatsheet` for the rest

## config

most of it is in the settings menu. the file is `~/.config/fosforo/config.json` and the options are in `defaults.json`. keybinds are in `niri/config.kdl`, put yours in `~/.config/fosforo/niri.kdl` and updates wont touch them

```
fosforo wallpaper pic.jpg
fosforo mood neon
fosforo pack     # everything in one file, wallpapers too
```

if something breaks look at `~/.local/state/fosforo/shell.log`

the weather stays quiet until you type a city. if you want it to follow you around turn on **Follow my location** in settings, that sends the wifi networks around you to [beacondb](https://beacondb.net), or uses your ip ([ipwho.is](https://ipwho.is)) if that fails. city name is from bigdatacloud, forecast is from [open-meteo](https://open-meteo.com)

## credits

[niri](https://github.com/niri-wm/niri), [quickshell](https://quickshell.org), [kitty](https://sw.kovidgoyal.net/kitty/), [nerd fonts](https://www.nerdfonts.com), [papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme), [pywalfox](https://github.com/Frewacom/pywalfox). zsh and nvim started from [gh0stzk's dotfiles](https://github.com/gh0stzk/dotfiles). the gtk, qt, obsidian, nvim and opencode color templates are from [noctalia](https://github.com/noctalia-dev/noctalia), the discord one is [midnight](https://github.com/refact0r/midnight-discord) by refact0r

wallpapers are from [wallhaven](https://wallhaven.cc), not mine so not in the repo. the orange sun is mine, use it if you want

[MIT](LICENSE), except `home/` which is [GPL-3.0](home/LICENSE) because of gh0stzk's. noctalia's license is in [templates](templates/LICENSE)
