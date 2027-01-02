#!/bin/bash
# ./install.sh          sets everything up and adds "Fosforo (niri)" to the login screen
# ./install.sh --home   same, plus my zsh and nvim (your current ones are kept as .before-fosforo)
# ./install.sh --boot   only the boot: GRUB menu and boot animation, same scene as the login (Debian)
# ./install.sh remove   takes the entry out and puts your app themes back
set -euo pipefail
repo=$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)
entry=/usr/share/wayland-sessions/fosforo.desktop
launcher=/usr/local/bin/fosforo-session
theme=/usr/share/sddm/themes/fosforo
state=$HOME/.local/state/fosforo
say() { printf '\033[1;35m▸\033[0m %s\n' "$*"; }
die() { echo "$*" >&2; exit 1; }
[ "$(id -u)" != 0 ] || die "run it without sudo, it asks when needed"

boot_remove() {
    [ -e /etc/default/grub.d/fosforo.cfg ] || return 0
    say "boot, back to stock"
    sudo rm -f /etc/default/grub.d/fosforo.cfg
    sudo /usr/sbin/update-grub
    sudo systemctl disable --now fosforo-boot.path 2>/dev/null || true
    sudo rm -f /etc/systemd/system/fosforo-boot.{path,service} /etc/systemd/system/plymouth-{start,poweroff,reboot,halt}.service.d/fosforo.conf
    sudo rmdir --ignore-fail-on-non-empty /etc/systemd/system/plymouth-{start,poweroff,reboot,halt}.service.d
    sudo rm -rf /boot/grub/themes/fosforo /usr/share/plymouth/themes/fosforo /usr/local/lib/fosforo-boot /usr/local/share/fonts/fosforo
    sudo systemctl daemon-reload
}

# Options and pictures only. The kernel, the initramfs and the EFI partition are never touched.
boot_install() {
    [ -x /usr/sbin/update-grub ] && [ -d /etc/default/grub.d ] && [ -d /boot/grub ] || die "--boot only knows Debian with GRUB"
    [ -d /var/lib/fosforo-login ] || die "run ./install.sh first, the boot copies the login"
    [ -x /usr/sbin/plymouthd ] || sudo apt-get install -y --no-install-recommends plymouth plymouth-label
    local lib=/usr/local/lib/fosforo-boot fonts=$HOME/.local/share/fonts/fosforo cfg=/etc/default/grub.d/fosforo.cfg new
    say "boot theme"
    sudo install -d -m 755 $lib /usr/local/share/fonts/fosforo /boot/grub/themes/fosforo /usr/share/plymouth/themes/fosforo
    sudo install -m 644 "$repo"/boot/{render.py,grub.txt,plymouth.script} "$fonts/DepartureMonoNerdFontMono-Regular.otf" "$fonts/BlexMonoNerdFontMono-Bold.ttf" $lib/
    sudo install -m 644 "$fonts/DepartureMonoNerdFontMono-Regular.otf" /usr/local/share/fonts/fosforo/
    sudo fc-cache /usr/local/share/fonts/fosforo
    for u in start poweroff reboot halt; do
        sudo install -Dm 644 "$repo/boot/plymouth.conf" "/etc/systemd/system/plymouth-$u.service.d/fosforo.conf"
    done
    sudo install -m 644 "$repo"/boot/fosforo-boot.{path,service} /etc/systemd/system/
    sudo systemctl daemon-reload
    sudo systemctl start fosforo-boot.service
    sudo systemctl enable --now fosforo-boot.path
    [ -s /boot/grub/themes/fosforo/theme.txt ] && [ -s /usr/share/plymouth/themes/fosforo/fosforo.plymouth ] || die "the theme was not drawn, boot left as it was"

    say "GRUB"
    sudo cp "$repo/boot/grub.cfg" $cfg
    # Some laptops have a dead sensor hub that holds the boot for 10 s.
    if sudo journalctl -k -b --no-pager | grep 'ISH: hw start failed' >/dev/null; then
        echo 'GRUB_CMDLINE_LINUX_DEFAULT="$GRUB_CMDLINE_LINUX_DEFAULT modprobe.blacklist=intel_ish_ipc"' | sudo tee -a $cfg >/dev/null
    fi
    new=/boot/grub/grub.cfg.fosforo
    if sudo /usr/sbin/grub-mkconfig -o $new && sudo grub-script-check $new && sudo grep -q "initrd" $new; then
        sudo cp -n /boot/grub/grub.cfg /boot/grub/grub.cfg.before-fosforo
        sudo mv $new /boot/grub/grub.cfg
    else
        sudo rm -f $new $cfg
        die "GRUB did not like it, boot left as it was"
    fi
}

