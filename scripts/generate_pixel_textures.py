#!/usr/bin/env python3
"""
Procedural Pixel-Art Texture Generator for Pixel Slab Shop (v1.1.0).
Generates crisp, nearest-neighbor, zero-AA pixel textures for:
- Hard-quantized holographic palette LUTs (10-step rainbow, 8-step 24K gold, 12-step prismatic)
- 6 holographic diffraction pattern maps
- Packed physical wear texture (R=grime, G=diagonal crease, B=border whitening)
- 4 base faction hero cards + ALL 30 UNIQUE per-card pixel illustrations (by_id/<card_id>.png)
  reflecting Era borders (1996 parchment / 1999 cosmos / 2003 silver / 2008 full-art / 2016 gold / 2024 neon),
  Rarity emblems, 130pt Relic metallic cutouts, and Grail specials (Blue-Flame Misprint, Champion Shield, 1995 Test Print, 1/1 Ring)!
- Vintage sealed booster pack wrappers
"""
import hashlib
import json
import math
import os
import random
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "godot_client", "assets", "textures")
CARDS_JSON = os.path.join(ROOT, "data", "cards_mvp30.json")


def ensure_dirs() -> None:
    for sub in ("palettes", "patterns", "cards", os.path.join("cards", "by_id"), "packs", "npcs"):
        os.makedirs(os.path.join(OUT_DIR, sub), exist_ok=True)


def save_lut(name: str, colors: list[tuple[int, int, int]]) -> None:
    img = Image.new("RGB", (len(colors), 1))
    for i, c in enumerate(colors):
        img.putpixel((i, 0), c)
    img.save(os.path.join(OUT_DIR, "palettes", name))


def generate_palettes() -> None:
    save_lut("holo_rainbow_10step.png", [
        (255, 72, 108),
        (255, 146, 56),
        (255, 224, 72),
        (140, 240, 96),
        (64, 232, 196),
        (68, 178, 255),
        (124, 114, 255),
        (206, 98, 255),
        (255, 110, 212),
        (255, 248, 235),
    ])
    save_lut("holo_gold_8step.png", [
        (92, 58, 18),
        (148, 96, 26),
        (196, 138, 38),
        (235, 182, 58),
        (255, 218, 94),
        (255, 240, 152),
        (255, 250, 210),
        (255, 255, 245),
    ])
    save_lut("holo_prismatic_12step.png", [
        (46, 24, 98),
        (96, 48, 196),
        (178, 66, 248),
        (255, 86, 188),
        (255, 132, 92),
        (255, 218, 88),
        (124, 246, 142),
        (66, 236, 238),
        (78, 158, 255),
        (194, 154, 255),
        (255, 232, 246),
        (255, 255, 255),
    ])


