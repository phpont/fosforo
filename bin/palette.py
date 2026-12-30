import math
from PIL import Image

MOODS = ("faithful", "neon", "phosphor", "duotone", "mist", "amber")


def _lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def _gam(c):
    return 12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055


def rgb_to_lch(r, g, b):
    r, g, b = _lin(r / 255), _lin(g / 255), _lin(b / 255)
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    L = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s
    A = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
    B = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
    return L, math.hypot(A, B), math.degrees(math.atan2(B, A)) % 360


def _lch_to_lin(L, C, H):
    a, b = C * math.cos(math.radians(H)), C * math.sin(math.radians(H))
    l = (L + 0.3963377774 * a + 0.2158037573 * b) ** 3
    m = (L - 0.1055613458 * a - 0.0638541728 * b) ** 3
    s = (L - 0.0894841775 * a - 1.2914855480 * b) ** 3
    return (
        4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
        -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
        -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s,
    )


def lch_hex(L, C, H):
    L = min(max(L, 0.0), 1.0)
    while C > 0:
        if all(-0.0005 <= v <= 1.0005 for v in _lch_to_lin(L, C, H)):
            break
        C = max(0.0, C - 0.004)
    return "#" + "".join(
        "%02x" % round(255 * _gam(min(max(v, 0.0), 1.0))) for v in _lch_to_lin(L, C, H)
    )


def _luma(h):
    r, g, b = (_lin(int(h[i:i + 2], 16) / 255) for i in (1, 3, 5))
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a, b):
    x, y = sorted((_luma(a), _luma(b)), reverse=True)
    return (x + 0.05) / (y + 0.05)


def readable(L, C, H, bg, ratio):
    while L < 0.99 and contrast(lch_hex(L, C, H), bg) < ratio:
        L += 0.01
    return lch_hex(L, C, H)


def vivid(C, H, bg, ratio):
    """Lightness that keeps the most of this hue's colour and still reads well."""
    best = None
    for i in range(66, 87):
        L, c = i / 100, C
        while c > 0 and not all(-0.0005 <= v <= 1.0005 for v in _lch_to_lin(L, c, H)):
            c -= 0.004
        h = lch_hex(L, c, H)
        if contrast(h, bg) >= ratio:
            score = c - abs(L - 0.79) * 0.35
            if best is None or score > best[0]:
                best = (score, h)
    return best[1] if best else readable(0.80, C, H, bg, ratio)


def hue_gap(a, b):
    d = abs(a - b) % 360
    return min(d, 360 - d)


def hue_mix(a, b, t):
    d = (b - a + 540) % 360 - 180
    return (a + d * t) % 360


