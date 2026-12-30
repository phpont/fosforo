#!/bin/bash
# ./install.sh         sets everything up and adds a "Fosforo" entry to the login screen
# ./install.sh remove  takes the entry out and puts your app themes back
set -euo pipefail
repo=$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)
entry=/usr/share/wayland-sessions/fosforo.desktop
launcher=/usr/local/bin/fosforo-session
if [ "$(id -u)" = 0 ]; then echo "roda sem sudo, eu peço a senha quando precisar"; exit 1; fi

if [ "${1:-}" = remove ]; then
    sudo rm -f "$entry" "$launcher" /etc/sddm.conf.d/zzzzz-fosforo.conf
    sudo rm -rf /usr/share/sddm/themes/fosforo /var/lib/fosforo-login
    code --uninstall-extension fosforo.fosforo-theme >/dev/null 2>&1 || true
    "$repo/bin/fosforo" restaurar
    rm -f "$HOME/.local/bin/fosforo" "$HOME/.local/share/nautilus-python/extensions/fosforo-colors.py"
    rm -rf "$HOME"/.local/share/icons/fosforo-*
    echo "removido. O repo, a config e os pacotes ficaram onde estavam."
    exit 0
fi

need=()
has() { command -v "$1" >/dev/null || need+=("$2"); }
has cliphist cliphist
has wl-copy wl-clipboard
has brightnessctl brightnessctl
has wpctl wireplumber
has cava cava
has btop btop
has swaylock swaylock
has fuzzel fuzzel
has curl curl
has gsettings libglib2.0-bin
has nautilus nautilus
/usr/bin/python3 -c 'import PIL' 2>/dev/null || need+=(python3-pil)
/usr/bin/python3 -c 'import gi; gi.require_version("Nautilus", "4.0")' 2>/dev/null || need+=(python3-nautilus)
[ ${#need[@]} = 0 ] || sudo apt-get install -y "${need[@]}"
if ! command -v quickshell >/dev/null; then
    if ! apt-cache policy quickshell | grep -q backports; then
        printf 'Types: deb\nURIs: http://deb.debian.org/debian\nSuites: trixie-backports\nComponents: main\nSigned-By: /usr/share/keyrings/debian-archive-keyring.gpg\n' |
            sudo tee /etc/apt/sources.list.d/debian-backports.sources >/dev/null
        sudo apt-get update
    fi
    sudo apt-get install -y -t trixie-backports quickshell
fi
command -v niri >/dev/null || { echo "falta o niri (26.04 ou mais novo)"; exit 1; }

get() { # url sha256 destination
    local tmp; tmp=$(mktemp -d)
    curl -fL --progress-bar -o "$tmp/a" "$1"
    echo "$2  $tmp/a" | sha256sum -c --quiet
    mkdir -p "$3"; tar -xJf "$tmp/a" -C "$3"; rm -rf "$tmp"
}
[ -x "$HOME/.local/opt/kitty/bin/kitty" ] ||
    get https://github.com/kovidgoyal/kitty/releases/download/v0.51.1/kitty-0.51.1-x86_64.txz \
        d309be978f017dbdcccae175d281092fefe7c8bc64478fa620581604ab0b53c0 "$HOME/.local/opt/kitty"
nerd=https://github.com/ryanoasis/nerd-fonts/releases/download/v3.5.1
fonts=$HOME/.local/share/fonts/fosforo
font() { ls "$fonts/$1"* >/dev/null 2>&1 || { get "$nerd/$2.tar.xz" "$3" "$fonts"; fc-cache -f "$fonts"; }; }
font BlexMonoNerdFontMono IBMPlexMono 3d226683be9fc35f98683837568497f300307bc9b7aefc1617a368f190ef963a
font CommitMonoNerdFontMono CommitMono 7ee1e16909f0fd05cee30db4299753c33a6134c418c828d6d8523d246ee3f836
font DepartureMonoNerdFontMono DepartureMono 7d2d86db20730e26ee4fc926e3c64429d6f9da6fce91e74c325fe1c5ee74d9ee

# Login screen: the theme belongs to root, only colours and picture come from the user.
sudo install -d -o "$(id -un)" -g "$(id -gn)" -m 755 /var/lib/fosforo-login
theme=/usr/share/sddm/themes/fosforo
sudo install -d -m 755 "$theme"
sudo install -m 644 "$repo"/login/* "$theme/"
sudo ln -sfn /var/lib/fosforo-login/theme.conf "$theme/theme.conf.user"
printf '[Theme]\nCurrent=fosforo\n' | sudo tee /etc/sddm.conf.d/zzzzz-fosforo.conf >/dev/null

if command -v code >/dev/null && ! ls -d "$HOME"/.vscode/extensions/fosforo.fosforo-theme-* >/dev/null 2>&1; then
    vsix=$(mktemp --suffix=.vsix)
    python3 "$repo/vscode/build.py" "$repo/templates/vscode.json" "$vsix"
    code --install-extension "$vsix" >/dev/null 2>&1 || echo "não consegui instalar o tema do VS Code"
    rm -f "$vsix"
fi

mkdir -p "$HOME/.local/bin" "$HOME/.config/fosforo"
ln -sfn "$repo/bin/fosforo" "$HOME/.local/bin/fosforo"
mkdir -p "$HOME/.local/share/nautilus-python/extensions"
ln -sfn "$repo/apps/nautilus/fosforo-colors.py" "$HOME/.local/share/nautilus-python/extensions/fosforo-colors.py"
[ -e "$HOME/.config/fosforo/config.json" ] || echo '{}' >"$HOME/.config/fosforo/config.json"
"$repo/bin/fosforo" aplicar
niri validate -c "$repo/niri/config.kdl"
sed "s|@REPO@|$repo|" "$repo/session/fosforo-session" | sudo install -m 755 /dev/stdin "$launcher"
sudo install -m 644 "$repo/session/fosforo.desktop" "$entry"
echo "pronto. Sai da sessão e escolhe \"Fosforo (niri)\" na tela de login."