def generate_patterns() -> None:
    size = 128

    img = Image.new("L", (size, size))
    for y in range(size):
        for x in range(size):
            v = ((x * 0.65 + y * 0.35) / 22.0) % 1.0
            stripe = 0.08 * math.sin(x * 0.9)
            img.putpixel((x, y), int(max(0.0, min(1.0, (v + stripe) % 1.0)) * 255))
    img.save(os.path.join(OUT_DIR, "patterns", "holo_linear_96.png"))

    rng = random.Random(1999)
    orbs = [(rng.uniform(0, size), rng.uniform(0, size), rng.uniform(8, 20), rng.uniform(0, 6.28)) for _ in range(18)]
    img = Image.new("L", (size, size))
    for y in range(size):
        for x in range(size):
            val = ((x + y) / 96.0) % 1.0
            for ox, oy, r, ph in orbs:
                dx = ((x - ox + size / 2) % size) - size / 2
                dy = ((y - oy + size / 2) % size) - size / 2
                d = math.hypot(dx, dy)
                if d < r:
                    ang = math.atan2(dy, dx)
                    swirl = (ang / (2 * math.pi) + (r - d) / r * 0.8 + ph) % 1.0
                    val = (val * 0.3 + swirl * 0.7) % 1.0
            img.putpixel((x, y), int(val * 255))
    img.save(os.path.join(OUT_DIR, "patterns", "holo_cosmos_99.png"))

    img = Image.new("L", (size, size))
    for y in range(size):
        for x in range(size):
            d1 = math.hypot(x - 40, y - 48)
            d2 = math.hypot(x - 92, y - 88)
            v = 0.5 + 0.3 * math.sin(d1 * 0.32) + 0.2 * math.cos(d2 * 0.28 + x * 0.05)
            img.putpixel((x, y), int(max(0.0, min(1.0, v)) * 255))
    img.save(os.path.join(OUT_DIR, "patterns", "holo_ripple_03.png"))

    img = Image.new("L", (size, size))
    for y in range(size):
        for x in range(size):
            dx, dy = x - size * 0.5, y - size * 0.42
            dist = math.hypot(dx, dy) + 3.5 * math.sin(math.atan2(dy, dx) * 5.0)
            ridge = 0.5 + 0.5 * math.sin(dist * 0.72)
            img.putpixel((x, y), int(ridge * 255))
    img.save(os.path.join(OUT_DIR, "patterns", "holo_emboss_08.png"))

    rng = random.Random(2008)
    pts = [(rng.uniform(0, size), rng.uniform(0, size), rng.random()) for _ in range(32)]
    img = Image.new("L", (size, size))
    for y in range(size):
        for x in range(size):
            best_d = 1e9
            best_v = 0.0
            for px, py, pv in pts:
                dx = ((x - px + size / 2) % size) - size / 2
                dy = ((y - py + size / 2) % size) - size / 2
                d = dx * dx + dy * dy
                if d < best_d:
                    best_d = d
                    best_v = pv
            img.putpixel((x, y), int(best_v * 255))
    img.save(os.path.join(OUT_DIR, "patterns", "holo_cracked_ice.png"))

    img = Image.new("L", (size, size))
    for y in range(size):
        for x in range(size):
            gx = abs(((x + y) % 16) - 8) / 8.0
            gy = abs(((x - y) % 16) - 8) / 8.0
            v = ((gx * 0.55 + gy * 0.45) + (x + y * 0.5) / 128.0) % 1.0
            img.putpixel((x, y), int(v * 255))
    img.save(os.path.join(OUT_DIR, "patterns", "holo_prismatic.png"))

    rng = random.Random(96)
    blobs = [(rng.uniform(16, 112), rng.uniform(16, 112), rng.uniform(12, 28)) for _ in range(14)]
    wear = Image.new("RGB", (size, size))
    for y in range(size):
        for x in range(size):
            g_acc = 0.0
            for bx, by, br in blobs:
                d = math.hypot(x - bx, y - by)
                if d < br:
                    g_acc = max(g_acc, (1.0 - d / br))
            r_byte = int(max(0.0, min(1.0, g_acc * 0.9 + ((x ^ y) & 7) / 40.0)) * 255)
            dist_line = abs((x * 0.72 + y * 0.69) - 108.0)
            crease = max(0.0, 1.0 - dist_line / 4.2) if (x > 42 and y < 96) else 0.0
            g_byte = int(max(0.0, min(1.0, crease)) * 255)
            edge_d = min(x, y, size - 1 - x, size - 1 - y)
            notch = ((x * 13 + y * 29) % 17) / 17.0
            whiten = 1.0 if (edge_d < 4 or (edge_d < 8 and notch > 0.55)) else 0.0
            wear.putpixel((x, y), (r_byte, g_byte, int(whiten * 255)))
    wear.save(os.path.join(OUT_DIR, "patterns", "noise_grime_crease.png"))


def _tint(col: tuple[int, int, int], dr: int, dg: int, db: int) -> tuple[int, int, int]:
    return (max(0, min(255, col[0] + dr)), max(0, min(255, col[1] + dg)), max(0, min(255, col[2] + db)))


