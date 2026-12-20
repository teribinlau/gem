#!/usr/bin/env python3
"""
Sync canonical data/*.json into godot_client/data/ and taptap_lua_client/data/
and validate JSON syntax + cross-file foreign keys.
"""
import argparse
import hashlib
import json
import os
import shutil
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC_DIR = os.path.join(ROOT, "data")
TARGETS = [
    os.path.join(ROOT, "godot_client", "data"),
    os.path.join(ROOT, "taptap_lua_client", "data"),
]
FILES = [
    "cards_mvp30.json",
    "defects_catalog.json",
    "slab_blueprints.json",
    "economy_tables.json",
    "dialogues_day1_3.json",
]


def sha256(path: str) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        h.update(f.read())
    return h.hexdigest()


def validate_canonical() -> None:
    cards = json.load(open(os.path.join(SRC_DIR, "cards_mvp30.json"), encoding="utf-8"))
    defects = json.load(open(os.path.join(SRC_DIR, "defects_catalog.json"), encoding="utf-8"))
    slabs = json.load(open(os.path.join(SRC_DIR, "slab_blueprints.json"), encoding="utf-8"))
    econ = json.load(open(os.path.join(SRC_DIR, "economy_tables.json"), encoding="utf-8"))

    assert len(cards["cards"]) == 30, "Expected 30 cards"
    defect_ids = {d["defect_id"] for d in defects["defects"]}
    card_ids = {c["card_id"] for c in cards["cards"]}
    for c in cards["cards"]:
        for d in c["common_defects"]:
            assert d in defect_ids, f"Unknown defect {d} in {c['card_id']}"
    for b in slabs["blueprints"]:
        sig = b.get("signature_card_id")
        if sig:
            assert sig in card_ids, f"Unknown signature_card_id {sig} in {b['blueprint_id']}"
    assert len(econ["shop_tiers"]) == 5, "Expected 5 shop tiers"
    print("Canonical data/*.json schema & FK validation: PASSED")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true", help="Verify copies match canonical data/ without modifying")
    args = parser.parse_args()

    validate_canonical()

    if args.check:
        ok = True
        for tdir in TARGETS:
            for fname in FILES:
                src = os.path.join(SRC_DIR, fname)
                dst = os.path.join(tdir, fname)
                if not os.path.exists(dst) or sha256(src) != sha256(dst):
                    print(f"MISMATCH: {dst} differs from {src}", file=sys.stderr)
                    ok = False
        if ok:
            print("All engine data mirrors are byte-identical to data/: PASSED")
            return 0
        return 1

    for tdir in TARGETS:
        os.makedirs(tdir, exist_ok=True)
        for fname in FILES:
            shutil.copy2(os.path.join(SRC_DIR, fname), os.path.join(tdir, fname))
        print(f"Synced {len(FILES)} JSON files -> {os.path.relpath(tdir, ROOT)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
