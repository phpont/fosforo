#!/bin/bash
# Run this from inside the fosforo session once you are happy with it.
# Archives Noctalia and the old niri sessions, then removes them.
set -euo pipefail
repo=$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)
[ "${FOSFORO:-}" = 1 ] || { echo "entra primeiro na sessão Fosforo e roda de lá"; exit 1; }
[ -n "$("$repo/bin/fosforo-ui" locked 2>/dev/null)" ] || { echo "a interface não respondeu, melhor não remover nada agora"; exit 1; }
cd "$HOME"
old=()
for p in .config/{noctalia,niri,niri-v5} .local/state/{noctalia,noctalia-*,sddm-login-identity,sddm-blue-core-noctalia} .local/share/noctalia; do
    [ -e "$p" ] && old+=("$p")
done
sys=()
for p in /usr/local/bin/{noctalia-*,sddm-*-rollback,niri-paulo-*} /usr/local/sbin/noctalia-* /usr/local/libexec/noctalia-* \
    /etc/systemd/system/noctalia-sddm-sync.* /etc/sddm.conf.d/{theme.conf,zzzz-noctalia-theme.conf} \
    /usr/share/wayland-sessions/niri-paulo* /usr/share/sddm/themes/blue-core* /etc/apt/sources.list.d/noctalia-*; do
    [ -e "$p" ] && sys+=("$p")
done
printf 'vai arquivar e remover:\n'; printf '  %s\n' "${old[@]}" "${sys[@]}" "pacotes: noctalia noctalia-data fonts-noctalia-tabler"
[ "${1:-}" = --ver ] && exit 0
read -rp "continuar? [s/N] " ok; [ "$ok" = s ] || exit 0
dir="$HOME/.local/share/rice-backups"; mkdir -p "$dir"
file="$dir/$(date +%F)-noctalia.tar.zst"
[ ! -e "$file" ] || { echo "já existe $file"; exit 1; }
sudo tar --zstd -cf "$file" "${old[@]}" "${sys[@]}"
sudo chown "$(id -u):$(id -g)" "$file"; chmod 600 "$file"
tar --zstd -tf "$file" >/dev/null
sudo systemctl disable --now noctalia-sddm-sync.path 2>/dev/null || true
sudo rm -rf "${sys[@]}"
sudo rm -rf "${old[@]}"
sudo systemctl daemon-reload
sudo apt-get purge -y noctalia noctalia-data fonts-noctalia-tabler
# From here on there is no other session to hand the theme files back to.
touch "$HOME/.local/state/fosforo/definitivo"
rm -rf "$HOME/.local/state/fosforo/original" "$HOME/.local/state/fosforo/icon-theme"
echo "pronto, agora é só o fosforo. Backup em $file"