def draw_era_frame(era: int, faction: str, rarity: str, edition: str, card_id: str) -> tuple[Image.Image, ImageDraw.ImageDraw]:
    w, h = 96, 128
    fac_body = {
        "ember": ((194, 58, 38), (44, 22, 54), (156, 46, 32), (238, 218, 178)),
        "tide": ((36, 108, 194), (14, 30, 74), (28, 134, 188), (214, 232, 244)),
        "verdant": ((44, 140, 82), (20, 52, 40), (74, 164, 96), (224, 238, 206)),
        "astral": ((96, 52, 168), (18, 14, 44), (74, 38, 136), (230, 220, 244)),
    }[faction]
    inner, bg_top, bg_bot, text_box = fac_body

    # Era-distinct outer border styling!
    era_borders = {
        1: (224, 176, 68),   # 1996 warm vintage gold parchment
        2: (204, 136, 48),   # 1999 deep bronze cosmos
        3: (192, 204, 218),  # 2003 brushed Abyssal silver
        4: (34, 38, 56),     # 2008 dark full-art slate
        5: (246, 206, 78),   # 2016 24K molten gold anniversary
        6: (24, 22, 38),     # 2024 dark prismatic obsidian
    }
    border_outer = era_borders.get(era, (224, 176, 68))
    if rarity in ("GS", "GRAIL"):
        border_outer = (248, 210, 78)
    if card_id == "AC16-022":  # 20th Reprint intentionally brighter/paler border!
        border_outer = (242, 216, 122)

    img = Image.new("RGBA", (w, h), border_outer + (255,))
    d = ImageDraw.Draw(img)

    # Full-art Era 4/6 or SAR/PR/CI expands art canvas!
    is_full_art = (era in (4, 6) and rarity in ("SAR", "CI", "PR", "GRAIL"))
    if is_full_art:
        for y in range(3, h - 3):
            t = (y - 3) / float(h - 7)
            col = tuple(int(bg_top[i] * (1 - t) + bg_bot[i] * t) for i in range(3))
            d.line([(3, y), (w - 4, y)], fill=col)
        d.rectangle([2, 2, w - 3, h - 3], outline=border_outer, width=2)
        d.rectangle([7, 7, w - 8, 16], fill=(22, 24, 38, 220), outline=(245, 206, 98))
        d.rectangle([8, 86, w - 9, 118], fill=(24, 26, 40, 210), outline=(218, 198, 140))
        for ly, lw in [(92, 54), (99, 66), (106, 48)]:
            d.rectangle([13, ly, 13 + lw, ly + 2], fill=(224, 218, 198))
    else:
        d.rectangle([2, 2, w - 3, h - 3], fill=inner, outline=(32, 24, 22))
        d.rectangle([5, 5, w - 6, h - 6], fill=bg_bot, outline=(48, 36, 30))
        d.rectangle([8, 8, w - 9, 17], fill=text_box, outline=(48, 36, 28))
        for y in range(20, 74):
            t = (y - 20) / 53.0
            col = tuple(int(bg_top[i] * (1 - t) + bg_bot[i] * t) for i in range(3))
            d.line([(9, y), (w - 10, y)], fill=col)
        d.rectangle([8, 19, w - 9, 74], outline=(245, 206, 98) if era != 3 else (218, 232, 246))
        d.rectangle([8, 78, w - 9, 118], fill=text_box, outline=(62, 46, 34))
        for ly, lw in [(84, 52), (91, 68), (97, 64), (103, 46), (111, 24)]:
            d.rectangle([13, ly, 13 + lw, ly + 2], fill=(78, 62, 48))

    # Era 3 corner silver rivets
    if era == 3:
        for rx, ry in [(5, 5), (w - 8, 5), (5, h - 8), (w - 8, h - 8)]:
            d.rectangle([rx, ry, rx + 2, ry + 2], fill=(236, 244, 255), outline=(64, 78, 96))

    # 1st Edition Star Stamp on lower-left
    if edition == "1st_ed" or edition == "misprint_legend":
        d.rectangle([10, 72, 15, 77], fill=(24, 24, 30), outline=(248, 212, 84))
        d.point((12, 74), fill=(255, 232, 110))
        d.point((13, 75), fill=(255, 232, 110))

    # Header emblem & rarity gem pips at bottom-right
    emblem_col = {"ember": (218, 54, 36), "tide": (38, 134, 224), "verdant": (46, 162, 88), "astral": (134, 76, 224)}[faction]
    d.ellipse([10, 9, 16, 15], fill=emblem_col, outline=(28, 20, 22))
    d.rectangle([20, 11, 66, 14], fill=(238, 226, 186) if is_full_art else (58, 34, 28))
    pips = {"C": 1, "R": 2, "RH": 2, "H": 3, "SAR": 4, "CI": 4, "GS": 5, "PR": 5, "GRAIL": 6}.get(rarity, 1)
    for pi in range(pips):
        px = w - 13 - pi * 4
        d.rectangle([px, 112, px + 2, 114], fill=(255, 218, 76) if pips >= 3 else (172, 184, 204))

    return img, d


