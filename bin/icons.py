"""Pixel-glyph folder and file icons, drawn in the palette's colours."""
from pathlib import Path

GLYPHS = {
    "home": "...#...|..###..|.#####.|#######|.##.##.|.##.##.",
    "down": "...#...|...#...|.#.#.#.|..###..|...#...|#######",
    "text": "#######|.......|#####..|.......|#######|.......|###....",
    "music": "..#####|..#...#|..#...#|..#...#|###.###|###.###",
    "image": "#######|#.....#|#.#...#|#...#.#|#..####|#######",
    "video": "##.....|####...|######.|#######|######.|####...|##.....",
    "desk": "#######|#.....#|#.....#|#######|...#...|.#####.",
    "code": "..#.#..|.#...#.|#.....#|.#...#.|..#.#..",
    "git": "##...##|##...##|.#..##.|.#.##..|.###...|##.....|##.....",
    "lock": "..###..|.#...#.|.#...#.|#######|###.###|#######",
    "star": "...#...|...#...|#######|.#####.|..###..|.##.##.|.#...#.",
    "cloud": "..###..|.#####.|#######|#######",
    "mail": "#######|##...##|#.#.#.#|#..#..#|#######",
    "zip": "..##...|...##..|..##...|...##..|..####.|..#..#.|..####.",
    "pdf": "###....|#..#...|###.###|#...#..|#...##.|....#..",
    "sheet": "#######|#..#..#|#######|#..#..#|#######",
    "gear": ".#.#.#.|#######|.##.##.|###.###|.##.##.|#######|.#.#.#.",
    "term": "#......|.#.....|..#....|.#.....|#..####",
    "font": "..###..|.##.##.|.##.##.|.#####.|.##.##.|.##.##.",
    "game": ".#####.|#.###.#|...#...|#.###.#|#######|##...##",
    "trash": "..###..|#######|.#.#.#.|.#.#.#.|.#.#.#.|.#####.",
    "net": "..###..|..###..|...#...|.#####.|.#...#.|##...##|##...##",
}
FOLDERS = [
    ("home", "home"), ("down", "download"), ("music", "music sound"), ("image", "picture photo image camera"), ("video", "video"),
    ("desk", "desktop"), ("git", "git repository"), ("code", "code development projects script html java"), ("lock", "private locked encrypted"),
    ("star", "favorite bookmark important"), ("cloud", "cloud drive dropbox mega sync"), ("mail", "mail"), ("game", "games steam"),
    ("text", "document text txt notes books obsidian templates wordprocessing"), ("net", "network remote public"), ("zip", "tar backup"),
    ("term", "linux root systemd"),
]
FILES = [
    ("sheet", "spreadsheet excel csv calc", "ok"), ("pdf", "pdf postscript", "alert"), ("image", "image drawing illustrator", "accent2"),
    ("music", "audio", "accent3"), ("video", "video", "accent3"), ("font", "font", "accent2"),
    ("zip", "zip tar compress archive 7z rar gzip bzip xz package rpm deb java-archive cd-image iso", "warn"),
    ("term", "shellscript executable x-sharedlib msdownload desktop appimage", "ok"),
    ("code", "python javascript typescript json html xml css csrc c++src chdr c++hdr rust x-go java ruby php perl lua sql yaml toml script kotlin swift haskell patch diff makefile cmake x-c", "accent"),
    ("lock", "pgp certificate key", "warn"), ("mail", "message rfc822", "accent2"), ("gear", "octet-stream config", "dim"),
]


def pixels(name, cx, cy, size, color):
    rows = GLYPHS[name].split("|")
    x0, y0 = cx - len(rows[0]) * size / 2, cy - len(rows) * size / 2
    cells = [(x0 + x * size, y0 + y * size) for y, r in enumerate(rows) for x, c in enumerate(r) if c == "#"]
    halo = "".join('<rect x="%.2f" y="%.2f" width="%.2f" height="%.2f"/>' % (x - 1, y - 1, size + 2, size + 2) for x, y in cells)
    core = "".join('<rect x="%.2f" y="%.2f" width="%.2f" height="%.2f"/>' % (x, y, size - .4, size - .4) for x, y in cells)
    return '<g fill="#%s"><g opacity=".22">%s</g>%s</g>' % (color, halo, core)


