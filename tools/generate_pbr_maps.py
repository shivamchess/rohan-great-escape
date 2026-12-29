#!/usr/bin/env python3
"""Generate paired PBR normal maps, roughness maps, procedural noise, plush fur, woven fabric, contact AO, and golden-hour HDRI sky panorama."""
import math
import os
import random
from PIL import Image, ImageDraw, ImageFilter

TEX_DIR = "/home/antigravity/rohan-party-escape/assets/textures"
os.makedirs(TEX_DIR, exist_ok=True)
rng = random.Random(2026)

def height_to_normal(height_img, strength=3.0):
    """Convert a grayscale L image into a tangent-space RGB normal map (OpenGL +Y up)."""
    w, h = height_img.size
    src = height_img.load()
    out = Image.new("RGB", (w, h), (128, 128, 255))
    dst = out.load()
    for y in range(h):
        ym = (y - 1) % h
        yp = (y + 1) % h
        for x in range(w):
            xm = (x - 1) % w
            xp = (x + 1) % w
            dx = (src[xp, y] - src[xm, y]) * (strength / 255.0)
            dy = (src[x, yp] - src[x, ym]) * (strength / 255.0)
            nx = -dx
            ny = dy # OpenGL normal green channel
            nz = 1.0
            inv = 1.0 / math.sqrt(nx * nx + ny * ny + nz * nz)
            dst[x, y] = (
                max(0, min(255, int((nx * inv * 0.5 + 0.5) * 255))),
                max(0, min(255, int((ny * inv * 0.5 + 0.5) * 255))),
                max(0, min(255, int((nz * inv * 0.5 + 0.5) * 255))),
            )
    return out

def make_from_albedo_luminance(src_name, nrm_name, rgh_name, strength=2.6, r_min=160, r_max=240, invert_rough=False, size=256):
    im = Image.open(os.path.join(TEX_DIR, src_name)).convert("L").resize((size, size), Image.Resampling.BILINEAR)
    blur = im.filter(ImageFilter.GaussianBlur(radius=0.6))
    nrm = height_to_normal(blur, strength=strength)
    nrm.save(os.path.join(TEX_DIR, nrm_name))

    px_in = im.load()
    rgh = Image.new("L", (size, size))
    px_out = rgh.load()
    for y in range(size):
        for x in range(size):
            v = px_in[x, y] / 255.0
            if invert_rough:
                v = 1.0 - v
            px_out[x, y] = int(r_min + v * (r_max - r_min))
    rgh.save(os.path.join(TEX_DIR, rgh_name))

def make_plaster_pbr():
    size = 256
    h_img = Image.new("L", (size, size), 128)
    px = h_img.load()
    for y in range(size):
        for x in range(size):
            swirl = 22.0 * math.sin(x * 0.049 + math.cos(y * 0.049) * 1.8) + 14.0 * math.cos(y * 0.098 - x * 0.049)
            grain = rng.randint(-18, 18)
            px[x, y] = max(0, min(255, int(128 + swirl + grain)))
    h_img = h_img.filter(ImageFilter.GaussianBlur(radius=1.1))
    height_to_normal(h_img, strength=2.4).save(os.path.join(TEX_DIR, "plaster_normal.png"))
    # Matte stucco roughness (0.82 - 0.96)
    r_img = h_img.point(lambda v: int(208 + (v / 255.0) * 38))
    r_img.save(os.path.join(TEX_DIR, "plaster_rough.png"))