def draw_creature_motif(d: ImageDraw.ImageDraw, faction: str, variant: int, card_id: str, slab_form: str) -> None:
    # Special legendary Grail bespoke artworks!
    if card_id == "ACG-027":  # Shadowless BLUE-FLAME Misprint Dragon!
        d.polygon([(46, 42), (22, 24), (16, 42), (34, 48)], fill=(48, 76, 178), outline=(14, 20, 48))
        d.polygon([(56, 40), (80, 24), (84, 44), (66, 50)], fill=(58, 92, 204), outline=(14, 20, 48))
        d.ellipse([42, 42, 64, 68], fill=(64, 108, 222), outline=(14, 20, 48))
        d.ellipse([47, 48, 59, 66], fill=(168, 236, 255))
        d.polygon([(40, 30), (58, 28), (60, 38), (40, 38)], fill=(78, 128, 242), outline=(14, 20, 48))
        d.rectangle([45, 31, 47, 33], fill=(255, 255, 220))
        # Iconic ghost-blue misprint flame!
        d.polygon([(40, 35), (12, 46), (11, 66), (36, 44)], fill=(46, 152, 255))
        d.polygon([(38, 36), (17, 48), (17, 58), (35, 42)], fill=(122, 238, 255))
        d.polygon([(36, 37), (24, 46), (25, 51), (34, 40)], fill=(240, 255, 255))
        return

    if card_id == "ACG-028":  # 1997 Grand Cup Champion Aegis Shield!
        d.polygon([(48, 22), (72, 30), (68, 58), (48, 71), (28, 58), (24, 30)], fill=(238, 188, 54), outline=(48, 30, 10))
        d.polygon([(48, 27), (66, 34), (63, 55), (48, 66), (33, 55), (30, 34)], fill=(74, 38, 134), outline=(255, 234, 132))
        # Golden Cup chalice silhouette
        d.polygon([(39, 36), (57, 36), (53, 50), (43, 50)], fill=(255, 224, 88), outline=(58, 36, 12))
        d.rectangle([46, 50, 50, 58], fill=(255, 224, 88))
        d.rectangle([41, 58, 55, 61], fill=(255, 234, 132))
        return

    if card_id == "ACG-029":  # 1995 CMYK Color-Bar Test Print + Artist Seal!
        bar_cols = [(0, 220, 255), (255, 48, 168), (255, 228, 48), (24, 24, 30), (46, 184, 96)]
        for bi, bc in enumerate(bar_cols):
            d.rectangle([12 + bi * 14, 23, 24 + bi * 14, 33], fill=bc, outline=(24, 24, 30))
        # Sketch grid & miniature treant blueprint
        for gx in range(16, 84, 8):
            d.line([(gx, 36), (gx, 70)], fill=(96, 146, 114))
        for gy in range(38, 70, 8):
            d.line([(12, gy), (84, gy)], fill=(96, 146, 114))
        d.ellipse([36, 40, 60, 62], outline=(245, 238, 196), width=2)
        d.rectangle([66, 58, 82, 70], fill=(186, 42, 36), outline=(248, 212, 84))
        return

    if card_id == "ACG-030":  # The Primeval Ring (001/001)!
        d.ellipse([22, 22, 74, 72], outline=(255, 218, 78), width=5)
        d.ellipse([28, 28, 68, 66], outline=(168, 92, 255), width=2)
        d.polygon([(48, 32), (62, 47), (48, 62), (34, 47)], fill=(92, 246, 255), outline=(255, 255, 240))
        d.polygon([(48, 38), (56, 47), (48, 56), (40, 47)], fill=(255, 255, 255))
        for sx, sy in [(14, 24), (80, 24), (14, 68), (80, 68)]:
            d.line([(sx - 3, sy), (sx + 3, sy)], fill=(255, 244, 188))
            d.line([(sx, sy - 3), (sx, sy + 3)], fill=(255, 244, 188))
        return

    # Distinct silhouettes by faction + variant seed (4 variations per faction = rich diversity across all 30 cards!)
    h_shift = (variant % 4)
    if faction == "ember":
        dr = (h_shift - 1) * 16
        body_c = _tint((198, 48, 34), dr, h_shift * 8, 0)
        wing_c = _tint((152, 30, 26), dr, h_shift * 6, 0)
        flame_c = (255, 198, 62) if h_shift != 2 else (255, 118, 52)
        if h_shift == 0:  # Classic Dragon
            d.polygon([(46, 42), (24, 25), (18, 42), (34, 48)], fill=wing_c, outline=(36, 14, 16))
            d.polygon([(56, 40), (80, 24), (84, 44), (66, 50)], fill=body_c, outline=(36, 14, 16))
            d.ellipse([42, 42, 64, 68], fill=body_c, outline=(36, 14, 16))
            d.ellipse([47, 48, 59, 66], fill=(244, 198, 102))
            d.polygon([(42, 30), (58, 28), (60, 38), (40, 38)], fill=body_c, outline=(36, 14, 16))
            d.rectangle([45, 31, 47, 33], fill=(255, 242, 92))
            d.polygon([(40, 35), (14, 46), (12, 64), (36, 44)], fill=(255, 114, 34))
            d.polygon([(38, 36), (18, 48), (18, 58), (35, 42)], fill=flame_c)
        elif h_shift == 1:  # Whelp / Drake crouching
            d.ellipse([30, 42, 66, 68], fill=body_c, outline=(36, 14, 16))
            d.ellipse([36, 26, 60, 48], fill=_tint(body_c, 16, 10, 0), outline=(36, 14, 16))
            d.polygon([(58, 40), (78, 30), (74, 52)], fill=wing_c, outline=(36, 14, 16))
            d.rectangle([41, 33, 44, 36], fill=(255, 244, 98))
            d.ellipse([16, 46, 28, 58], fill=flame_c, outline=(255, 102, 28))
        elif h_shift == 2:  # Solar Phoenix wings spread wide
            d.polygon([(48, 48), (12, 24), (16, 54), (40, 56)], fill=(255, 118, 34), outline=(52, 18, 12))
            d.polygon([(48, 48), (84, 24), (80, 54), (56, 56)], fill=(255, 118, 34), outline=(52, 18, 12))
            d.polygon([(48, 48), (22, 32), (24, 48), (42, 52)], fill=(255, 222, 82))
            d.polygon([(48, 48), (74, 32), (72, 48), (54, 52)], fill=(255, 222, 82))
            d.ellipse([41, 32, 55, 62], fill=(224, 54, 32), outline=(42, 14, 12))
            d.polygon([(48, 22), (53, 33), (43, 33)], fill=(255, 238, 112))
        else:  # Magma Anvil / Armored Golem
            d.rectangle([28, 34, 68, 68], fill=(96, 46, 42), outline=(28, 16, 16))
            d.rectangle([34, 24, 62, 40], fill=(124, 56, 46), outline=(28, 16, 16))
            d.rectangle([40, 30, 45, 34], fill=(255, 214, 64))
            d.rectangle([51, 30, 56, 34], fill=(255, 214, 64))
            d.polygon([(48, 44), (58, 56), (48, 64), (38, 56)], fill=(255, 124, 36))

    elif faction == "tide":
        if h_shift == 0:  # Abyssal Serpent
            d.arc([16, 34, 64, 72], 180, 360, fill=(22, 86, 176), width=9)
            d.arc([42, 26, 82, 64], 0, 210, fill=(40, 144, 224), width=8)
            d.polygon([(34, 30), (54, 24), (58, 36), (38, 40)], fill=(38, 134, 218), outline=(14, 32, 68))
            d.polygon([(52, 24), (66, 20), (58, 32)], fill=(94, 246, 255))
            d.rectangle([40, 30, 43, 33], fill=(134, 255, 248))
        elif h_shift == 1:  # Frostwhale Spirit
            d.ellipse([16, 34, 76, 62], fill=(42, 124, 212), outline=(14, 34, 72))
            d.polygon([(70, 46), (86, 34), (84, 58)], fill=(68, 176, 244), outline=(14, 34, 72))
            d.ellipse([24, 46, 66, 60], fill=(178, 232, 255))
            d.rectangle([28, 42, 31, 45], fill=(255, 255, 255))
        elif h_shift == 2:  # Glacier Siren / Tide Mage
            d.polygon([(48, 36), (66, 70), (30, 70)], fill=(48, 132, 222), outline=(16, 34, 72))
            d.ellipse([40, 24, 56, 40], fill=(238, 214, 198), outline=(22, 38, 72))
            d.arc([24, 22, 72, 66], 200, 340, fill=(132, 246, 255), width=3)
        else:  # Star-Abyss Sovereign Crowned Leviathan
            d.polygon([(48, 22), (76, 44), (64, 70), (32, 70), (20, 44)], fill=(28, 92, 196), outline=(16, 24, 62))
            d.polygon([(48, 28), (64, 46), (48, 64), (32, 46)], fill=(86, 228, 255))
            d.polygon([(48, 36), (56, 46), (48, 56), (40, 46)], fill=(255, 252, 230))

    elif faction == "verdant":
        if h_shift == 0:  # Elder Treant
            for cx, cy, cr, col in [(48, 32, 18, (26, 108, 58)), (32, 38, 14, (42, 144, 76)), (64, 38, 14, (42, 144, 76)), (48, 28, 12, (98, 206, 114))]:
                d.ellipse([cx - cr, cy - cr, cx + cr, cy + cr], fill=col, outline=(18, 48, 30))
            d.polygon([(40, 40), (56, 40), (62, 70), (34, 70)], fill=(104, 68, 42), outline=(36, 24, 16))
            d.rectangle([43, 46, 46, 49], fill=(166, 255, 146))
            d.rectangle([50, 46, 53, 49], fill=(166, 255, 146))
        elif h_shift == 1:  # Emerald Glowmoth
            d.polygon([(48, 46), (16, 26), (18, 56), (42, 58)], fill=(54, 192, 118), outline=(16, 52, 34))
            d.polygon([(48, 46), (80, 26), (78, 56), (54, 58)], fill=(54, 192, 118), outline=(16, 52, 34))
            d.ellipse([24, 36, 36, 48], fill=(164, 255, 204))
            d.ellipse([60, 36, 72, 48], fill=(164, 255, 204))
            d.ellipse([44, 32, 52, 62], fill=(28, 72, 48))
        elif h_shift == 2:  # Mossback Fawn / Sylvan Stag
            d.ellipse([30, 44, 66, 64], fill=(124, 92, 54), outline=(36, 24, 16))
            d.ellipse([50, 32, 66, 48], fill=(142, 108, 66), outline=(36, 24, 16))
            d.line([(56, 32), (48, 22)], fill=(96, 212, 118), width=2)
            d.line([(60, 32), (70, 22)], fill=(96, 212, 118), width=2)
            d.rectangle([58, 37, 61, 40], fill=(238, 255, 186))
        else:  # Verdant Broodmother / Ring Crown
            d.ellipse([26, 26, 70, 68], outline=(104, 226, 128), width=4)
            d.ellipse([34, 34, 62, 60], outline=(248, 214, 86), width=2)
            d.polygon([(48, 32), (58, 48), (48, 62), (38, 48)], fill=(46, 186, 108), outline=(238, 255, 210))

    else:  # astral
        if h_shift == 0:  # Astrolabe Oracle
            d.ellipse([24, 24, 72, 70], outline=(248, 206, 84), width=3)
            d.ellipse([32, 31, 64, 63], outline=(168, 118, 255), width=2)
            d.polygon([(48, 36), (57, 47), (48, 58), (39, 47)], fill=(112, 242, 255), outline=(255, 250, 224))
        elif h_shift == 1:  # Rift Hourglass
            d.polygon([(30, 24), (66, 24), (48, 47)], fill=(158, 104, 255), outline=(248, 210, 92))
            d.polygon([(48, 47), (66, 70), (30, 70)], fill=(104, 218, 255), outline=(248, 210, 92))
            d.rectangle([28, 22, 68, 26], fill=(248, 210, 92))
            d.rectangle([28, 68, 68, 72], fill=(248, 210, 92))
        elif h_shift == 2:  # Obsidian Mana Stone
            d.polygon([(48, 22), (68, 40), (60, 68), (36, 68), (28, 40)], fill=(28, 24, 46), outline=(196, 132, 255))
            d.polygon([(48, 30), (58, 44), (48, 60), (38, 44)], fill=(142, 72, 244))
            d.polygon([(48, 38), (53, 44), (48, 52), (43, 44)], fill=(255, 232, 255))
        else:  # Mithril Chalice / Twin Oracles
            d.polygon([(32, 26), (64, 26), (54, 48), (42, 48)], fill=(248, 208, 82), outline=(64, 42, 12))
            d.rectangle([45, 48, 51, 62], fill=(248, 208, 82))
            d.rectangle([36, 62, 60, 68], fill=(255, 234, 146), outline=(64, 42, 12))
            d.ellipse([42, 29, 54, 41], fill=(168, 126, 255))

    # 130pt Relic metallic patch inset window!
    if slab_form == "130pt_relic":
        d.rectangle([26, 82, 70, 108], fill=(142, 88, 44), outline=(245, 202, 92), width=2)
        for rx in range(30, 68, 5):
            d.line([(rx, 85), (rx, 105)], fill=(186, 126, 64))