def analyse(path):
    im = Image.open(path)
    im.draft("RGB", (512, 512))
    im = im.convert("RGB")
    im.thumbnail((160, 160), Image.Resampling.BOX)
    raw = im.tobytes()
    px = [rgb_to_lch(*raw[i:i + 3]) for i in range(0, len(raw), 3)]
    n = len(px)
    bins = [[0.0, 0.0, 0.0, 0] for _ in range(36)]
    vivid = 0
    for L, C, H in px:
        if C < 0.035 or L < 0.16 or L > 0.985:
            continue
        vivid += 1
        b = bins[int(H // 10) % 36]
        w = C * (0.35 + min(L, 0.85))
        b[0] += w
        b[1] += w * C
        b[2] += w * L
        b[3] += 1
    smooth = []
    for i in range(36):
        a, b, c = bins[i - 1], bins[i], bins[(i + 1) % 36]
        smooth.append(b[0] + 0.5 * (a[0] + c[0]))
    peaks = []
    for i in sorted(range(36), key=lambda k: -smooth[k]):
        if smooth[i] <= 0 or bins[i][0] <= 0:
            break
        hue = i * 10 + 5
        if any(hue_gap(hue, p["h"]) < 35 for p in peaks):
            continue
        b = bins[i]
        peaks.append({"h": hue, "c": b[1] / b[0], "l": b[2] / b[0], "w": smooth[i], "area": b[3] / n})
    if peaks:
        top = peaks[0]["w"]
        peaks = [p for p in peaks if p["w"] > top * 0.05][:5]
    dark = sorted(px)[: max(1, n // 3)]
    ax = sum(C * math.cos(math.radians(H)) for _, C, H in dark) / len(dark)
    ay = sum(C * math.sin(math.radians(H)) for _, C, H in dark) / len(dark)
    small = im.resize((24, 14), Image.Resampling.BOX).tobytes()
    glare = max(("#%02x%02x%02x" % tuple(small[i:i + 3]) for i in range(0, len(small), 3)), key=_luma)
    return {
        "glare": glare,
        "peaks": peaks,
        "vivid": vivid / n,
        "dark_h": math.degrees(math.atan2(ay, ax)) % 360,
        "dark_c": math.hypot(ax, ay),
        "light": sum(p[0] for p in px) / n,
    }


def solid_enough(bg, glare, text):
    """Lowest opacity that keeps text readable over the brightest spot of the wallpaper."""
    a, b = ([int(h[i:i + 2], 16) for i in (1, 3, 5)] for h in (bg, glare))
    for o in range(50, 100):
        mix = "#%02x%02x%02x" % tuple(round(x * o / 100 + y * (1 - o / 100)) for x, y in zip(a, b))
        if contrast(text, mix) >= 5:
            return o / 100
    return 1.0


def build(path, mood="faithful"):
    info = analyse(path)
    peaks = info["peaks"]
    mono = info["vivid"] < 0.012 or not peaks
    if mono:
        h1, c1 = info["dark_h"] if info["dark_c"] > 0.008 else 250.0, 0.012
        h2, h3, c2, c3 = h1, h1, 0.02, 0.008
    else:
        p = peaks[0]
        h1, c1 = p["h"], min(max(p["c"] * 1.3, 0.085), 0.2)
        rest = peaks[1:]
        h2, c2 = (rest[0]["h"], min(max(rest[0]["c"], 0.07), 0.18)) if rest else ((h1 + 32) % 360, c1 * 0.8)
        h3, c3 = (rest[1]["h"], min(max(rest[1]["c"], 0.07), 0.18)) if len(rest) > 1 else ((h1 - 38) % 360, c1 * 0.7)
    hb = info["dark_h"] if info["dark_c"] > 0.008 else h1
    cb = 0.004 if mono else min(max(info["dark_c"] * 0.55, 0.012), 0.032)

    if mood == "neon":
        c1, c2, c3 = (max(c * 1.5, 0.17) if not mono else c for c in (c1, c2, c3))
    elif mood == "mist":
        c1, c2, c3, cb = c1 * 0.45, c2 * 0.45, c3 * 0.45, cb * 0.7
    elif mood == "phosphor":
        h2 = h3 = hb = h1
        c2, c3, cb = c1 * 0.75, c1 * 0.55, max(cb, 0.004 if mono else 0.018)
    elif mood == "duotone":
        h3, hb = h1, h2
        c3 = c1 * 0.6
    elif mood == "amber":
        mono = False
        h1, h2, h3, hb = 68.0, 48.0, 88.0, 55.0
        c1, c2, c3, cb = 0.165, 0.17, 0.13, 0.022

    lift = 0.02 if info["light"] > 0.75 else 0.0
    bg = lch_hex(0.165 + lift, cb, hb)
    s1 = lch_hex(0.205 + lift, cb * 1.15, hb)
    s2 = lch_hex(0.265 + lift, cb * 1.35, hb)
    line = lch_hex(0.43, max(cb * 1.6, c1 * 0.32), h1)
    out = {
        "bg": bg,
        "surface": s1,
        "raised": s2,
        "line": line,
        "text": readable(0.92, min(0.03, c1 * 0.22), h1, s2, 9),
        "dim": readable(0.71, min(0.045, c1 * 0.35), h1, s2, 4.6),
        "accent": vivid(c1, h1, s2, 5.2),
        "accent2": vivid(c2, h2, s2, 4.6),
        "accent3": vivid(c3, h3, s2, 4.6),
        "alert": readable(0.70, 0.17, 25, s2, 4.6),
        "ok": readable(0.80, 0.13, hue_mix(150, h1, 0.0 if mono else 0.12), s2, 4.6),
        "warn": readable(0.82, 0.13, hue_mix(85, h1, 0.0 if mono else 0.1), s2, 4.6),
    }
    out["on_accent"] = lch_hex(0.17, min(cb * 1.5, 0.04), h1)
    out["accent_soft"] = lch_hex(0.34, c1 * 0.45, h1)
    pull = {"phosphor": 0.55, "amber": 0.55, "duotone": 0.4}.get(mood, 0.16)
    cc = 0.07 if mood == "mist" else 0.16 if mood == "neon" else min(max(c1, 0.09), 0.14)
    base = {"red": 25, "green": 148, "yellow": 88, "blue": 255, "magenta": 325, "cyan": 200}
    order = ["red", "green", "yellow", "blue", "magenta", "cyan"]
    ansi = [s2] + [readable(0.74, cc, hue_mix(base[k], h1, pull if k != "red" else pull / 3), s2, 4.6) for k in order] + [out["text"]]
    ansi += [readable(0.56, 0.02, h1, bg, 4.6)] + [readable(0.83, cc * 0.9, hue_mix(base[k], h1, pull if k != "red" else pull / 3), s2, 6) for k in order]
    ansi += [lch_hex(0.97, 0.008, h1)]
    out["ansi"] = ansi
    out["min_opacity"] = solid_enough(bg, info["glare"], out["dim"])
    out["mood"] = mood
    out["mono"] = mono
    out["light_wall"] = info["light"] > 0.6
    out["swatches"] = [lch_hex(min(max(p["l"], 0.35), 0.85), p["c"], p["h"]) for p in peaks]
    return out


def audit(p):
    pairs = [(f, b) for f in ("text", "dim", "accent", "accent2", "accent3", "alert", "ok", "warn") for b in ("bg", "surface", "raised")]
    bad = [(f, b, round(contrast(p[f], p[b]), 2)) for f, b in pairs if contrast(p[f], p[b]) < 4.5]
    bad += [("ansi%d" % i, "bg", round(contrast(c, p["bg"]), 2)) for i, c in enumerate(p["ansi"]) if i and contrast(c, p["bg"]) < 4.5]
    if contrast(p["on_accent"], p["accent"]) < 4.5:
        bad.append(("on_accent", "accent", round(contrast(p["on_accent"], p["accent"]), 2)))
    return bad