if [ "${1:-}" = remove ]; then
    boot_remove
    sudo rm -f "$entry" "$launcher" /etc/sddm.conf.d/zzzzz-fosforo.conf
    sudo rm -rf "$theme" /var/lib/fosforo-login
    code --uninstall-extension fosforo.fosforo-theme >/dev/null 2>&1 || true
    rm -f "$state/permanent"
    "$repo/bin/fosforo" restore
    for v in 3.0 4.0; do
        [ ! -e "$HOME/.config/gtk-$v/gtk.css" ] || sed -i --follow-symlinks '/^@import url("fosforo.css");$/d' "$HOME/.config/gtk-$v/gtk.css"
    done
    rm -f "$HOME/.local/bin/fosforo" "$HOME/.local/bin/cheatsheet" "$HOME/.local/share/nautilus-python/extensions/fosforo-colors.py"
    rm -rf "$HOME"/.local/share/icons/fosforo-*
    echo "removed. The repo, config and packages are still there."
    exit 0
fi
if [ "${1:-}" = --boot ]; then
    boot_install
    echo "done, you'll see it on the next boot. ./install.sh --boot-remove undoes only this."
    exit 0
fi
if [ "${1:-}" = --boot-remove ]; then boot_remove; exit 0; fi
case "${1:-}" in "" | --home) ;; *) sed -n '2,5s/^# //p' "$0"; exit 1 ;; esac

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
missing() { for c in "$@"; do command -v "$c" >/dev/null || return 0; done; return 1; }
get() { # url sha256 file
    curl -fL --retry 3 --progress-bar -o "$3" "$1"
    echo "$2  $3" | sha256sum -c --quiet
}

# Packages. Same list everywhere, only the names change.
if command -v apt-get >/dev/null; then
    say "packages (Debian)"
    pkgs=(curl git unzip xz-utils fontconfig gcc libc6-dev cliphist wl-clipboard brightnessctl wireplumber pipewire pipewire-pulse cava btop
        swaylock fuzzel libglib2.0-bin libnotify-bin nautilus python3-pil python3-gi python3-nautilus grim playerctl
        papirus-icon-theme upower network-manager bluez polkitd xdg-desktop-portal-gnome xdg-desktop-portal-gtk
        qt6-svg-plugins qt6-image-formats-plugins qt6-wayland qml6-module-qtquick qml6-module-qtquick-effects qml6-module-qtquick-shapes
        qml6-module-qtquick-window qml6-module-qtquick-controls qml6-module-qtquick-layouts
        dbus-user-session libpam-systemd ca-certificates gvfs gvfs-backends pipewire-alsa libgl1-mesa-dri fonts-noto-core)
    installed() { [ "$(dpkg-query -W -f='${db:Status-Status}' "$1" 2>/dev/null)" = installed ]; }
    refresh() { sudo apt-get update; }
    # Without recommends: sddm alone would bring all of Plasma.
    add() { sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "$@"; }
elif command -v pacman >/dev/null; then
    say "packages (Arch)"
    pkgs=(curl git unzip xz fontconfig gcc niri xwayland-satellite quickshell kitty yazi cliphist wl-clipboard brightnessctl wireplumber
        pipewire pipewire-pulse cava btop swaylock fuzzel libnotify nautilus python python-pillow python-gobject nautilus-python grim
        playerctl papirus-icon-theme adw-gtk-theme upower networkmanager bluez polkit xdg-desktop-portal-gnome xdg-desktop-portal-gtk
        qt6-svg qt6-imageformats qt6-declarative qt6-wayland)
    installed() { pacman -Q "$1" >/dev/null 2>&1; }
    refresh() { :; }
    # Partial upgrades break Arch.
    add() { sudo pacman -Syu --needed --noconfirm "$@"; }