def generate_cards() -> None:
    data = json.load(open(CARDS_JSON, encoding="utf-8"))
    cards = data["cards"]

    # Generate all 30 unique individual card faces!
    faction_counters = {"ember": 0, "tide": 0, "verdant": 0, "astral": 0}
    for c in cards:
        cid = c["card_id"]
        fac = c["faction"]
        var_i = faction_counters[fac]
        faction_counters[fac] += 1
        img, d = draw_era_frame(c["era"], fac, c["rarity"], c["edition"], cid)
        draw_creature_motif(d, fac, var_i, cid, c["slab_form"])
        img.save(os.path.join(OUT_DIR, "cards", "by_id", f"{cid}.png"))

    # Also keep the 4 flagship faction defaults synced to iconic Era 1 heroes
    hero_map = {
        "card_ember_dragon.png": "AC96-002.png",
        "card_tide_leviathan.png": "AC96-004.png",
        "card_verdant_treant.png": "AC96-006.png",
        "card_astral_oracle.png": "AC08-018.png",
    }
    for dst_name, src_name in hero_map.items():
        img = Image.open(os.path.join(OUT_DIR, "cards", "by_id", src_name))
        img.save(os.path.join(OUT_DIR, "cards", dst_name))

    # Foil Mask (R=Art Window Holo, G=Outer Frame/Reverse Holo, B=Title Silver Foil)
    mask = Image.new("RGB", (96, 128), (0, 0, 0))
    md = ImageDraw.Draw(mask)
    md.rectangle([2, 2, 93, 125], fill=(0, 255, 0))
    md.rectangle([9, 20, 86, 73], fill=(255, 80, 0))
    md.rectangle([8, 8, 87, 17], fill=(0, 120, 255))
    md.rectangle([9, 79, 86, 117], fill=(0, 60, 0))
    mask.save(os.path.join(OUT_DIR, "cards", "card_holo_mask.png"))


