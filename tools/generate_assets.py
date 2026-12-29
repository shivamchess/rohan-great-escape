#!/usr/bin/env python3
"""Generate crisp procedural textures (PNG) and cute modern SVG icons for Rohan's Great Escape."""
import math
import os
import random
from PIL import Image, ImageDraw, ImageFont, ImageFilter

BASE_DIR = "/home/antigravity/rohan-party-escape/assets"
TEX_DIR = os.path.join(BASE_DIR, "textures")
ICON_DIR = os.path.join(BASE_DIR, "icons")
os.makedirs(TEX_DIR, exist_ok=True)
os.makedirs(ICON_DIR, exist_ok=True)

rng = random.Random(42)

def load_font(size):
    candidates = [
        "/home/antigravity/rohan-party-escape/assets/fonts/Fredoka.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    ]
    for path in candidates:
        if os.path.exists(path):
            try:
                return ImageFont.truetype(path, size)
            except Exception:
                pass
    return ImageFont.load_default()

def make_plaster(filename, base_rgb, speck_delta=10, warm_band=True):
    size = 512
    img = Image.new("RGB", (size, size), base_rgb)
    px = img.load()
    for y in range(size):
        for x in range(size):
            n = rng.randint(-speck_delta, speck_delta)
            wave = int(4 * math.sin(x * 0.04) * math.cos(y * 0.035))
            r = max(0, min(255, base_rgb[0] + n + wave))
            g = max(0, min(255, base_rgb[1] + n + wave))
            b = max(0, min(255, base_rgb[2] + n + wave))
            px[x, y] = (r, g, b)
    img = img.filter(ImageFilter.GaussianBlur(radius=0.8))
    if warm_band:
        draw = ImageDraw.Draw(img)
        # subtle decorative plaster vertical sheen
        for i in range(0, size, 128):
            draw.line([(i, 0), (i, size)], fill=tuple(max(0, c - 6) for c in base_rgb), width=1)
    img.save(os.path.join(TEX_DIR, filename))

def make_checker_tile(filename, col_a, col_b, grout_col, tiles=4, bevel=True):
    size = 512
    img = Image.new("RGB", (size, size), grout_col)
    draw = ImageDraw.Draw(img)
    step = size // tiles
    pad = 5
    for ty in range(tiles):
        for tx in range(tiles):
            c = col_a if (tx + ty) % 2 == 0 else col_b
            x0, y0 = tx * step + pad, ty * step + pad
            x1, y1 = (tx + 1) * step - pad, (ty + 1) * step - pad
            draw.rounded_rectangle([x0, y0, x1, y1], radius=8, fill=c)
            if bevel:
                hi = tuple(min(255, v + 12) for v in c)
                draw.line([(x0 + 8, y0 + 2), (x1 - 8, y0 + 2)], fill=hi, width=2)
                draw.line([(x0 + 2, y0 + 8), (x0 + 2, y1 - 8)], fill=hi, width=2)
            # slight fleck
            for _ in range(18):
                fx = rng.randint(x0 + 4, x1 - 4)
                fy = rng.randint(y0 + 4, y1 - 4)
                d = rng.randint(-8, 8)
                draw.point((fx, fy), fill=tuple(max(0, min(255, v + d)) for v in c))
    img.save(os.path.join(TEX_DIR, filename))

def make_terrazzo():
    size = 512
    base = (244, 236, 222)
    img = Image.new("RGB", (size, size), base)
    draw = ImageDraw.Draw(img)
    # 2x2 large marble floor tiles
    for i in range(0, size, 256):
        draw.line([(i, 0), (i, size)], fill=(214, 200, 182), width=4)
        draw.line([(0, i), (size, i)], fill=(214, 200, 182), width=4)
    chip_colors = [(216, 152, 128), (168, 198, 188), (226, 204, 156), (195, 190, 184), (255, 250, 240)]
    for _ in range(280):
        cx = rng.randint(0, size)
        cy = rng.randint(0, size)
        rad = rng.randint(2, 7)
        c = rng.choice(chip_colors)
        draw.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], fill=c)
    img.save(os.path.join(TEX_DIR, "floor_living.png"))