elif command -v dnf >/dev/null; then
    say "packages (Fedora)"
    pkgs=(curl git unzip xz tar fontconfig gcc niri xwayland-satellite quickshell kitty cliphist wl-clipboard brightnessctl wireplumber
        pipewire-pulseaudio cava btop swaylock fuzzel libnotify nautilus python3-pillow python3-gobject nautilus-python grim playerctl
        papirus-icon-theme adw-gtk3-theme upower NetworkManager-wifi bluez polkit xdg-desktop-portal-gnome xdg-desktop-portal-gtk
        qt6-qtsvg qt6-qtimageformats qt6-qtdeclarative qt6-qtwayland)
    installed() { rpm -q "$1" >/dev/null 2>&1; }
    refresh() { :; }
    add() { sudo dnf install -y "$@"; }
else
    die "I only know apt, pacman and dnf"
fi
# A login manager only if there is none. Another one is left alone, it lists the session too.
[ -e /etc/systemd/system/display-manager.service ] || { pkgs+=(sddm); ! command -v apt-get >/dev/null || pkgs+=(xserver-xorg); }
need=()
for p in "${pkgs[@]}"; do installed "$p" || need+=("$p"); done
[ ${#need[@]} = 0 ] || { refresh; add "${need[@]}"; }

if command -v apt-get >/dev/null; then
    if missing quickshell; then
        say "quickshell, from backports"
        if ! apt-cache policy quickshell | grep -q 'Candidate: [0-9]'; then
            printf 'Types: deb\nURIs: http://deb.debian.org/debian\nSuites: trixie-backports\nComponents: main\nSigned-By: /usr/share/keyrings/debian-archive-keyring.gpg\n' |
                sudo tee /etc/apt/sources.list.d/debian-backports.sources >/dev/null
            sudo apt-get update
        fi
        add -t trixie-backports quickshell
    fi
    if missing niri xwayland-satellite; then
        say "niri isn't packaged for Debian, building it (10 to 20 min, once)"
        add cargo rustc gcc clang pkg-config libudev-dev libgbm-dev libxkbcommon-dev libegl1-mesa-dev libwayland-dev libinput-dev libdbus-1-dev \
            libsystemd-dev libseat-dev libpipewire-0.3-dev libpango1.0-dev libdisplay-info-dev libxcb1-dev libxcb-cursor-dev xwayland
        build() { # name repo tag commit
            git -c advice.detachedHead=false clone -q --depth 1 --branch "$3" "https://github.com/$2" "$tmp/$1"
            [ "$(git -C "$tmp/$1" rev-parse HEAD)" = "$4" ] || die "$1 $3 is not the commit I expected"
            (cd "$tmp/$1" && CARGO_HOME="$tmp/cargo" cargo build --release --locked)
            sudo install -m 755 "$tmp/$1/target/release/$1" "/usr/local/bin/$1"
        }
        if missing niri; then
            build niri niri-wm/niri v26.04 8ed0da44d974c32c6877d2f4630c314da0717ecb
            [ -e /usr/share/xdg-desktop-portal/niri-portals.conf ] ||
                sudo install -Dm 644 "$tmp/niri/resources/niri-portals.conf" /usr/local/share/xdg-desktop-portal/niri-portals.conf
        fi
        missing xwayland-satellite && build xwayland-satellite Supreeeme/xwayland-satellite v0.8.3 b83eab900644e4c7c77982ce3d44cb490f0c5e1d
    fi
fi
missing niri quickshell && die "niri or quickshell is still missing"

arch=$(uname -m)
mkdir -p "$HOME/.local/bin"
if missing kitty && [ ! -x "$HOME/.local/opt/kitty/bin/kitty" ]; then
    say "kitty"
    case $arch in
        x86_64) k=x86_64 h=d309be978f017dbdcccae175d281092fefe7c8bc64478fa620581604ab0b53c0 ;;
        aarch64) k=arm64 h=9c3e8e38a5068c511e3a94e065cbd2c5af4922d76d2d205d5084018e8572648d ;;
        *) die "no kitty build for $arch" ;;
    esac
    get "https://github.com/kovidgoyal/kitty/releases/download/v0.51.1/kitty-0.51.1-$k.txz" $h "$tmp/kitty.txz"
    mkdir -p "$HOME/.local/opt/kitty"
    tar -xJf "$tmp/kitty.txz" -C "$HOME/.local/opt/kitty"
