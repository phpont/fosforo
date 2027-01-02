#!/bin/sh
# Rebuilds the shaders: src/build.sh
cd "$(dirname "$0")" || exit 1
qsb=$(command -v qsb || echo /usr/lib/qt6/bin/qsb)
font=${1:-$HOME/.local/share/fonts/fosforo/BlexMonoNerdFontMono-Regular.ttf}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
python3 glyphs.py "$font" >"$tmp/glyphs" || exit 1
for f in city cosmos journey; do cat world.glsl $f.frag >"$tmp/$f.frag"; done
cat world.glsl "$tmp/glyphs" pick.frag >"$tmp/pick.frag"
for f in halo draw; do cat ink.glsl $f.frag >"$tmp/$f.frag"; done
for f in "$tmp"/*.frag; do "$qsb" --glsl "300 es,330" -o "../$(basename "$f").qsb" "$f" || exit 1; done