def outline(path, color, bg):
    glow = "".join('<path d="%s" stroke-width="%s" opacity="%s"/>' % (path, w, o) for w, o in ((9, .07), (6.5, .1), (4.5, .16)))
    return ('<path d="{p}" fill="#{b}" fill-opacity=".82"/><path d="{p}" fill="#{c}" fill-opacity=".13"/>'
            '<g fill="none" stroke="#{c}" stroke-linejoin="round">{g}<path d="{p}" stroke-width="2.2"/></g>').format(p=path, c=color, b=bg, g=glow)


def svg(body):
    return '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">%s</svg>\n' % body


def folder(p, glyph):
    c = p["accent"]
    body = outline("M6 16 Q6 12 10 12 H23 L28 18 H54 Q58 18 58 22 V49 Q58 53 54 53 H10 Q6 53 6 49 Z", c, p["bg"])
    body += '<path d="M11 25 H53" stroke="#%s" stroke-width="1.6" stroke-dasharray="3 2" opacity=".6"/>' % c
    return svg(body + (pixels(glyph, 32, 39, 2.8, p["accent2"]) if glyph else ""))


def page(p, glyph, color):
    body = outline("M14 9 Q14 6 17 6 H39 L50 17 V55 Q50 58 47 58 H17 Q14 58 14 55 Z", color, p["bg"])
    body += '<path d="M39 6 V17 H50" fill="none" stroke="#%s" stroke-width="2.2" stroke-linejoin="round"/>' % color
    return svg(body + pixels(glyph, 32, 36, 3, color))


def match(name, table):
    return next((row for row in table if any(w in name for w in row[1].split())), None)


def build(p, base, root):
    """base is Papirus: it tells which icon names exist. Everything else is inherited from it."""
    p = {k: v.lstrip("#") if isinstance(v, str) else v for k, v in p.items()}
    places, mimes = root / "scalable/places", root / "scalable/mimetypes"
    for d in (places, mimes):
        d.mkdir(parents=True, exist_ok=True)

    def put(d, kind, names, text):
        (d / ("fosforo-%s.svg" % kind)).write_text(text)
        for n in names:
            if not (d / n).is_symlink():
                (d / n).symlink_to("fosforo-%s.svg" % kind)

    groups = {}
    for f in (base / "48x48/places").glob("*.svg"):
        n = f.name.lower()
        if n.startswith(("folder", "inode-directory", "user-home", "user-desktop", "gtk-directory", "stock_folder", "gnome-home")):
            row = match(n, FOLDERS)
            groups.setdefault(row[0] if row else "", []).append(f.name)
    for g, names in groups.items():
        put(places, "folder-" + (g or "plain"), names, folder(p, g))
    put(places, "trash", ["user-trash.svg"], page(p, "trash", p["dim"]))
    put(places, "trash-full", ["user-trash-full.svg"], page(p, "trash", p["warn"]))

    groups = {}
    for f in (base / "48x48/mimetypes").glob("*.svg"):
        row = match(f.name.lower(), FILES) or ("text", "", "text")
        groups.setdefault((row[0], row[2]), []).append(f.name)
    for (g, color), names in groups.items():
        put(mimes, g, names, page(p, g, p[color]))
    section = "\n[scalable/%s]\nSize=64\nContext=%s\nType=Scalable\nMinSize=16\nMaxSize=512\n"
    (root / "index.theme").write_text("[Icon Theme]\nName=%s\nInherits=Papirus-Dark,Adwaita,hicolor\nDirectories=scalable/places,scalable/mimetypes\n" % root.name
                                      + section % ("places", "Places") + section % ("mimetypes", "MimeTypes"))