def make_wood_teak():
    size = 512
    img = Image.new("RGB", (size, size), (186, 126, 72))
    draw = ImageDraw.Draw(img)
    plank_h = 64
    for p in range(size // plank_h):
        y0 = p * plank_h
        tint = rng.randint(-14, 14)
        base_r, base_g, base_b = 186 + tint, 124 + tint // 2, 70 + tint // 3
        draw.rectangle([0, y0, size, y0 + plank_h], fill=(base_r, base_g, base_b))
        for g in range(18):
            gy = y0 + rng.randint(2, plank_h - 3)
            d = rng.randint(-16, 12)
            col = (max(0, min(255, base_r + d)), max(0, min(255, base_g + d)), max(0, min(255, base_b + d)))
            pts = [(x, gy + int(2.2 * math.sin(x * 0.03 + g))) for x in range(0, size + 16, 16)]
            draw.line(pts, fill=col, width=rng.randint(1, 2))
        draw.line([(0, y0), (size, y0)], fill=(120, 74, 38), width=3)
    img.save(os.path.join(TEX_DIR, "wood_teak.png"))

def make_rug_mandala():
    size = 512
    img = Image.new("RGB", (size, size), (235, 102, 86))
    draw = ImageDraw.Draw(img)
    # Borders
    draw.rectangle([16, 16, size - 16, size - 16], outline=(255, 240, 210), width=14)
    draw.rectangle([38, 38, size - 38, size - 38], outline=(62, 168, 160), width=12)
    draw.rectangle([62, 62, size - 62, size - 62], fill=(247, 198, 94))
    draw.rectangle([82, 82, size - 82, size - 82], fill=(56, 146, 142))
    # Mandala rings
    cx, cy = size // 2, size // 2
    for r, col in [(150, (255, 242, 214)), (128, (235, 102, 86)), (96, (250, 194, 88)), (62, (62, 168, 160)), (32, (255, 246, 226))]:
        draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=col)
    for k in range(16):
        ang = k * (2 * math.pi / 16)
        px = cx + math.cos(ang) * 112
        py = cy + math.sin(ang) * 112
        draw.ellipse([px - 10, py - 10, px + 10, py + 10], fill=(255, 244, 218))
    for k in range(12):
        ang = k * (2 * math.pi / 12)
        px = cx + math.cos(ang) * 78
        py = cy + math.sin(ang) * 78
        draw.ellipse([px - 8, py - 8, px + 8, py + 8], fill=(235, 102, 86))
    # Corner rosettes
    for rx, ry in [(112, 112), (400, 112), (112, 400), (400, 400)]:
        draw.ellipse([rx - 22, ry - 22, rx + 22, ry + 22], fill=(255, 240, 210))
        draw.ellipse([rx - 12, ry - 12, rx + 12, ry + 12], fill=(235, 102, 86))
    img.save(os.path.join(TEX_DIR, "rug_mandala.png"))

