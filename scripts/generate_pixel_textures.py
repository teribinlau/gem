#!/usr/bin/env python3
"""
Procedural Pixel-Art Texture Generator for Pixel Slab Shop (Phase 1).
Generates crisp, nearest-neighbor, zero-AA pixel textures for:
- Hard-quantized holographic palette LUTs (10-step rainbow, 8-step 24K gold, 12-step prismatic)
- 6 holographic diffraction pattern maps (linear_96, cosmos_99, ripple_03, emboss_08, cracked_ice, prismatic)
- Packed physical wear texture (R=grime, G=diagonal crease, B=border whitening)
- 4 crisp pixel-art faction monster/artifact card faces (96x128) + holo foil mask
"""
import math
import os
import random
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "godot_client", "assets", "textures")


def ensure_dirs() -> None:
    for sub in ("palettes", "patterns", "cards"):
        os.makedirs(os.path.join(OUT_DIR, sub), exist_ok=True)


def save_lut(name: str, colors: list[tuple[int, int, int]]) -> None:
    img = Image.new("RGB", (len(colors), 1))
    for i, c in enumerate(colors):
        img.putpixel((i, 0), c)
    img.save(os.path.join(OUT_DIR, "palettes", name))


def generate_palettes() -> None:
    # 10-step vivid retro pixel rainbow holo palette (high saturation, zero muddy mids)
    save_lut("holo_rainbow_10step.png", [
        (255, 72, 108),   # coral red
        (255, 146, 56),   # vivid orange
        (255, 224, 72),   # sunlit yellow
        (140, 240, 96),   # mint lime
        (64, 232, 196),   # aqua cyan
        (68, 178, 255),   # sky azure
        (124, 114, 255),  # indigo violet
        (206, 98, 255),   # orchid purple
        (255, 110, 212),  # magenta pink
        (255, 248, 235),  # specular white highlight
    ])

    # 8-step 24K molten gold palette (GS / BL-10)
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

    # 12-step cosmic mythic prismatic palette (PR / GRAIL)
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

    # 1. 1996 Linear diagonal rainbow foil
    img = Image.new("L", (size, size))
    for y in range(size):
        for x in range(size):
            v = ((x * 0.65 + y * 0.35) / 22.0) % 1.0
            stripe = 0.08 * math.sin(x * 0.9)
            img.putpixel((x, y), int(max(0.0, min(1.0, (v + stripe) % 1.0)) * 255))
    img.save(os.path.join(OUT_DIR, "patterns", "holo_linear_96.png"))

    # 2. 1999 Cosmos swirl + pixel star bubbles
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

    # 3. 2003 Abyssal water ripple diffraction
    img = Image.new("L", (size, size))
    for y in range(size):
        for x in range(size):
            d1 = math.hypot(x - 40, y - 48)
            d2 = math.hypot(x - 92, y - 88)
            v = 0.5 + 0.3 * math.sin(d1 * 0.32) + 0.2 * math.cos(d2 * 0.28 + x * 0.05)
            img.putpixel((x, y), int(max(0.0, min(1.0, v)) * 255))
    img.save(os.path.join(OUT_DIR, "patterns", "holo_ripple_03.png"))

    # 4. 2008 SAR textured fingerprint / concentric emboss
    img = Image.new("L", (size, size))
    for y in range(size):
        for x in range(size):
            dx, dy = x - size * 0.5, y - size * 0.42
            dist = math.hypot(dx, dy) + 3.5 * math.sin(math.atan2(dy, dx) * 5.0)
            ridge = 0.5 + 0.5 * math.sin(dist * 0.72)
            img.putpixel((x, y), int(ridge * 255))
    img.save(os.path.join(OUT_DIR, "patterns", "holo_emboss_08.png"))

    # 5. Cracked Ice Voronoi shard pattern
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

    # 6. Prismatic diamond lattice
    img = Image.new("L", (size, size))
    for y in range(size):
        for x in range(size):
            gx = abs(((x + y) % 16) - 8) / 8.0
            gy = abs(((x - y) % 16) - 8) / 8.0
            v = ((gx * 0.55 + gy * 0.45) + (x + y * 0.5) / 128.0) % 1.0
            img.putpixel((x, y), int(v * 255))
    img.save(os.path.join(OUT_DIR, "patterns", "holo_prismatic.png"))

    # 7. Packed physical wear map: R=grime haze, G=diagonal crease ridge, B=edge whitening
    rng = random.Random(96)
    blobs = [(rng.uniform(16, 112), rng.uniform(16, 112), rng.uniform(12, 28)) for _ in range(14)]
    wear = Image.new("RGB", (size, size))
    for y in range(size):
        for x in range(size):
            # R: patchy vintage grime clouds
            g_acc = 0.0
            for bx, by, br in blobs:
                d = math.hypot(x - bx, y - by)
                if d < br:
                    g_acc = max(g_acc, (1.0 - d / br))
            r_byte = int(max(0.0, min(1.0, g_acc * 0.9 + ((x ^ y) & 7) / 40.0)) * 255)

            # G: diagonal corner crease across upper-right quadrant
            dist_line = abs((x * 0.72 + y * 0.69) - 108.0)
            crease = max(0.0, 1.0 - dist_line / 4.2) if (x > 42 and y < 96) else 0.0
            g_byte = int(max(0.0, min(1.0, crease)) * 255)

            # B: outer border chipping / edge whitening mask
            edge_d = min(x, y, size - 1 - x, size - 1 - y)
            notch = ((x * 13 + y * 29) % 17) / 17.0
            whiten = 1.0 if (edge_d < 4 or (edge_d < 8 and notch > 0.55)) else 0.0
            b_byte = int(whiten * 255)
            wear.putpixel((x, y), (r_byte, g_byte, b_byte))
    wear.save(os.path.join(OUT_DIR, "patterns", "noise_grime_crease.png"))