def generate_packs() -> None:
    specs = [
        ("pack_gen96.png", (42, 68, 128), (228, 178, 62), (192, 52, 38)),
        ("pack_wyr99.png", (52, 32, 92), (168, 126, 255), (255, 134, 52)),
    ]
    for fname, body_col, foil_col, crest_col in specs:
        w, h = 80, 124
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        d.rectangle([4, 6, w - 5, h - 7], fill=body_col, outline=(20, 22, 34))
        for x in range(4, w - 4, 4):
            d.rectangle([x, 2, x + 2, 11], fill=(196, 206, 222), outline=(28, 32, 46))
            d.rectangle([x, h - 12, x + 2, h - 3], fill=(196, 206, 222), outline=(28, 32, 46))
        for x in range(8, w - 8, 6):
            d.line([(x, 6), (x, 12)], fill=(118, 132, 152))
            d.line([(x, h - 13), (x, h - 7)], fill=(118, 132, 152))
        d.rectangle([9, 16, w - 10, h - 17], outline=foil_col, width=2)
        d.ellipse([20, 36, 60, 76], fill=crest_col, outline=foil_col, width=2)
        d.polygon([(40, 42), (52, 56), (40, 70), (28, 56)], fill=(255, 228, 108), outline=(36, 20, 16))
        d.polygon([(40, 47), (46, 56), (40, 65), (34, 56)], fill=(255, 252, 232))
        d.line([(12, 86), (68, 28)], fill=(255, 255, 255, 160), width=3)
        d.line([(12, 92), (68, 34)], fill=(224, 240, 255, 110), width=1)
        for x in range(6, w - 6, 5):
            d.point((x, 14), fill=(255, 236, 120))
            d.point((x + 1, 14), fill=(255, 236, 120))
        img.save(os.path.join(OUT_DIR, "packs", fname))


