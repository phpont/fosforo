#!/usr/bin/python3
"""Draws the GRUB and Plymouth themes. Runs as root, so it only trusts colours that look like colours and re-encodes the picture."""
import hashlib
import io
import math
import os
import re
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

HERE = Path(__file__).resolve().parent
SRC = Path(os.environ.get("FOSFORO_LOGIN", "/var/lib/fosforo-login"))
GRUB = Path(os.environ.get("FOSFORO_GRUB", "/boot/grub/themes/fosforo"))
PLY = Path(os.environ.get("FOSFORO_PLYMOUTH", "/usr/share/plymouth/themes/fosforo"))
PIXEL = HERE / "DepartureMonoNerdFontMono-Regular.otf"
MONO = HERE / "BlexMonoNerdFontMono-Bold.ttf"
BASE = {"bg": "#190a03", "text": "#f7dfd5", "dim": "#ba998b", "line": "#6b4a3c", "accent": "#fd9566", "accent2": "#e6c27a", "alert": "#f66d67"}
DIGITS = ["111101101101111", "010110010010111", "111001111100111", "111001111001111", "101101111001001",
          "111100111001111", "111100111101111", "111001001001001", "111101111101111", "111101111001111"]
FRAMES = 150


def source():
    colours = dict(BASE)
    try:
        for k, v in re.findall(r"(?m)^(\w+)=(#[0-9a-fA-F]{6})$", (SRC / "theme.conf").read_text()[:20000]):
            if k in colours:
                colours[k] = v
    except (OSError, ValueError):
        pass
    try:
        with open(os.open(SRC / "background.jpg", os.O_RDONLY | os.O_NOFOLLOW), "rb") as f:
            picture = f.read(30_000_000)
    except OSError:
        picture = b""
    return colours, picture


def screen():
    for d in sorted(Path("/sys/class/drm").glob("card*-*")):
        try:
            if (d / "status").read_text().strip() == "connected":
                w, h = (d / "modes").read_text().split()[0].split("x")
                return int(w), int(h)
        except (OSError, ValueError, IndexError):
            pass
    return 1920, 1080


def rgb(c):
    return tuple(int(c[i:i + 2], 16) for i in (1, 3, 5))


def save(im, path, **kw):
    buf = io.BytesIO()
    im.save(buf, "JPEG" if path.suffix == ".jpg" else "PNG", **kw)
    put(path, buf.getvalue())


def put(path, data):
    tmp = path.with_name("." + path.name)
    with open(tmp, "wb") as f:
        f.write(data)
        f.flush()
        os.fsync(f.fileno())
    tmp.chmod(0o644)
    os.replace(tmp, path)


def shade(im, colour, box, stops):
    """Vertical gradient of one colour, stops = alpha at top, middle and bottom."""
    x0, y0, x1, y1 = box
    n = max(1, y1 - y0)
    col = Image.new("L", (1, n))
    for y in range(n):
        t = y / n * 2
        a = stops[0] + (stops[1] - stops[0]) * t if t < 1 else stops[1] + (stops[2] - stops[1]) * (t - 1)
        col.putpixel((0, y), round(a * 255))
    im.paste(Image.new("RGB", (x1 - x0, n), colour), (x0, y0), col.resize((x1 - x0, n)))


def light(p):
    return sum(w * (v / 255 / 12.92 if v < 10.4 else ((v / 255 + 0.055) / 1.055) ** 2.4) for w, v in zip((0.2126, 0.7152, 0.0722), p))