def make_fabric_woven():
    size = 256
    h_img = Image.new("L", (size, size), 128)
    px = h_img.load()
    for y in range(size):
        for x in range(size):
            weave = 38.0 * math.sin(x * 0.785) * math.cos(y * 0.785)
            thread = 14.0 if ((x // 4 + y // 4) % 2 == 0) else -14.0
            noise = rng.randint(-8, 8)
            px[x, y] = max(0, min(255, int(128 + weave + thread + noise)))
    h_img = h_img.filter(ImageFilter.GaussianBlur(radius=0.5))
    height_to_normal(h_img, strength=2.8).save(os.path.join(TEX_DIR, "fabric_normal.png"))
    r_img = h_img.point(lambda v: int(218 + (v / 255.0) * 34)) # cozy ultra-matte cloth!
    r_img.save(os.path.join(TEX_DIR, "fabric_rough.png"))

def make_fur_golden():
    size = 256
    alb = Image.new("RGB", (size, size), (235, 174, 96))
    h_img = Image.new("L", (size, size), 128)
    draw_a = ImageDraw.Draw(alb)
    draw_h = ImageDraw.Draw(h_img)
    for _ in range(1800):
        x = rng.randint(0, size - 1)
        y = rng.randint(0, size - 1)
        length = rng.randint(8, 18)
        dx = rng.randint(-4, 4)
        tint = rng.randint(-28, 24)
        col = (max(0, min(255, 232 + tint)), max(0, min(255, 168 + int(tint * 0.8))), max(0, min(255, 88 + int(tint * 0.6))))
        draw_a.line([(x, y), (x + dx, y + length)], fill=col, width=rng.randint(1, 3))
        hv = max(20, min(240, 128 + tint * 2))
        draw_h.line([(x, y), (x + dx, y + length)], fill=hv, width=2)
    alb = alb.filter(ImageFilter.GaussianBlur(radius=0.4))
    h_img = h_img.filter(ImageFilter.GaussianBlur(radius=0.7))
    alb.save(os.path.join(TEX_DIR, "fur_golden.png"))
    height_to_normal(h_img, strength=3.4).save(os.path.join(TEX_DIR, "fur_golden_normal.png"))
    h_img.point(lambda v: int(205 + (v / 255.0) * 42)).save(os.path.join(TEX_DIR, "fur_golden_rough.png"))

def make_leaf_noise():
    size = 256
    alb = Image.new("RGB", (size, size), (78, 158, 66))
    h_img = Image.new("L", (size, size), 120)
    da = ImageDraw.Draw(alb)
    dh = ImageDraw.Draw(h_img)
    for _ in range(600):
        cx, cy = rng.randint(0, size), rng.randint(0, size)
        rx, ry = rng.randint(8, 18), rng.randint(5, 12)
        d = rng.randint(-26, 28)
        c = (max(0, min(255, 82 + d)), max(0, min(255, 166 + d)), max(0, min(255, 70 + d // 2)))
        da.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=c)
        dh.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=max(20, min(245, 128 + d * 3)))
    alb.save(os.path.join(TEX_DIR, "foliage_albedo.png"))
    height_to_normal(h_img.filter(ImageFilter.GaussianBlur(radius=0.8)), strength=3.2).save(os.path.join(TEX_DIR, "foliage_normal.png"))

def make_puddle_noise():
    size = 256
    img = Image.new("L", (size, size), 128)
    px = img.load()
    for y in range(size):
        for x in range(size):
            u = x / size * math.tau
            v = y / size * math.tau
            val = (
                math.sin(u * 2 + v) * 0.35
                + math.cos(u * 3 - v * 2) * 0.28
                + math.sin(u * 5 + v * 4) * 0.18
                + math.cos(v * 6 - u) * 0.19
            )
            px[x, y] = max(0, min(255, int(128 + val * 100)))
    img.filter(ImageFilter.GaussianBlur(radius=1.0)).save(os.path.join(TEX_DIR, "water_noise.png"))

def make_ao_blob():
    size = 128
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = img.load()
    c = (size - 1) * 0.5
    for y in range(size):
        for x in range(size):
            d = math.hypot(x - c, y - c) / c
            if d < 1.0:
                a = int((1.0 - d * d) ** 1.8 * 155)
                px[x, y] = (32, 22, 18, a) # warm brownish AO shadow (NOT cold dead black!)
    img.save(os.path.join(TEX_DIR, "ao_blob.png"))

def make_golden_hdri_sky():
    """Equirectangular 1024x512 painted warm afternoon HDRI-style sky panorama with fluffy clouds, sun glow, and pastel hills."""
    w, h = 1024, 512
    img = Image.new("RGB", (w, h), (100, 175, 235))
    px = img.load()
    sun_x, sun_y = int(w * 0.22), int(h * 0.30)

    for y in range(h):
        v = y / float(h - 1) # 0=zenith, 0.5=horizon, 1=ground
        if v <= 0.5:
            t = v / 0.5
            # Deep azure zenith -> warm golden peach horizon
            base_r = int(58 + (255 - 58) * (t ** 1.9))
            base_g = int(146 + (226 - 146) * (t ** 1.35))
            base_b = int(224 + (190 - 224) * (t ** 2.2))
        else:
            t = (v - 0.5) / 0.5
            base_r = int(198 - t * 90)
            base_g = int(214 - t * 62)
            base_b = int(162 - t * 76)
        for x in range(w):
            # Subtle warm radial sun scatter
            dx = min(abs(x - sun_x), w - abs(x - sun_x)) / float(w)
            dy = (y - sun_y) / float(h)
            sd = math.sqrt(dx * dx * 2.8 + dy * dy)
            glow = math.exp(-sd * 9.0) * 0.72 + math.exp(-sd * 42.0) * 0.9
            r = max(0, min(255, int(base_r + glow * 115)))
            g = max(0, min(255, int(base_g + glow * 92)))
            b = max(0, min(255, int(base_b + glow * 40)))
            px[x, y] = (r, g, b)

    # Fluffy painted golden-rimmed cumulus clouds!
    draw = ImageDraw.Draw(img, "RGBA")
    cloud_specs = [
        (140, 155, 88), (340, 118, 72), (560, 146, 98),
        (760, 122, 80), (920, 160, 74), (245, 196, 56), (680, 192, 62),
    ]
    for cx, cy, sz in cloud_specs:
        # soft warm shadow underside
        for ox, oy, rx, ry in [(-sz*0.5, 8, sz*0.55, sz*0.24), (0, 10, sz*0.7, sz*0.26), (sz*0.5, 8, sz*0.5, sz*0.22)]:
            draw.ellipse([cx+ox-rx, cy+oy-ry, cx+ox+rx, cy+oy+ry], fill=(238, 224, 214, 180))
        # bright sunlit puffs
        for ox, oy, rx, ry in [(-sz*0.52, -4, sz*0.48, sz*0.30), (-sz*0.14, -sz*0.22, sz*0.44, sz*0.36), (sz*0.26, -sz*0.14, sz*0.42, sz*0.30), (sz*0.52, 0, sz*0.36, sz*0.24)]:
            draw.ellipse([cx+ox-rx, cy+oy-ry, cx+ox+rx, cy+oy+ry], fill=(255, 250, 242, 232))

    # Distant soft pastel neighborhood tree-hills along horizon
    hill_cols = [(146, 188, 138, 220), (118, 168, 114, 240)]
    for layer, hc in enumerate(hill_cols):
        pts = [(0, h // 2 + 24)]
        for x in range(0, w + 16, 16):
            hy = h // 2 + 2 - int(18 * math.sin(x * 0.012 + layer * 2.1) + 10 * math.cos(x * 0.029 - layer))
            pts.append((x, hy))
        pts.append((w, h // 2 + 24))
        draw.polygon(pts, fill=hc)

    img = img.filter(ImageFilter.GaussianBlur(radius=0.6))
    img.save(os.path.join(TEX_DIR, "sky_golden_hdri.png"))

def enrich_existing_albedo(filename, mult_r, mult_g, mult_b):
    """Slightly warm/deepen flat pastel albedos so surfaces feel lush and non-plastic."""
    p = os.path.join(TEX_DIR, filename)
    im = Image.open(p).convert("RGB")
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b = px[x, y]
            px[x, y] = (
                max(0, min(255, int(r * mult_r))),
                max(0, min(255, int(g * mult_g))),
                max(0, min(255, int(b * mult_b))),
            )
    im.save(p)

# Generate all new PBR maps & sky
make_plaster_pbr()
make_fabric_woven()
make_fur_golden()
make_leaf_noise()
make_puddle_noise()
make_ao_blob()
make_golden_hdri_sky()

# Enrich albedo depth on existing textures (warm cozy Indian sunlit palette!)
enrich_existing_albedo("wall_cream.png", 0.94, 0.89, 0.81)
enrich_existing_albedo("wall_mint.png", 0.82, 0.90, 0.87)
enrich_existing_albedo("wall_peach.png", 0.92, 0.82, 0.76)
enrich_existing_albedo("compound_wall.png", 0.92, 0.84, 0.73)
enrich_existing_albedo("grass_sunny.png", 0.86, 0.88, 0.76)
enrich_existing_albedo("pavers_yard.png", 0.86, 0.80, 0.74)
enrich_existing_albedo("wood_teak.png", 0.84, 0.78, 0.72)

# Paired normal + roughness maps derived from enriched albedos
make_from_albedo_luminance("wood_teak.png", "wood_normal.png", "wood_rough.png", strength=3.4, r_min=110, r_max=205, invert_rough=True)
make_from_albedo_luminance("floor_living.png", "terrazzo_normal.png", "terrazzo_rough.png", strength=2.6, r_min=55, r_max=150, invert_rough=True)
make_from_albedo_luminance("tile_kitchen.png", "tile_kitchen_normal.png", "tile_kitchen_rough.png", strength=3.6, r_min=45, r_max=220, invert_rough=True)
make_from_albedo_luminance("tile_bath.png", "tile_bath_normal.png", "tile_bath_rough.png", strength=4.2, r_min=32, r_max=215, invert_rough=True)
make_from_albedo_luminance("roof_terracotta.png", "roof_normal.png", "roof_rough.png", strength=4.6, r_min=185, r_max=242, invert_rough=True)
make_from_albedo_luminance("rug_mandala.png", "rug_normal.png", "rug_rough.png", strength=3.0, r_min=220, r_max=250, invert_rough=False)
make_from_albedo_luminance("grass_sunny.png", "grass_normal.png", "grass_rough.png", strength=3.8, r_min=195, r_max=245, invert_rough=False)
make_from_albedo_luminance("pavers_yard.png", "pavers_normal.png", "pavers_rough.png", strength=4.0, r_min=160, r_max=235, invert_rough=True)

print("Generated PBR normal maps, roughness maps, fur, fabric, foliage, AO blob, water noise, and golden HDRI sky!")
