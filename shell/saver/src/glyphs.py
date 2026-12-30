#!/usr/bin/python3
"""Measures how much ink each character has in six spots, so the shader can match shapes and not only brightness."""
import sys
from PIL import Image, ImageDraw, ImageFont

CHARS = " .:-=+*#%@,'`_~|/\\()<>LJ7TYVXoxzivnu\"^;!"
S = 8
font = ImageFont.truetype(sys.argv[1], 13 * S)
w, h = round(font.getlength("0")), 16 * S
rows = []
for c in CHARS:
    im = Image.new("L", (w, h))
    ImageDraw.Draw(im).text((w / 2, h / 2 + S * 4), c, 255, font, anchor="ms")
    v = [sum(im.crop((x * w // 2, y * h // 3, (x + 1) * w // 2, (y + 1) * h // 3)).tobytes()) for y in range(3) for x in range(2)]
    rows.append(v)
top = max(max(r) for r in rows)
print("const int COUNT = %d;" % len(CHARS))
for n, side in (("LEFT", 0), ("RIGHT", 1)):
    print("const vec3 %s[COUNT] = vec3[COUNT](%s);" % (n, ", ".join("vec3(%.2f, %.2f, %.2f)" % tuple(r[i * 2 + side] / top for i in range(3)) for r in rows)))