def readable(im, col, area, spread):
    """Darkens behind the text only as much as the picture needs for a 4.5:1 contrast."""
    x0, y0, x1, y1 = area
    mask = Image.new("L", (im.width // 4, im.height // 4))
    ImageDraw.Draw(mask).rounded_rectangle([v // 4 for v in (x0 - spread, y0 - spread, x1 + spread, y1 + spread)], spread // 4, fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(spread / 10)).resize(im.size, Image.BICUBIC)
    flat, out = Image.new("RGB", im.size, col["bg"]), im
    for step in range(20):
        out = Image.composite(flat, im, mask.point(lambda v: v * step * 0.05))
        raw = out.crop(area).resize((160, 40)).tobytes()
        tones = sorted(light(raw[i:i + 3]) for i in range(0, len(raw), 3))
        if (min(light(col["accent"]), light(col["dim"])) + 0.05) / (tones[int(len(tones) * 0.98)] + 0.05) >= 4.7:
            break
    return out


def planet(turn):
    """Same planet as login/Scene.qml."""
    ramp, rows = " .:-=+*#%@", []
    for y in range(19):
        row = ""
        for x in range(43):
            u, v = (x - 21) / 12, (y - 9) / 6.6
            r2, tilt = u * u + v * v, v + u * 0.32
            ring = math.sqrt(u * u + tilt * tilt * 14)
            on = 1.36 < ring < 1.72
            if r2 < 1 and not (on and tilt > 0):
                z = math.sqrt(1 - r2)
                lon = math.atan2(u, z) + turn
                land = math.sin(lon * 3 + math.sin(v * 5) * 1.3) + math.cos(v * 7 + lon) * 0.6
                light = max(0, -u * 0.55 - v * 0.45 + z * 0.7)
                row += ramp[max(1, min(9, math.floor(light * 7 + land * 1.4 + 1.6)))]
            elif on:
                row += "·" if math.sin(math.atan2(tilt, u) * 9 + turn * 3) > -0.4 else "="
            else:
                row += " "
        rows.append(row)
    return rows


def digit(n, cell):
    """A digit of the login clock as a mask."""
    step, k = cell * 1.14, 4
    im = Image.new("L", (round(step * 2 + cell) * k, round(step * 4 + cell) * k))
    d = ImageDraw.Draw(im)
    for i, on in enumerate(DIGITS[n]):
        if on == "1":
            x, y = i % 3 * step * k, i // 3 * step * k
            d.rounded_rectangle((x, y, x + cell * k - 1, y + cell * k - 1), cell * 0.16 * k, 255)
    return im.resize((im.width // k, im.height // k), Image.LANCZOS)


def digits_font(cell, name):
    """GRUB can't draw the clock, but it can use it as a font. PF2 is simple enough to write by hand."""
    glyphs, gap = [], round(cell)
    for n in range(10):
        m = digit(n, cell)
        bits = "".join("1" if p > 127 else "0" for p in m.tobytes())
        bits += "0" * (-len(bits) % 8)
        glyphs.append((48 + n, m.width, m.height, bytes(int(bits[i:i + 8], 2) for i in range(0, len(bits), 8))))
    w, h = glyphs[0][1], glyphs[0][2]

    def section(tag, body):
        return tag + struct.pack(">I", len(body)) + body

    head = section(b"FILE", b"PFF2") + section(b"NAME", name.encode() + b"\0") + section(b"FAMI", b"Fosforo\0")
    head += section(b"WEIG", b"normal\0") + section(b"SLAN", b"normal\0") + section(b"PTSZ", struct.pack(">H", h))
    head += section(b"MAXW", struct.pack(">H", w)) + section(b"MAXH", struct.pack(">H", h))
    head += section(b"ASCE", struct.pack(">H", h)) + section(b"DESC", struct.pack(">H", 1))
    at = len(head) + 8 + 9 * len(glyphs) + 8
    index, data = b"", b""
    for code, gw, gh, bits in glyphs:
        index += struct.pack(">IBI", code, 0, at + len(data))
        data += struct.pack(">HHhhh", gw, gh, 0, 0, gw + gap) + bits
    return head + section(b"CHIX", index) + b"DATA" + b"\xff\xff\xff\xff" + data


def draw(c, picture):
    W, H = screen()
    s = max(0.6, min(W / 1920, H / 1080))
    px = lambda v: round(v * s)
    col = {k: rgb(v) for k, v in c.items()}
    try:
        im = Image.open(io.BytesIO(picture), formats=["JPEG"]).convert("RGB")
        f = max(W / im.width, H / im.height)
        im = im.resize((max(W, round(im.width * f)), max(H, round(im.height * f))), Image.LANCZOS)
        x, y = (im.width - W) // 2, (im.height - H) // 2
        im = im.crop((x, y, x + W, y + H))
    except (OSError, ValueError, Image.DecompressionBombError):
        im = Image.new("RGB", (W, H), col["bg"])
    shade(im, col["bg"], (0, 0, W, px(230)), (0.55, 0.2, 0))
    shade(im, col["bg"], (0, H - px(460), W, H), (0, 0.33, 0.9))

    mono = ImageFont.truetype(str(MONO), 12.5 * s)
    adv, line = mono.getlength("0"), sum(mono.getmetrics()) * 0.92
    pw, ph, pad = math.ceil(adv * 43), math.ceil(line * 19), px(14)
    left, top = W - px(52) - pw, px(30)
    halo = Image.new("L", (int(pw * 1.5), int(ph * 1.7)))
    ImageDraw.Draw(halo).ellipse((halo.width * 0.17, halo.height * 0.17, halo.width * 0.83, halo.height * 0.83), fill=150)
    halo = halo.filter(ImageFilter.GaussianBlur(halo.height * 0.09))
    im.paste(Image.new("RGB", halo.size, col["bg"]), (left - (halo.width - pw) // 2, top - (halo.height - ph) // 2), halo)

    bright = tuple(min(255, round(v * 1.12)) for v in col["accent"])

    def globe(turn):
        mask = Image.new("L", (pw + pad * 2, ph + pad * 2))
        d = ImageDraw.Draw(mask)
        for y, row in enumerate(planet(turn)):
            for x, ch in enumerate(row):
                if ch != " ":
                    d.text((pad + x * adv, pad + y * line), ch, 255, mono)
        glow = mask.filter(ImageFilter.GaussianBlur(5 * s)).point(lambda v: v * 0.55)
        out = Image.new("RGBA", mask.size, bright + (0,))
        out.putalpha(ImageChops.lighter(mask, glow))
        return out

    spot = (left - pad, top - pad)
    first = globe(0)

    cell = 27 * s
    dw, dh = digit(0, cell).size
    base = H - px(48 + 28 + 26) - dh
    im = readable(im, col, (px(52), base - px(6), px(1060), base + dh), px(110))
    im = readable(im, col, (px(52), px(34), px(300), px(104)), px(90))

    # Plymouth
    save(im, PLY / "background.png")
    for i in range(FRAMES):
        g = globe(i * 2 * math.pi / FRAMES) if i else first
        save(g, PLY / f"planet-{i}.png")
    for n in range(10):
        m = digit(n, cell)
        g = Image.new("L", (m.width + pad * 2, m.height + pad * 2))
        g.paste(m, (pad, pad))
        out = Image.new("RGBA", g.size, col["accent"] + (0,))
        out.putalpha(ImageChops.lighter(g, g.filter(ImageFilter.GaussianBlur(8 * s)).point(lambda v: v * 0.45)))
        save(out, PLY / f"digit-{n}.png")
    vals = {"X": px(52), "Y": base, "PAD": pad, "STEP": dw + round(cell), "PX": spot[0], "PY": spot[1], "FRAMES": FRAMES,
            "LIST": px(52) + dw * 2 + round(cell) + px(56), "ROW": px(36), "DROP": px(4), "IN": max(11, round(22 * s / 11) * 11) // 11 * 14, "FOOT": H - px(48 + 26), "SIZE": px(22), "TOP": px(40), "TOP2": px(40) + 28,
            "HOST": re.sub(r"[^\w.-]", "", os.uname().nodename)}
    for k in ("text", "dim", "accent", "accent2", "alert"):
        vals[k] = ", ".join("%.3f" % (v / 255) for v in col[k])
    fill = lambda t: re.sub(r"@(\w+)@", lambda m: str(vals[m[1]]), t)
    put(PLY / "fosforo.script", fill((HERE / "plymouth.script").read_text()).encode())
    put(PLY / "fosforo.plymouth", f"[Plymouth Theme]\nName=fosforo\nDescription=Same scene as the login\nModuleName=script\n\n[script]\nImageDir={PLY}\nScriptFile={PLY}/fosforo.script\n".encode())

    # GRUB
    im.paste(first, spot, first)
    save(im, GRUB / "background.jpg", quality=92, subsampling=0)
    size, row = max(11, round(22 * s / 11) * 11), px(36)
    dot = size // 11
    mark = Image.new("RGBA", (dot * 14, row), col["accent"] + (0,))
    save(mark, GRUB / "item_w.png")
    for i, n in enumerate((1, 2, 3, 4, 3, 2, 1)):
        y = (row - dot * 7) // 2 + i * dot
        ImageDraw.Draw(mark).rectangle((dot, y, dot + n * dot - 1, y + dot - 1), col["accent"] + (255,))
    save(mark, GRUB / "select_w.png")
    save(mark, PLY / "mark.png")
    bar = Image.new("RGBA", (px(6), px(6)), col["accent"] + (255,))
    save(bar, GRUB / "thumb_c.png")
    save(Image.new("RGBA", bar.size, col["text"] + (50,)), GRUB / "track_c.png")
    put(GRUB / "digits.pf2", digits_font(cell, "Fosforo Digits"))
    if not (GRUB / f"pixel-{size}.pf2").exists():
        with tempfile.TemporaryDirectory() as t:
            subprocess.run(["grub-mkfont", "-s", str(size), "-n", "Fosforo Pixel", "-r", "0x20-0x17f,0x2010-0x2027,0x2190-0x2193,0x2500-0x259f,0x25a0-0x25ff",
                            "-o", t + "/f.pf2", str(PIXEL)], check=True)
            for old in GRUB.glob("pixel-*.pf2"):
                old.unlink()
            put(GRUB / f"pixel-{size}.pf2", Path(t, "f.pf2").read_bytes())
    vals.update(c, MW=min(px(1100), W - vals["LIST"] - px(52)), MH=row * 4, DH=dh + 2, DW=dw * 2 + round(cell) * 2, FONT=f"Fosforo Pixel Regular {size}", BAR=px(6))
    put(GRUB / "theme.txt", fill((HERE / "grub.txt").read_text()).encode())


def main():
    if not (GRUB.is_dir() and PLY.is_dir()):
        sys.exit("fosforo-boot: not installed")
    done = GRUB / ".done"
    while True:
        colours, picture = source()
        h = hashlib.sha256(repr((sorted(colours.items()), screen(), os.uname().nodename)).encode() + picture)
        for f in ("render.py", "plymouth.script", "grub.txt"):
            h.update((HERE / f).read_bytes())
        if done.exists() and done.read_text() == h.hexdigest():
            break
        draw(colours, picture)
        put(done, h.hexdigest().encode())
        os.sync()


main()