def make_roof_terracotta():
    size = 512
    img = Image.new("RGB", (size, size), (196, 98, 66))
    draw = ImageDraw.Draw(img)
    rows, cols = 8, 8
    rh, cw = size // rows, size // cols
    for r in range(rows):
        offset = (cw // 2) if r % 2 else 0
        for c in range(-1, cols + 1):
            x = c * cw + offset
            y = r * rh
            tint = rng.randint(-12, 12)
            col = (max(0, min(255, 206 + tint)), max(0, min(255, 104 + tint // 2)), max(0, min(255, 68 + tint // 3)))
            draw.rounded_rectangle([x + 2, y + 2, x + cw - 2, y + rh + 6], radius=16, fill=col, outline=(146, 66, 42), width=3)
    img.save(os.path.join(TEX_DIR, "roof_terracotta.png"))

def make_grass():
    size = 512
    img = Image.new("RGB", (size, size), (118, 192, 98))
    draw = ImageDraw.Draw(img)
    for _ in range(1800):
        x = rng.randint(0, size)
        y = rng.randint(0, size)
        h = rng.randint(6, 16)
        dx = rng.randint(-4, 4)
        c = rng.choice([(102, 178, 82), (132, 206, 106), (144, 214, 114), (92, 164, 76)])
        draw.line([(x, y), (x + dx, y - h)], fill=c, width=2)
    # tiny cute daisies
    for _ in range(18):
        fx, fy = rng.randint(20, size - 20), rng.randint(20, size - 20)
        draw.ellipse([fx - 5, fy - 5, fx + 5, fy + 5], fill=(255, 252, 236))
        draw.ellipse([fx - 2, fy - 2, fx + 2, fy + 2], fill=(255, 200, 70))
    img.save(os.path.join(TEX_DIR, "grass_sunny.png"))

def make_pavers():
    size = 512
    img = Image.new("RGB", (size, size), (192, 176, 154))
    draw = ImageDraw.Draw(img)
    rows, cols = 4, 4
    step = size // rows
    for r in range(rows):
        off = (step // 2) if r % 2 else 0
        for c in range(-1, cols + 1):
            x0, y0 = c * step + off + 6, r * step + 6
            x1, y1 = (c + 1) * step + off - 6, (r + 1) * step - 6
            d = rng.randint(-12, 12)
            col = (224 + d, 206 + d, 182 + d)
            draw.rounded_rectangle([x0, y0, x1, y1], radius=12, fill=col, outline=(170, 154, 134), width=2)
    img.save(os.path.join(TEX_DIR, "pavers_yard.png"))

def make_report_card():
    w, h = 512, 384
    img = Image.new("RGB", (w, h), (255, 251, 238))
    draw = ImageDraw.Draw(img)
    draw.rectangle([10, 10, w - 10, h - 10], outline=(62, 142, 208), width=8)
    draw.rectangle([22, 22, w - 22, 84], fill=(62, 142, 208))
    draw.text((48, 36), "REPORT CARD  -  CLASS 6", fill=(255, 255, 255), font=load_font(30))
    draw.text((38, 106), "Name: Rohan Sharma", fill=(45, 52, 54), font=load_font(28))
    draw.line([(34, 148), (w - 34, 148)], fill=(210, 210, 210), width=3)
    draw.text((38, 168), "English:  74 / 100", fill=(45, 52, 54), font=load_font(26))
    draw.text((38, 210), "Science:  68 / 100", fill=(45, 52, 54), font=load_font(26))
    draw.text((38, 260), "MATHS:  28 / 100", fill=(224, 58, 58), font=load_font(34))
    draw.ellipse([178, 248, 350, 314], outline=(224, 58, 58), width=6)
    draw.text((38, 324), "MOM: NO PARTY TODAY!!", fill=(220, 72, 46), font=load_font(26))
    img.save(os.path.join(TEX_DIR, "report_card.png"))

def make_party_banner():
    w, h = 1024, 256
    img = Image.new("RGB", (w, h), (255, 244, 216))
    draw = ImageDraw.Draw(img)
    draw.rounded_rectangle([8, 8, w - 8, h - 8], radius=24, fill=(255, 118, 117), outline=(255, 255, 255), width=10)
    # Bunting triangles along top
    cols = [(255, 234, 112), (78, 205, 196), (116, 185, 255), (255, 179, 71), (162, 155, 254)]
    for i in range(16):
        x0 = 24 + i * 61
        draw.polygon([(x0, 14), (x0 + 52, 14), (x0 + 26, 62)], fill=cols[i % len(cols)])
    # Confetti dots
    for _ in range(50):
        cx, cy = rng.randint(24, w - 24), rng.randint(70, h - 24)
        draw.ellipse([cx - 6, cy - 6, cx + 6, cy + 6], fill=rng.choice(cols))
    draw.text((112, 94), "AARAV'S BIRTHDAY PARTY!", fill=(255, 255, 255), font=load_font(62))
    draw.text((295, 176), "CAKE • GAMES • MUSIC!", fill=(255, 246, 180), font=load_font(36))
    img.save(os.path.join(TEX_DIR, "party_banner.png"))

def make_tv_cartoon():
    w, h = 512, 320
    img = Image.new("RGB", (w, h), (96, 196, 255))
    draw = ImageDraw.Draw(img)
    # Clouds
    for cx, cy in [(100, 74), (380, 62)]:
        draw.ellipse([cx - 46, cy - 22, cx + 46, cy + 22], fill=(255, 255, 255))
        draw.ellipse([cx - 24, cy - 38, cx + 28, cy + 12], fill=(255, 255, 255))
    # Sun
    draw.ellipse([408, 124, 480, 196], fill=(255, 218, 74))
    # Green hills
    draw.ellipse([-40, 210, 320, 420], fill=(92, 214, 124))
    draw.ellipse([180, 220, 560, 420], fill=(70, 194, 108))
    # Cute bouncing cartoon hero
    draw.ellipse([186, 106, 286, 206], fill=(255, 118, 92), outline=(45, 52, 54), width=6)
    draw.ellipse([212, 134, 228, 152], fill=(45, 52, 54))
    draw.ellipse([246, 134, 262, 152], fill=(45, 52, 54))
    draw.arc([218, 156, 254, 182], 0, 180, fill=(255, 255, 255), width=5)
    draw.rectangle([28, 22, 196, 62], fill=(255, 214, 70))
    draw.text((40, 28), "CARTOON TV!", fill=(45, 52, 54), font=load_font(24))
    img.save(os.path.join(TEX_DIR, "tv_cartoon.png"))

def make_poster_cricket():
    w, h = 384, 512
    img = Image.new("RGB", (w, h), (44, 126, 206))
    draw = ImageDraw.Draw(img)
    draw.rectangle([12, 12, w - 12, h - 12], outline=(255, 222, 89), width=10)
    # Sunburst circle
    draw.ellipse([72, 110, 312, 350], fill=(78, 205, 196))
    # Cricket bat
    draw.rectangle([166, 124, 214, 294], fill=(238, 186, 116), outline=(45, 52, 54), width=5)
    draw.rectangle([180, 74, 200, 124], fill=(45, 52, 54))
    # Red cricket ball
    draw.ellipse([236, 248, 306, 318], fill=(235, 77, 75), outline=(255, 255, 255), width=4)
    draw.text((64, 372), "CRICKET", fill=(255, 232, 112), font=load_font(56))
    draw.text((88, 434), "CHAMP!", fill=(255, 255, 255), font=load_font(50))
    img.save(os.path.join(TEX_DIR, "poster_cricket.png"))

def make_painting_lotus():
    w, h = 512, 320
    img = Image.new("RGB", (w, h), (255, 240, 216))
    draw = ImageDraw.Draw(img)
    draw.rectangle([10, 10, w - 10, h - 10], outline=(194, 118, 66), width=14)
    draw.ellipse([126, 38, 386, 280], fill=(255, 206, 128))
    # stylized hills / water
    draw.rectangle([24, 228, w - 24, h - 24], fill=(78, 168, 160))
    # pink lotus petals
    cx, cy = 256, 204
    for dx, dy, rw, rh, col in [
        (-58, 12, 62, 30, (238, 112, 146)),
        (58, 12, 62, 30, (238, 112, 146)),
        (-34, -18, 52, 36, (255, 146, 174)),
        (34, -18, 52, 36, (255, 146, 174)),
        (0, -34, 34, 56, (255, 180, 198)),
    ]:
        draw.ellipse([cx + dx - rw, cy + dy - rh, cx + dx + rw, cy + dy + rh], fill=col)
    img.save(os.path.join(TEX_DIR, "painting_lotus.png"))

# Generate textures
make_plaster("wall_cream.png", (252, 240, 216), speck_delta=8)
make_plaster("wall_mint.png", (206, 238, 230), speck_delta=8)
make_plaster("wall_peach.png", (248, 218, 196), speck_delta=8)
make_plaster("compound_wall.png", (246, 228, 200), speck_delta=10)
make_checker_tile("tile_kitchen.png", (220, 238, 212), (248, 246, 234), (176, 194, 170), tiles=4)
make_checker_tile("tile_bath.png", (196, 230, 246), (232, 246, 252), (146, 192, 216), tiles=6)
make_terrazzo()
make_wood_teak()
make_rug_mandala()
make_roof_terracotta()
make_grass()
make_pavers()
make_report_card()
make_party_banner()
make_tv_cartoon()
make_poster_cricket()
make_painting_lotus()

# Crisp cute SVG icons (64x64)
ICONS = {
    "key_main": '<circle cx="22" cy="32" r="13" fill="#FFD166" stroke="#2D3436" stroke-width="4"/><circle cx="22" cy="32" r="5" fill="#FFF8EC" stroke="#2D3436" stroke-width="3"/><rect x="34" y="28" width="22" height="8" rx="3" fill="#FFD166" stroke="#2D3436" stroke-width="3.5"/><rect x="44" y="36" width="5" height="9" rx="1.5" fill="#FFD166" stroke="#2D3436" stroke-width="2.5"/><rect x="51" y="36" width="5" height="6" rx="1.5" fill="#FFD166" stroke="#2D3436" stroke-width="2.5"/>',
    "key_back": '<circle cx="22" cy="32" r="13" fill="#4ECDC4" stroke="#2D3436" stroke-width="4"/><circle cx="22" cy="32" r="5" fill="#FFF8EC" stroke="#2D3436" stroke-width="3"/><rect x="34" y="28" width="22" height="8" rx="3" fill="#4ECDC4" stroke="#2D3436" stroke-width="3.5"/><rect x="45" y="36" width="6" height="9" rx="1.5" fill="#4ECDC4" stroke="#2D3436" stroke-width="2.5"/>',
    "key_gate": '<circle cx="22" cy="32" r="13" fill="#FF6B6B" stroke="#2D3436" stroke-width="4"/><circle cx="22" cy="32" r="5" fill="#FFF8EC" stroke="#2D3436" stroke-width="3"/><rect x="34" y="28" width="22" height="8" rx="3" fill="#FF6B6B" stroke="#2D3436" stroke-width="3.5"/><rect x="42" y="36" width="5" height="9" rx="1.5" fill="#FF6B6B" stroke="#2D3436" stroke-width="2.5"/><rect x="50" y="36" width="5" height="10" rx="1.5" fill="#FF6B6B" stroke="#2D3436" stroke-width="2.5"/>',
    "biscuits": '<circle cx="32" cy="32" r="22" fill="#E9A85B" stroke="#2D3436" stroke-width="4"/><circle cx="24" cy="24" r="3.5" fill="#6D4C41"/><circle cx="40" cy="27" r="3" fill="#6D4C41"/><circle cx="30" cy="40" r="3.5" fill="#6D4C41"/><circle cx="42" cy="41" r="2.8" fill="#6D4C41"/><circle cx="22" cy="37" r="2.5" fill="#6D4C41"/>',
    "milk": '<rect x="18" y="18" width="28" height="36" rx="5" fill="#FFFFFF" stroke="#2D3436" stroke-width="4"/><path d="M18 18 L24 9 H40 L46 18 Z" fill="#74B9FF" stroke="#2D3436" stroke-width="4"/><rect x="19" y="30" width="26" height="13" fill="#74B9FF"/><circle cx="32" cy="36.5" r="3" fill="#FFFFFF"/>',
    "ball": '<circle cx="32" cy="32" r="21" fill="#FF5E57" stroke="#2D3436" stroke-width="4"/><path d="M16 20 Q32 32 48 20" fill="none" stroke="#FFF8EC" stroke-width="4" stroke-linecap="round"/><path d="M16 44 Q32 32 48 44" fill="none" stroke="#FFF8EC" stroke-width="4" stroke-linecap="round"/>',
    "alarm": '<circle cx="32" cy="35" r="18" fill="#FF9F43" stroke="#2D3436" stroke-width="4"/><circle cx="32" cy="35" r="12" fill="#FFF8EC" stroke="#2D3436" stroke-width="2.5"/><path d="M32 27 V35 L38 38" fill="none" stroke="#2D3436" stroke-width="3.5" stroke-linecap="round"/><circle cx="15" cy="18" r="6" fill="#FFD166" stroke="#2D3436" stroke-width="3.5"/><circle cx="49" cy="18" r="6" fill="#FFD166" stroke="#2D3436" stroke-width="3.5"/>',
    "notes": '<rect x="14" y="10" width="36" height="44" rx="5" fill="#FFF3B0" stroke="#2D3436" stroke-width="4"/><path d="M22 22 H42 M22 31 H42 M22 40 H34" stroke="#2D3436" stroke-width="3.5" stroke-linecap="round"/><circle cx="43" cy="43" r="8" fill="#4ECDC4" stroke="#2D3436" stroke-width="3"/><path d="M39.5 43 L42 46 L47 40" fill="none" stroke="#FFF" stroke-width="2.8" stroke-linecap="round"/>',
    "bedsheet": '<path d="M18 12 H46 C50 22 46 34 42 52 H22 C26 34 14 22 18 12 Z" fill="#A29BFE" stroke="#2D3436" stroke-width="4"/><path d="M20 26 Q32 22 44 26" fill="none" stroke="#FFF" stroke-width="3.5" stroke-linecap="round"/><path d="M22 38 Q32 34 42 38" fill="none" stroke="#FFF" stroke-width="3.5" stroke-linecap="round"/>',
    "ladder": '<line x1="20" y1="8" x2="20" y2="56" stroke="#D38B45" stroke-width="6" stroke-linecap="round"/><line x1="44" y1="8" x2="44" y2="56" stroke="#D38B45" stroke-width="6" stroke-linecap="round"/><line x1="20" y1="18" x2="44" y2="18" stroke="#2D3436" stroke-width="4.5"/><line x1="20" y1="32" x2="44" y2="32" stroke="#2D3436" stroke-width="4.5"/><line x1="20" y1="46" x2="44" y2="46" stroke="#2D3436" stroke-width="4.5"/>',
    "squeaky": '<circle cx="32" cy="34" r="16" fill="#FF78C4" stroke="#2D3436" stroke-width="4"/><circle cx="25" cy="18" r="7" fill="#FF78C4" stroke="#2D3436" stroke-width="3.5"/><circle cx="39" cy="18" r="7" fill="#FF78C4" stroke="#2D3436" stroke-width="3.5"/><circle cx="26" cy="32" r="3" fill="#2D3436"/><circle cx="38" cy="32" r="3" fill="#2D3436"/><path d="M27 40 Q32 45 37 40" fill="none" stroke="#2D3436" stroke-width="3" stroke-linecap="round"/>',
    "chappal": '<path d="M22 14 C32 8 44 12 45 26 C46 40 42 54 32 55 C21 56 17 44 18 30 C18 22 19 16 22 14 Z" fill="#FF6B9D" stroke="#2D3436" stroke-width="4" transform="rotate(-18 32 32)"/><path d="M20 30 Q32 16 44 30" fill="none" stroke="#74B9FF" stroke-width="5" stroke-linecap="round" transform="rotate(-18 32 32)"/>',
    "heart": '<path d="M32 54 C14 40 8 30 8 20 C8 12 14 8 21 8 C26 8 30 11 32 16 C34 11 38 8 43 8 C50 8 56 12 56 20 C56 30 50 40 32 54 Z" fill="#FF6B6B" stroke="#2D3436" stroke-width="4" stroke-linejoin="round"/>',
    "heart_empty": '<path d="M32 54 C14 40 8 30 8 20 C8 12 14 8 21 8 C26 8 30 11 32 16 C34 11 38 8 43 8 C50 8 56 12 56 20 C56 30 50 40 32 54 Z" fill="#E8DFD5" stroke="#9B8E82" stroke-width="4" stroke-linejoin="round"/>',
    "dog": '<ellipse cx="14" cy="30" rx="8" ry="14" fill="#B67B43" stroke="#2D3436" stroke-width="3.5" transform="rotate(14 14 30)"/><ellipse cx="50" cy="30" rx="8" ry="14" fill="#B67B43" stroke="#2D3436" stroke-width="3.5" transform="rotate(-14 50 30)"/><circle cx="32" cy="33" r="19" fill="#F0B86E" stroke="#2D3436" stroke-width="4"/><circle cx="25" cy="29" r="3.2" fill="#2D3436"/><circle cx="39" cy="29" r="3.2" fill="#2D3436"/><ellipse cx="32" cy="38" rx="6" ry="4.5" fill="#2D3436"/><path d="M28 45 Q32 50 36 45" fill="none" stroke="#FF6B6B" stroke-width="3.5" stroke-linecap="round"/>',
    "mom": '<circle cx="32" cy="14" r="7" fill="#2D3436"/><circle cx="32" cy="32" r="17" fill="#F5C4A0" stroke="#2D3436" stroke-width="4"/><path d="M15 29 Q32 12 49 29" fill="#2D3436"/><circle cx="25" cy="33" r="5" fill="none" stroke="#2D3436" stroke-width="2.5"/><circle cx="39" cy="33" r="5" fill="none" stroke="#2D3436" stroke-width="2.5"/><line x1="30" y1="33" x2="34" y2="33" stroke="#2D3436" stroke-width="2.5"/><circle cx="32" cy="25" r="2.2" fill="#E17055"/><path d="M18 54 C18 46 46 46 46 54" fill="#00B894" stroke="#2D3436" stroke-width="3.5"/>',
    "sound": '<polygon points="10,24 22,24 34,14 34,50 22,40 10,40" fill="#5FA8D3" stroke="#2D3436" stroke-width="4" stroke-linejoin="round"/><path d="M41 24 Q48 32 41 40" fill="none" stroke="#2D3436" stroke-width="4" stroke-linecap="round"/><path d="M47 17 Q58 32 47 47" fill="none" stroke="#2D3436" stroke-width="4" stroke-linecap="round"/>',
    "stealth": '<path d="M10 32 Q32 12 54 32 Q32 52 10 32 Z" fill="#6C5CE7" stroke="#2D3436" stroke-width="4"/><circle cx="32" cy="32" r="8" fill="#FFF8EC" stroke="#2D3436" stroke-width="3"/><circle cx="32" cy="32" r="3.5" fill="#2D3436"/>',
    "trophy": '<path d="M18 14 H46 V28 C46 38 40 43 32 43 C24 43 18 38 18 28 Z" fill="#FFD166" stroke="#2D3436" stroke-width="4"/><rect x="28" y="43" width="8" height="8" fill="#FFD166" stroke="#2D3436" stroke-width="3.5"/><rect x="20" y="51" width="24" height="6" rx="2" fill="#E17055" stroke="#2D3436" stroke-width="3"/><path d="M18 18 H10 C10 28 14 32 18 32 M46 18 H54 C54 28 50 32 46 32" fill="none" stroke="#2D3436" stroke-width="3.5"/>',
    "lock": '<path d="M21 28 V20 C21 12 43 12 43 20 V28" fill="none" stroke="#2D3436" stroke-width="5" stroke-linecap="round"/><rect x="14" y="27" width="36" height="27" rx="6" fill="#FFB347" stroke="#2D3436" stroke-width="4"/><circle cx="32" cy="40" r="4" fill="#2D3436"/>',
    "tv": '<rect x="10" y="16" width="44" height="32" rx="6" fill="#74B9FF" stroke="#2D3436" stroke-width="4"/><path d="M24 8 L32 16 L40 8" fill="none" stroke="#2D3436" stroke-width="4" stroke-linecap="round"/><rect x="22" y="48" width="20" height="6" rx="2" fill="#2D3436"/>',
    "cooker": '<rect x="14" y="24" width="36" height="28" rx="8" fill="#DFE6E9" stroke="#2D3436" stroke-width="4"/><line x1="14" y1="24" x2="50" y2="24" stroke="#2D3436" stroke-width="5"/><rect x="28" y="14" width="8" height="10" rx="2" fill="#FF6B6B" stroke="#2D3436" stroke-width="3"/><path d="M40 12 Q46 6 52 12" fill="none" stroke="#74B9FF" stroke-width="3.5" stroke-linecap="round"/>',
    "shower": '<path d="M16 28 C16 14 48 14 48 28 Z" fill="#DFE6E9" stroke="#2D3436" stroke-width="4"/><line x1="22" y1="36" x2="20" y2="48" stroke="#4ECDC4" stroke-width="4" stroke-linecap="round"/><line x1="32" y1="36" x2="32" y2="52" stroke="#4ECDC4" stroke-width="4" stroke-linecap="round"/><line x1="42" y1="36" x2="44" y2="48" stroke="#4ECDC4" stroke-width="4" stroke-linecap="round"/>',
    "bicycle": '<circle cx="16" cy="42" r="10" fill="none" stroke="#2D3436" stroke-width="4.5"/><circle cx="48" cy="42" r="10" fill="none" stroke="#2D3436" stroke-width="4.5"/><path d="M16 42 L28 24 H40 L48 42 M28 24 L32 42 H16 M38 24 L42 16 H48" fill="none" stroke="#FF6B6B" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>',
    "window": '<rect x="12" y="12" width="40" height="40" rx="4" fill="#A8E6CF" stroke="#2D3436" stroke-width="4"/><line x1="32" y1="12" x2="32" y2="52" stroke="#2D3436" stroke-width="4"/><line x1="12" y1="32" x2="52" y2="32" stroke="#2D3436" stroke-width="4"/>',
    "party": '<polygon points="14,50 28,14 48,34" fill="#FFD166" stroke="#2D3436" stroke-width="4" stroke-linejoin="round"/><circle cx="44" cy="14" r="4" fill="#FF6B6B"/><circle cx="52" cy="24" r="4" fill="#4ECDC4"/><circle cx="38" cy="20" r="3" fill="#A29BFE"/>',
    "pause": '<rect x="16" y="12" width="11" height="40" rx="4" fill="#2D3436"/><rect x="37" y="12" width="11" height="40" rx="4" fill="#2D3436"/>',
    "play": '<polygon points="18,12 52,32 18,52" fill="#FFFFFF" stroke="#2D3436" stroke-width="4" stroke-linejoin="round"/>',
    "bolt": '<path d="M36 8 L14 36 H30 L26 56 L50 28 H34 Z" fill="#FFB347" stroke="#2D3436" stroke-width="4" stroke-linejoin="round"/>',
    "book": '<rect x="12" y="12" width="40" height="40" rx="5" fill="#4ECDC4" stroke="#2D3436" stroke-width="4"/><line x1="22" y1="12" x2="22" y2="52" stroke="#2D3436" stroke-width="4"/><line x1="29" y1="24" x2="45" y2="24" stroke="#FFF" stroke-width="3.5" stroke-linecap="round"/><line x1="29" y1="33" x2="45" y2="33" stroke="#FFF" stroke-width="3.5" stroke-linecap="round"/>',
}

for name, body in ICONS.items():
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="64" height="64">{body}</svg>\n'
    with open(os.path.join(ICON_DIR, f"{name}.svg"), "w") as f:
        f.write(svg)

print(f"Generated {len(os.listdir(TEX_DIR))} textures and {len(os.listdir(ICON_DIR))} SVG icons.")