def draw_card_base(border_outer, border_inner, bg_top, bg_bot, text_box):
    w, h = 96, 128
    img = Image.new("RGBA", (w, h), border_outer + (255,))
    d = ImageDraw.Draw(img)
    # Outer vintage border & inner gold/silver bevel
    d.rectangle([2, 2, w - 3, h - 3], fill=border_inner, outline=(36, 28, 24))
    d.rectangle([5, 5, w - 6, h - 6], fill=bg_bot, outline=(52, 40, 32))
    # Header bar
    d.rectangle([8, 8, w - 9, 17], fill=text_box, outline=(48, 36, 28))
    # Art window gradient (dithered pixel bands)
    for y in range(20, 74):
        t = (y - 20) / 53.0
        col = tuple(int(bg_top[i] * (1 - t) + bg_bot[i] * t) for i in range(3))
        d.line([(9, y), (w - 10, y)], fill=col)
    d.rectangle([8, 19, w - 9, 74], outline=(245, 206, 98))
    # Ability / flavor parchment box
    d.rectangle([8, 78, w - 9, 118], fill=text_box, outline=(62, 46, 34))
    # Faux crisp pixel text lines
    for ly, lw in [(84, 52), (91, 68), (97, 64), (103, 46), (111, 24)]:
        d.rectangle([13, ly, 13 + lw, ly + 2], fill=(78, 62, 48))
    # 1st Edition Star stamp at lower-left of art frame
    d.rectangle([10, 72, 15, 77], fill=(24, 24, 30), outline=(248, 212, 84))
    d.point((12, 74), fill=(255, 232, 110))
    d.point((13, 75), fill=(255, 232, 110))
    return img, d


