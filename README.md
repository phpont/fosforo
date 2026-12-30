# fosforo

my niri desktop. imagine an old CRT terminal fell in love with a Cowboy Bebop DVD and they moved in together.

![empty workspace](assets/shots/empty.jpg)

the rules i made up for it:

- the wallpaper is the star. every single color comes from it, nothing is hardcoded
- ASCII art everywhere, but never on the wallpaper
- glass, glow, rounded corners, scanlines. subtle ones, i still have to read stuff
- it has to be light. when nothing is moving, it costs nothing

![animations](assets/shots/motion.gif)

*(windows turn on and off like a tube, and a beam of characters follows whatever moves)*

## swap the wallpaper, swap everything

![palettes](assets/shots/palettes.jpg)

terminal, bar, menus, window glow, GTK apps, Nautilus (down to the pixel folder icons), VS Code, Firefox, nvim, yazi, btop, lock and login. all live, no logout. text always stays readable too (4.5:1 contrast, minimum), even when your wallpaper is a crime.

not feeling the palette? there are 6 moods on top of it: `faithful`, `neon`, `phosphor`, `duotone`, `mist`, `amber`.

## the tour

| | |
|---|---|
| ![desktop](assets/shots/desktop.jpg) | ![dashboard](assets/shots/center.jpg) |
| terminal + Nautilus that actually looks like it belongs | dashboard, with a tiny planet that spins for no reason |
| ![settings](assets/shots/settings.jpg) | ![wallpapers](assets/shots/wallpaper.jpg) |
| settings, no config file needed | wallpaper picker, there's a Wallhaven search too |
| ![lock](assets/shots/lock.jpg) | ![password](assets/shots/typed.jpg) |
| lock screen | your password is a bunch of little space invaders |

leave it alone for 5 minutes and it goes somewhere else. a night city (it rains there when it rains outside), black holes and galaxies, or a trip to some planet nobody named yet. never the same twice, always in your wallpaper's colors.

| ![city](assets/shots/saver-city.jpg) | ![cosmos](assets/shots/saver-cosmos.jpg) | ![journey](assets/shots/saver-journey.jpg) |
| --- | --- | --- |
| city | cosmos | journey |

any key or a mouse nudge brings you back. it locks underneath at 10 minutes and the show goes on. videos and the "awake" button keep it away.

`Print` freezes the screen, you drag, and it's already copied and saved. the picture flies to the corner; click it and draw on it: arrows, boxes, pen, marker, text, and blur for the stuff nobody should see.

![screenshot editor](assets/shots/shot.jpg)

the login screen (SDDM) is the same scene as the lock. the boot can be too:

| | |
|---|---|
| ![boot menu](assets/shots/boot.jpg) | ![starting](assets/shots/starting.jpg) |
| GRUB. the countdown sits where the clock will be | then the boot, listing what's starting |

**empty workspaces** aren't empty: you get the sky outside your window in ASCII (sun, real moon phase, clouds, rain, lightning), the next 24 hours, and the git projects you touched last. click one for a terminal, right click for VS Code. open a window and it gets out of the way.

## i want it

```
git clone https://github.com/phpont/fosforo
cd fosforo
./install.sh
```

log out, pick **Fosforo (niri)**, done. don't move the folder afterwards, the session runs from it.

- i live on **Debian 13**, that's where this thing is used every day. the installer also knows Arch and Fedora, but i don't daily drive those, so shout if something's off
- Debian has no niri package, so it gets compiled. go grab a coffee
- your other sessions are safe: app theme files are backed up on login and put back on logout
- `./install.sh --home` also brings my zsh and nvim. yours get renamed to `.before-fosforo`, not deleted
- `./install.sh --boot` themes GRUB and the boot animation (Debian only, not part of the normal install). it follows the wallpaper too. your kernel, initramfs and EFI partition aren't touched, and if the theme ever breaks you get the plain menu and it still boots. `--boot-remove` undoes it
- `./install.sh remove` takes it all out, no hard feelings
- for Firefox, grab the [Pywalfox](https://addons.mozilla.org/firefox/addon/pywalfox/) extension

## keys

| | |
|---|---|
| `Super+Space` | launcher (`=` does math, `>` runs commands) |
| `Super+Enter` / `Super+'` | terminal / terminal that drops from the top |
| `Super+E` / `Super+Alt+E` | Nautilus / yazi |
| `Super+Q` | close window |
| `Super+S` / `Super+Shift+S` | settings / dashboard |
| `Super+Shift+W` / `Super+Ctrl+W` | wallpapers / Wallhaven |
| `Super+Alt+` `W` `B` `A` `V` `M` | wifi, bluetooth, audio, clipboard, btop |
| `Super+N` | notifications |
| `Super+Alt+L` / `Super+Alt+P` | lock / power |
| `Super+Alt+Z` | screen saver, right now |
| `Print` / `Super+Print` / `Alt+Print` | screenshot: area, whole screen, window |
| `Shift+Print` | draw on the last one |

way too many to list. run `cheatsheet`, or `cheatsheet window` to filter.

## poking at it

```
fosforo wallpaper pic.jpg   # repaint the world
fosforo mood neon
fosforo pack                # repo + settings + wallpapers in one file, for the next machine
```

- your settings live in `~/.config/fosforo/config.json`, all the options are in `defaults.json`
- keybinds and window rules are in `niri/config.kdl`, the interface is in `shell/`, the colors come from `bin/palette.py`
- something broke? `~/.local/state/fosforo/shell.log` knows why
- the session died and your apps kept my colors? `fosforo restore`

**about the weather:** it needs to know roughly where you are, so it sends the Wi-Fi networks around you to [beaconDB](https://beacondb.net) and falls back to your IP on [ipwho.is](https://ipwho.is). the city name comes from BigDataCloud and the forecast from [Open-Meteo](https://open-meteo.com). wrong city? click the weather and type yours. don't like any of that? turn it off in settings and it stops asking.

## standing on the shoulders of

[niri](https://github.com/niri-wm/niri), [Quickshell](https://quickshell.org), [kitty](https://sw.kovidgoyal.net/kitty/), [Nerd Fonts](https://www.nerdfonts.com) (Plex Mono, Commit Mono and Departure Mono), [Papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme) and [Pywalfox](https://github.com/Frewacom/pywalfox). the zsh and nvim configs started from [gh0stzk's](https://github.com/gh0stzk/dotfiles).

wallpapers in the shots are from [Wallhaven](https://wallhaven.cc) and belong to their artists, so they're not in here. the orange sun is mine, take it.

take whatever you want, it's [MIT](LICENSE). only `home/` (zsh and nvim) is [GPL-3.0](home/LICENSE), because gh0stzk's is.

see you, space cowboy.
