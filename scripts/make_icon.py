"""Draws Elisha's 1024x1024 app icon (no transparency, as the App Store requires).

Usage: python3 scripts/make_icon.py
Requires Pillow (pip install pillow).
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

S = 1024
OUT = Path(__file__).resolve().parent.parent / "Elisha/Assets.xcassets/AppIcon.appiconset/AppIcon.png"


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


img = Image.new("RGB", (S, S))
d = ImageDraw.Draw(img)

# Sky gradient
top, bottom = (90, 184, 245), (205, 240, 255)
for y in range(S):
    d.line([(0, y), (S, y)], fill=lerp(top, bottom, y / S))

# Sun with glow
glow = Image.new("RGBA", (S, S), (255, 210, 63, 0))
gd = ImageDraw.Draw(glow)
gd.ellipse([700, 70, 960, 330], fill=(255, 210, 63, 150))
glow = glow.filter(ImageFilter.GaussianBlur(40))
img = Image.alpha_composite(img.convert("RGBA"), glow).convert("RGB")
d = ImageDraw.Draw(img)
d.ellipse([740, 110, 920, 290], fill=(255, 210, 63))


def cloud(cx, cy, s):
    for dx, dy, r in [(-0.9, 0.15, 0.55), (0, -0.2, 0.75), (0.9, 0.15, 0.55), (0.4, 0.25, 0.6), (-0.4, 0.25, 0.6)]:
        x, y, rr = cx + dx * s, cy + dy * s, r * s
        d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=(255, 255, 255))


cloud(190, 210, 80)
cloud(860, 520, 55)

# Hills
d.ellipse([-300, 760, 700, 1400], fill=(142, 219, 106))
d.ellipse([350, 800, 1350, 1450], fill=(108, 203, 74))

# Balloon
cx, cy, rx, ry = 470, 470, 260, 285
coral, stripe = (255, 107, 107), (255, 210, 63)
d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=coral)
d.ellipse([cx - rx * 0.5, cy - ry, cx + rx * 0.5, cy + ry], fill=stripe)
d.ellipse([cx - rx * 0.16, cy - ry, cx + rx * 0.16, cy + ry], fill=coral)
# shine
shine = Image.new("RGBA", (S, S), (255, 255, 255, 0))
sd = ImageDraw.Draw(shine)
sd.ellipse([cx - rx * 0.78, cy - ry * 0.65, cx - rx * 0.48, cy - ry * 0.1], fill=(255, 255, 255, 90))
img = Image.alpha_composite(img.convert("RGBA"), shine).convert("RGB")
d = ImageDraw.Draw(img)

# face
ink = (43, 45, 66)
for ex in (cx - 62, cx + 62):
    d.ellipse([ex - 24, cy + 10 - 24, ex + 24, cy + 10 + 24], fill=ink)
    d.ellipse([ex - 2, cy + 10 - 14, ex + 12, cy + 10], fill=(255, 255, 255))
d.arc([cx - 60, cy + 20, cx + 60, cy + 110], start=20, end=160, fill=ink, width=16)
for chx in (cx - 120, cx + 120):
    d.ellipse([chx - 26, cy + 55 - 18, chx + 26, cy + 55 + 18], fill=(255, 150, 170))

# ropes + basket
rope = (139, 94, 60)
d.line([(cx - 130, cy + ry - 30), (cx - 70, cy + ry + 95)], fill=rope, width=12)
d.line([(cx + 130, cy + ry - 30), (cx + 70, cy + ry + 95)], fill=rope, width=12)
d.rounded_rectangle([cx - 95, cy + ry + 90, cx + 95, cy + ry + 200], radius=22, fill=(198, 139, 89), outline=rope, width=10)

# Letter block "a"
bx, by, bs = 720, 690, 200
d.rounded_rectangle([bx, by, bx + bs, by + bs], radius=36, fill=(46, 196, 182), outline=(255, 255, 255), width=12)
try:
    from PIL import ImageFont
    font = ImageFont.truetype("DejaVuSans-Bold.ttf", 170)
    d.text((bx + bs / 2, by + bs / 2 - 10), "a", font=font, fill=(255, 255, 255), anchor="mm")
except OSError:
    pass

img.save(OUT, "PNG")
print("wrote", OUT)