def generate_cards() -> None:
    # 1. Ember Dragon (Crimson fire-breathing pixel dragon)
    img, d = draw_card_base(
        border_outer=(224, 174, 64),
        border_inner=(198, 62, 42),
        bg_top=(46, 24, 58),
        bg_bot=(156, 48, 34),
        text_box=(236, 216, 174),
    )
    # Pixel stars in sky
    for sx, sy in [(14, 25), (26, 31), (78, 26), (82, 42), (18, 56)]:
        d.point((sx, sy), fill=(255, 238, 168))
    # Dragon wings (left & right silhouette)
    d.polygon([(46, 42), (24, 25), (18, 42), (34, 48)], fill=(142, 28, 24), outline=(36, 14, 16))
    d.polygon([(56, 40), (80, 24), (84, 44), (66, 50)], fill=(168, 36, 28), outline=(36, 14, 16))
    # Wing membranes
    d.polygon([(44, 42), (26, 29), (24, 40), (35, 45)], fill=(230, 122, 48))
    d.polygon([(58, 41), (77, 29), (79, 41), (66, 47)], fill=(238, 138, 56))
    # Dragon torso & belly
    d.ellipse([42, 42, 64, 68], fill=(198, 48, 34), outline=(36, 14, 16))
    d.ellipse([47, 48, 59, 66], fill=(244, 198, 102))
    # Neck & fierce head
    d.rectangle([48, 32, 56, 46], fill=(198, 48, 34), outline=(36, 14, 16))
    d.polygon([(42, 30), (58, 28), (60, 38), (40, 38)], fill=(214, 58, 38), outline=(36, 14, 16))
    # Horns & glowing eye
    d.line([(54, 28), (60, 22)], fill=(244, 210, 122), width=2)
    d.line([(48, 28), (50, 22)], fill=(244, 210, 122), width=2)
    d.rectangle([45, 31, 47, 33], fill=(255, 242, 92))
    # Flame breath streaming left!
    d.polygon([(40, 35), (14, 46), (12, 64), (36, 44)], fill=(255, 114, 34))
    d.polygon([(38, 36), (18, 48), (18, 58), (35, 42)], fill=(255, 214, 68))
    d.polygon([(36, 37), (24, 46), (25, 51), (34, 40)], fill=(255, 250, 215))
    # Header emblem
    d.ellipse([10, 9, 16, 15], fill=(216, 54, 36), outline=(42, 18, 16))
    d.rectangle([20, 11, 66, 14], fill=(64, 32, 24))
    d.rectangle([72, 11, 84, 14], fill=(196, 48, 34))
    img.save(os.path.join(OUT_DIR, "cards", "card_ember_dragon.png"))

    # 2. Tide Leviathan (Abyssal sapphire sea serpent)
    img, d = draw_card_base(
        border_outer=(186, 206, 228),
        border_inner=(36, 108, 196),
        bg_top=(14, 32, 76),
        bg_bot=(28, 134, 188),
        text_box=(214, 232, 244),
    )
    # Ocean waves & glowing runes
    for wy in [62, 67, 71]:
        d.line([(9, wy), (86, wy)], fill=(84, 208, 248))
    # Coiling serpent body
    d.arc([16, 34, 64, 72], 180, 360, fill=(22, 86, 176), width=9)
    d.arc([42, 26, 82, 64], 0, 210, fill=(40, 144, 224), width=8)
    # Glowing dorsal crest & head
    d.polygon([(34, 30), (54, 24), (58, 36), (38, 40)], fill=(38, 134, 218), outline=(14, 32, 68))
    d.polygon([(52, 24), (66, 20), (58, 32)], fill=(94, 246, 255))
    d.rectangle([40, 30, 43, 33], fill=(134, 255, 248))
    for bx, by in [(22, 28), (74, 34), (68, 56), (26, 54)]:
        d.ellipse([bx, by, bx + 4, by + 4], outline=(168, 248, 255))
    d.ellipse([10, 9, 16, 15], fill=(38, 132, 224), outline=(14, 38, 72))
    d.rectangle([20, 11, 68, 14], fill=(24, 52, 92))
    img.save(os.path.join(OUT_DIR, "cards", "card_tide_leviathan.png"))

    # 3. Verdant Elder Treant (Emerald forest guardian)
    img, d = draw_card_base(
        border_outer=(188, 198, 124),
        border_inner=(42, 138, 82),
        bg_top=(22, 54, 42),
        bg_bot=(72, 162, 94),
        text_box=(224, 236, 206),
    )
    # Canopy foliage
    for cx, cy, cr, col in [(48, 32, 18, (26, 108, 58)), (32, 38, 14, (42, 144, 76)), (64, 38, 14, (42, 144, 76)), (48, 28, 12, (98, 206, 114))]:
        d.ellipse([cx - cr, cy - cr, cx + cr, cy + cr], fill=col, outline=(18, 48, 30))
    # Ancient bark trunk & roots
    d.polygon([(40, 40), (56, 40), (62, 70), (34, 70)], fill=(104, 68, 42), outline=(36, 24, 16))
    # Glowing emerald spirit eyes & heart rune
    d.rectangle([43, 46, 46, 49], fill=(166, 255, 146))
    d.rectangle([50, 46, 53, 49], fill=(166, 255, 146))
    d.polygon([(48, 54), (52, 60), (48, 65), (44, 60)], fill=(122, 248, 178))
    d.ellipse([10, 9, 16, 15], fill=(46, 162, 88), outline=(18, 52, 30))
    d.rectangle([20, 11, 66, 14], fill=(32, 72, 42))
    img.save(os.path.join(OUT_DIR, "cards", "card_verdant_treant.png"))

    # 4. Astral Primeval Ring / Astrolabe (Cosmic arcane gold & violet)
    img, d = draw_card_base(
        border_outer=(242, 204, 86),
        border_inner=(92, 48, 164),
        bg_top=(18, 14, 42),
        bg_bot=(74, 36, 134),
        text_box=(228, 218, 242),
    )
    # Starfield
    for sx, sy in [(14, 24), (24, 48), (74, 26), (80, 56), (32, 64), (66, 66)]:
        d.point((sx, sy), fill=(255, 244, 188))
    # Concentric golden astrolabe rings
    d.ellipse([24, 24, 72, 70], outline=(248, 206, 84), width=3)
    d.ellipse([32, 31, 64, 63], outline=(168, 118, 255), width=2)
    d.line([(48, 21), (48, 73)], fill=(248, 206, 84), width=1)
    d.line([(21, 47), (75, 47)], fill=(248, 206, 84), width=1)
    # Glowing prism crystal core
    d.polygon([(48, 36), (57, 47), (48, 58), (39, 47)], fill=(112, 242, 255), outline=(255, 250, 224))
    d.polygon([(48, 40), (53, 47), (48, 54), (43, 47)], fill=(255, 255, 255))
    d.ellipse([10, 9, 16, 15], fill=(132, 76, 224), outline=(42, 18, 72))
    d.rectangle([20, 11, 66, 14], fill=(48, 28, 86))
    img.save(os.path.join(OUT_DIR, "cards", "card_astral_oracle.png"))

    # 5. Foil Mask (R=Art Window Holo, G=Outer Frame/Reverse Holo, B=Title Silver Foil)
    mask = Image.new("RGB", (96, 128), (0, 0, 0))
    md = ImageDraw.Draw(mask)
    # Green channel: outer border & decorative body (for Reverse Holo / Full Art / Gold Secret)
    md.rectangle([2, 2, 93, 125], fill=(0, 255, 0))
    # Red channel: hero art window (classic holo foil)
    md.rectangle([9, 20, 86, 73], fill=(255, 80, 0))
    # Blue channel: header title bar (silver foil title)
    md.rectangle([8, 8, 87, 17], fill=(0, 120, 255))
    # Keep parchment ability text readable (subtle holo only)
    md.rectangle([9, 79, 86, 117], fill=(0, 60, 0))
    mask.save(os.path.join(OUT_DIR, "cards", "card_holo_mask.png"))