def generate_npc_portraits() -> None:
    """Generates 7 crisp 48x48 pixel-art portraits for Pixel Slab Shop's town cast."""
    specs = {
        "xiaoli": {
            "bg": (58, 44, 62), "accent": (224, 122, 95), "skin": (246, 206, 174),
            "hair": (48, 36, 32), "coat": (214, 102, 74), "shirt": (246, 236, 210),
            "prop": "cap",
        },
        "linwei": {
            "bg": (34, 54, 58), "accent": (129, 178, 154), "skin": (248, 214, 188),
            "hair": (36, 30, 48), "coat": (58, 114, 98), "shirt": (236, 204, 118),
            "prop": "loupe",
        },
        "zhouming": {
            "bg": (38, 48, 68), "accent": (109, 131, 163), "skin": (238, 198, 168),
            "hair": (42, 42, 50), "coat": (76, 104, 144), "shirt": (218, 226, 238),
            "prop": "glasses",
        },
        "laowu": {
            "bg": (58, 48, 34), "accent": (200, 155, 60), "skin": (228, 184, 148),
            "hair": (132, 126, 120), "coat": (144, 102, 48), "shirt": (228, 210, 172),
            "prop": "flatcap",
        },
        "chen": {
            "bg": (44, 56, 44), "accent": (125, 154, 107), "skin": (236, 196, 166),
            "hair": (212, 216, 222), "coat": (92, 116, 82), "shirt": (242, 232, 204),
            "prop": "artist",
        },
        "akai": {
            "bg": (64, 34, 42), "accent": (224, 90, 71), "skin": (242, 198, 164),
            "hair": (32, 28, 38), "coat": (196, 58, 52), "shirt": (46, 52, 68),
            "prop": "headband",
        },
        "subai": {
            "bg": (28, 38, 68), "accent": (78, 104, 168), "skin": (246, 214, 190),
            "hair": (46, 52, 74), "coat": (44, 62, 112), "shirt": (248, 244, 234),
            "prop": "monocle",
        },
    }
    ink = (22, 20, 28)
    gold = (242, 198, 78)

    for npc_id, s in specs.items():
        w, h = 48, 48
        img = Image.new("RGBA", (w, h), (0, 0, 0, 255))
        d = ImageDraw.Draw(img)

        # Framed pixel backdrop with subtle diagonal highlight
        d.rectangle([0, 0, w - 1, h - 1], fill=s["bg"], outline=ink)
        d.rectangle([2, 2, w - 3, h - 3], outline=s["accent"])
        for x in range(4, w - 4, 4):
            d.point((x, 4), fill=s["accent"])

        # Shoulders / Jacket
        d.rectangle([9, 32, 38, 45], fill=s["coat"], outline=ink)
        d.polygon([(18, 32), (24, 41), (30, 32)], fill=s["shirt"], outline=ink)
        # Neck
        d.rectangle([20, 27, 27, 33], fill=s["skin"], outline=ink)
        # Head
        d.rectangle([15, 12, 32, 28], fill=s["skin"], outline=ink)
        # Ears
        d.rectangle([13, 18, 15, 22], fill=s["skin"], outline=ink)
        d.rectangle([32, 18, 34, 22], fill=s["skin"], outline=ink)

        # Hair base
        d.rectangle([14, 9, 33, 15], fill=s["hair"], outline=ink)
        d.rectangle([14, 13, 16, 20], fill=s["hair"])
        d.rectangle([31, 13, 33, 20], fill=s["hair"])

        # Eyes & Mouth
        d.rectangle([18, 19, 20, 21], fill=ink)
        d.rectangle([27, 19, 29, 21], fill=ink)
        d.point((18, 19), fill=(255, 255, 255))
        d.point((27, 19), fill=(255, 255, 255))
        d.line([(21, 25), (26, 25)], fill=(158, 86, 78))

        # Character-specific pixel props
        prop = s["prop"]
        if prop == "cap":
            d.rectangle([13, 7, 34, 13], fill=s["accent"], outline=ink)
            d.rectangle([24, 11, 37, 13], fill=(176, 74, 54), outline=ink)
            d.point((24, 24), fill=(158, 86, 78))
        elif prop == "loupe":
            # Long bob + scarf + brass jeweler loupe
            d.rectangle([13, 14, 16, 28], fill=s["hair"], outline=ink)
            d.rectangle([31, 14, 34, 28], fill=s["hair"], outline=ink)
            d.rectangle([16, 31, 31, 35], fill=s["accent"], outline=ink)
            d.ellipse([21, 36, 27, 42], fill=gold, outline=ink)
            d.rectangle([23, 38, 25, 40], fill=(136, 232, 246))
        elif prop == "glasses":
            # Rectangular pixel glasses + plaid collar lines
            d.rectangle([16, 17, 22, 22], outline=(36, 44, 62))
            d.rectangle([25, 17, 31, 22], outline=(36, 44, 62))
            d.line([(22, 19), (25, 19)], fill=(36, 44, 62))
            for px in range(12, 36, 5):
                d.line([(px, 34), (px, 44)], fill=(54, 78, 116))
        elif prop == "flatcap":
            # Newsboy flat cap + graying mustache
            d.rectangle([12, 7, 35, 12], fill=(116, 84, 42), outline=ink)
            d.line([(12, 12), (37, 12)], fill=ink)
            d.rectangle([19, 23, 28, 25], fill=s["hair"])
            d.rectangle([32, 36, 37, 41], fill=gold, outline=ink)
        elif prop == "artist":
            # Round artist glasses + silver goatee + brush pen
            d.rectangle([17, 18, 21, 22], outline=gold)
            d.rectangle([26, 18, 30, 22], outline=gold)
            d.line([(21, 20), (26, 20)], fill=gold)
            d.rectangle([21, 26, 26, 29], fill=s["hair"])
            d.line([(35, 29), (41, 42)], fill=gold, width=2)
        elif prop == "headband":
            # Spiky hair + crimson tournament headband
            for sx in (15, 20, 25, 30):
                d.polygon([(sx, 10), (sx + 2, 5), (sx + 4, 10)], fill=s["hair"], outline=ink)
            d.rectangle([14, 12, 33, 15], fill=s["accent"], outline=ink)
            d.rectangle([33, 13, 39, 15], fill=s["accent"])
        elif prop == "monocle":
            # Golden monocle + bow/tiepin
            d.rectangle([25, 17, 31, 22], outline=gold)
            d.line([(31, 22), (32, 31)], fill=gold)
            d.rectangle([23, 34, 25, 42], fill=gold)
            d.rectangle([22, 33, 26, 36], fill=(184, 46, 58), outline=ink)

        img.save(os.path.join(OUT_DIR, "npcs", f"npc_{npc_id}.png"))


def main() -> None:
    ensure_dirs()
    generate_palettes()
    generate_patterns()
    generate_cards()
    generate_packs()
    generate_npc_portraits()
    print(f"Generated 30 unique card faces + 7 NPC portraits + palettes + patterns + packs -> {os.path.relpath(OUT_DIR, ROOT)}")


if __name__ == "__main__":
    main()