fi
if missing yazi && [ ! -x "$HOME/.local/bin/yazi" ] && [ ! -x "$HOME/.cargo/bin/yazi" ]; then
    say "yazi"
    case $arch in
        x86_64) h=b977351968206c0b78d2ef5bf21351685cc191b58a4c7e1c98c37db5d0a381f8 ;;
        aarch64) h=91a37cdb3aa49f903aab6af57bca708935acb6def1d9f218716ab414f0a3a8b1 ;;
        *) die "no yazi build for $arch" ;;
    esac
    get "https://github.com/sxyazi/yazi/releases/download/v26.1.22/yazi-$arch-unknown-linux-musl.zip" $h "$tmp/yazi.zip"
    unzip -q "$tmp/yazi.zip" -d "$tmp"
    install -m 755 "$tmp/yazi-$arch-unknown-linux-musl"/{yazi,ya} "$HOME/.local/bin/"
fi

fonts=$HOME/.local/share/fonts/fosforo
font() { # file archive sha256
    ls "$fonts/$1"* >/dev/null 2>&1 && return
    say "font $2"
    get "https://github.com/ryanoasis/nerd-fonts/releases/download/v3.5.1/$2.tar.xz" "$3" "$tmp/$2.tar.xz"
    mkdir -p "$fonts"
    tar -xJf "$tmp/$2.tar.xz" -C "$fonts"
}
font BlexMonoNerdFontMono IBMPlexMono 3d226683be9fc35f98683837568497f300307bc9b7aefc1617a368f190ef963a
font CommitMonoNerdFontMono CommitMono 7ee1e16909f0fd05cee30db4299753c33a6134c418c828d6d8523d246ee3f836
font DepartureMonoNerdFontMono DepartureMono 7d2d86db20730e26ee4fc926e3c64429d6f9da6fce91e74c325fe1c5ee74d9ee
fc-cache "$fonts"

# personal/ only exists in a checkpoint made by "fosforo pack".
mkdir -p "$HOME/.config/fosforo" "$state" "$HOME/Pictures/Wallpapers"
if [ -d "$repo/personal" ]; then
    say "your settings and wallpapers"
    cp -n "$repo"/personal/{config.json,niri.kdl,cheatsheet.txt} "$HOME/.config/fosforo/" 2>/dev/null || true
    cp -n "$repo"/personal/wallpapers/* "$HOME/Pictures/Wallpapers/" 2>/dev/null || true
    pic=$(cat "$repo/personal/wallpaper" 2>/dev/null || true)
    [ -e "$state/wallpaper" ] || [ ! -f "$HOME/Pictures/Wallpapers/$pic" ] || echo "$HOME/Pictures/Wallpapers/$pic" >"$state/wallpaper"
fi
[ -e "$HOME/.config/fosforo/config.json" ] || echo '{}' >"$HOME/.config/fosforo/config.json"

if [ "${1:-}" = --home ]; then
    say "zsh and nvim"
    missing zsh nvim eza fzf && add zsh neovim eza fzf
    swap() { # source destination
        [ -L "$2" ] && [ "$(readlink -f "$2")" = "$1" ] && return
        if [ -e "$2" ]; then
            diff -rq "$1" "$2" >/dev/null 2>&1 && return
            [ ! -e "$2.before-fosforo" ] || { say "kept your $2, $2.before-fosforo is already there"; return; }
            mv "$2" "$2.before-fosforo"
        fi
        mkdir -p "$(dirname "$2")"
        cp -r "$1" "$2"
    }
    swap "$repo/home/zshrc" "$HOME/.zshrc"
    mkdir -p "$HOME/.config/zsh"
    cp -r "$repo/home/art" "$HOME/.config/zsh/"
    swap "$repo/home/nvim" "$HOME/.config/nvim"
    for p in Aloxaf/fzf-tab zsh-users/zsh-history-substring-search; do
        [ -d "$HOME/.config/zsh/plugins/${p#*/}" ] || git clone -q --depth 1 "https://github.com/$p" "$HOME/.config/zsh/plugins/${p#*/}"
    done
