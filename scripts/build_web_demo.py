#!/usr/bin/env python3
"""
Builds the self-contained, offline-playable HTML5 Pixel Slab Shop Web Demo
(web_demo/index.html) by bundling:
- Canonical data/*.json (30 cards, 17 defects, 12 blueprints, economy, 10 Day 1-7 stories)
- 30 unique pixel card PNGs (96x128), 7 pixel NPC portraits (48x48), 2 vintage pack PNGs
into web_demo/template.html.
"""
import base64
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA_DIR = os.path.join(ROOT, "data")
TEX_DIR = os.path.join(ROOT, "godot_client", "assets", "textures")
TPL_PATH = os.path.join(ROOT, "web_demo", "template.html")
OUT_PATH = os.path.join(ROOT, "web_demo", "index.html")


def b64_png(path: str) -> str:
    with open(path, "rb") as f:
        return "data:image/png;base64," + base64.b64encode(f.read()).decode("ascii")


def main() -> None:
    game_data = {}
    for key, fname in [
        ("cards", "cards_mvp30.json"),
        ("defects", "defects_catalog.json"),
        ("blueprints", "slab_blueprints.json"),
        ("economy", "economy_tables.json"),
        ("dialogues", "dialogues_day1_3.json"),
    ]:
        with open(os.path.join(DATA_DIR, fname), encoding="utf-8") as f:
            game_data[key] = json.load(f)

    sprites = {"cards": {}, "npcs": {}, "packs": {}}
    card_dir = os.path.join(TEX_DIR, "cards", "by_id")
    for fn in sorted(os.listdir(card_dir)):
        if fn.endswith(".png"):
            sprites["cards"][fn[:-4]] = b64_png(os.path.join(card_dir, fn))

    npc_dir = os.path.join(TEX_DIR, "npcs")
    for fn in sorted(os.listdir(npc_dir)):
        if fn.startswith("npc_") and fn.endswith(".png"):
            sprites["npcs"][fn[4:-4]] = b64_png(os.path.join(npc_dir, fn))

    pack_dir = os.path.join(TEX_DIR, "packs")
    for fn in sorted(os.listdir(pack_dir)):
        if fn.endswith(".png"):
            sprites["packs"][fn[:-4]] = b64_png(os.path.join(pack_dir, fn))

    with open(TPL_PATH, encoding="utf-8") as f:
        html = f.read()

    assert "__GAME_DATA_JSON__" in html and "__SPRITES_JSON__" in html, "Template placeholders missing"
    data_blob = json.dumps(game_data, ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/")
    spr_blob = json.dumps(sprites, ensure_ascii=True, separators=(",", ":"))
    out_html = html.replace("__GAME_DATA_JSON__", data_blob).replace("__SPRITES_JSON__", spr_blob)

    os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)
    with open(OUT_PATH, "w", encoding="utf-8") as f:
        f.write(out_html)

    kb = os.path.getsize(OUT_PATH) / 1024.0
    print(
        f"Built web_demo/index.html ({kb:.1f} KB) with "
        f"{len(sprites['cards'])} cards, {len(sprites['npcs'])} NPCs, "
        f"{len(game_data['dialogues']['events'])} stories"
    )


if __name__ == "__main__":
    main()