def generate_packs() -> None:
    os.makedirs(os.path.join(OUT_DIR, "packs"), exist_ok=True)
    specs = [
        ("pack_gen96.png", (42, 68, 128), (228, 178, 62), (192, 52, 38), "1996"),
        ("pack_wyr99.png", (52, 32, 92), (168, 126, 255), (255, 134, 52), "1999"),
    ]
    for fname, body_col, foil_col, crest_col, _year in specs:
        w, h = 80, 124
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        # Main crimped foil wrapper body
        d.rectangle([4, 6, w - 5, h - 7], fill=body_col, outline=(20, 22, 34))
        # Top and bottom serrated heat-seal crimps
        for x in range(4, w - 4, 4):
            d.rectangle([x, 2, x + 2, 11], fill=(196, 206, 222), outline=(28, 32, 46))
            d.rectangle([x, h - 12, x + 2, h - 3], fill=(196, 206, 222), outline=(28, 32, 46))
        # Vertical crimp ribs
        for x in range(8, w - 8, 6):
            d.line([(x, 6), (x, 12)], fill=(118, 132, 152))
            d.line([(x, h - 13), (x, h - 7)], fill=(118, 132, 152))
        # Inner foil gold border
        d.rectangle([9, 16, w - 10, h - 17], outline=foil_col, width=2)
        # Center crest emblem & pixel dragon diamond
        d.ellipse([20, 36, 60, 76], fill=crest_col, outline=foil_col, width=2)
        d.polygon([(40, 42), (52, 56), (40, 70), (28, 56)], fill=(255, 228, 108), outline=(36, 20, 16))
        d.polygon([(40, 47), (46, 56), (40, 65), (34, 56)], fill=(255, 252, 232))
        # Foil sheen diagonal streak
        d.line([(12, 86), (68, 28)], fill=(255, 255, 255, 160), width=3)
        d.line([(12, 92), (68, 34)], fill=(224, 240, 255, 110), width=1)
        # Tear line perforation indicator
        for x in range(6, w - 6, 5):
            d.point((x, 14), fill=(255, 236, 120))
            d.point((x + 1, 14), fill=(255, 236, 120))
        img.save(os.path.join(OUT_DIR, "packs", fname))


def main() -> None:
    ensure_dirs()
    generate_palettes()
    generate_patterns()
    generate_cards()
    generate_packs()
    print(f"Generated pixel textures into {os.path.relpath(OUT_DIR, ROOT)}")


if __name__ == "__main__":
    main()