fi

# GTK apps only read our colours if gtk.css asks for them.
for v in 3.0 4.0; do
    css=$HOME/.config/gtk-$v/gtk.css
    mkdir -p "${css%/*}"
    touch "$css"
    ! grep -q '"fosforo.css"' "$css" || continue
    # After the other imports, the last one wins.
    at=$(grep -n '^@import' "$css" | tail -n 1 | cut -d: -f1 || true)
    { head -n "${at:-0}" "$css"; echo '@import url("fosforo.css");'; tail -n "+$((${at:-0} + 1))" "$css"; } >"$tmp/gtk.css"
    cat "$tmp/gtk.css" >"$css"
done
if command -v gsettings >/dev/null && [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
    gsettings set org.gnome.desktop.interface color-scheme prefer-dark || true
    for d in /usr/share/themes "$HOME/.themes" "$HOME/.local/share/themes"; do
        [ ! -d "$d/adw-gtk3-dark" ] || { gsettings set org.gnome.desktop.interface gtk-theme adw-gtk3-dark || true; break; }
    done
fi

# Login screen: the theme belongs to root, only colours and picture come from the user.
if command -v sddm >/dev/null; then
    say "login screen"
    sudo install -d -o "$(id -un)" -g "$(id -gn)" -m 755 /var/lib/fosforo-login
    sudo install -d -m 755 "$theme" /etc/sddm.conf.d
    sudo install -m 644 "$repo"/login/* "$fonts/BlexMonoNerdFontMono-Regular.ttf" "$fonts/DepartureMonoNerdFontMono-Regular.otf" "$theme/"
    sudo ln -sfn /var/lib/fosforo-login/theme.conf "$theme/theme.conf.user"
    printf '[Theme]\nCurrent=fosforo\n' | sudo tee /etc/sddm.conf.d/zzzzz-fosforo.conf >/dev/null
    [ -e /etc/systemd/system/display-manager.service ] || sudo systemctl enable sddm || true
fi

if command -v code >/dev/null && ! ls -d "$HOME"/.vscode/extensions/fosforo.fosforo-theme-* >/dev/null 2>&1; then
    /usr/bin/python3 "$repo/vscode/build.py" "$repo/templates/vscode.json" "$tmp/fosforo.vsix"
    code --install-extension "$tmp/fosforo.vsix" >/dev/null 2>&1 || echo "could not install the VS Code theme"
fi

say "colours and session"
ln -sfn "$repo/bin/fosforo" "$HOME/.local/bin/fosforo"
cc -O2 -o "$repo/bin/fosforo-keys" "$repo/keys/keys.c"
cc -O2 -o "$repo/bin/fosforo-drop" "$repo/drop/drop.c"
ln -sfn "$repo/bin/fosforo-keys" "$HOME/.local/bin/cheatsheet"
mkdir -p "$HOME/.local/share/nautilus-python/extensions"
ln -sfn "$repo/apps/nautilus/fosforo-colors.py" "$HOME/.local/share/nautilus-python/extensions/fosforo-colors.py"
"$repo/bin/fosforo" apply
out=$(niri validate -c "$repo/niri/config.kdl" 2>&1) || die "niri does not like the config:"$'\n'"$out"
sed "s|@REPO@|$repo|" "$repo/session/fosforo-session" | sudo install -m 755 /dev/stdin "$launcher"
sudo install -Dm 644 "$repo/session/fosforo.desktop" "$entry"
echo "done. Log out and pick \"Fosforo (niri)\" on the login screen. Keep this folder where it is, the session runs from it."
