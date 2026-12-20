class_name GachaDisplay
extends RefCounted
## Pure-function Stardust Blueprint Pool (with 120-pull hard pity & zero stat P2W),
## Display Wall multi-slab synergy bonuses, and Shop Tier 3+ Apprentice automation.
## Mirrors taptap_lua_client/scripts/core/gacha_display.lua 1:1.

const PITY_LIMIT := 120


static func roll_blueprint(
	legacy_blueprints: Array,
	owned_ids: Array,
	pity_count: int,
	rng: RandomNumberGenerator
) -> Dictionary:
	if legacy_blueprints.is_empty():
		return { "ok": false, "blueprint_id": "", "is_new": false, "is_pity": false, "new_pity": pity_count, "refund_gold": 0 }

	var next_pity := pity_count + 1
	var is_pity := next_pity >= PITY_LIMIT
	var hit_rate := 0.08
	var got_legacy := is_pity or (rng.randf() < hit_rate)

	if got_legacy:
		var unowned: Array = []
		for b in legacy_blueprints:
			var bid := String(b.get("blueprint_id", ""))
			if bid not in owned_ids:
				unowned.append(b)
		var chosen: Dictionary = unowned[rng.randi_range(0, unowned.size() - 1)] if not unowned.is_empty() else legacy_blueprints[rng.randi_range(0, legacy_blueprints.size() - 1)]
		var cid := String(chosen.get("blueprint_id", ""))
		var is_new := cid not in owned_ids
		return {
			"ok": true,
			"tier": "legacy_gacha",
			"blueprint_id": cid,
			"name_cn": String(chosen.get("name_cn", cid)),
			"signature_hint": String(chosen.get("signature_obtain_hint", "")),
			"is_new": is_new,
			"is_pity": is_pity,
			"new_pity": 0,
			"refund_gold": 0 if is_new else 5000,
		}

	# Consolation prize: craft dust gold + pity progresses
	return {
		"ok": true,
		"tier": "material",
		"blueprint_id": "",
		"name_cn": "防静电金箔耗材礼袋",
		"signature_hint": "",
		"is_new": false,
		"is_pity": false,
		"new_pity": next_pity,
		"refund_gold": 650,
	}


static func compute_display_wall_bonuses(wall_uids: Array, inventory_cards: Array, cards_by_id: Dictionary) -> Dictionary:
	var faction_counts: Dictionary = { "ember": 0, "tide": 0, "verdant": 0, "astral": 0 }
	var black_label_count := 0
	var slab_count := 0
	for uid in wall_uids:
		for inst in inventory_cards:
			if String(inst.get("uid", "")) == String(uid):
				slab_count += 1
				var c: Dictionary = cards_by_id.get(String(inst.get("card_id", "")), {})
				var fac := String(c.get("faction", ""))
				if faction_counts.has(fac):
					faction_counts[fac] = int(faction_counts[fac]) + 1
				if String(inst.get("grade_key", "")) == "BL-10":
					black_label_count += 1
				break

	var best_faction := ""
	var best_count := 0
	for fac in faction_counts.keys():
		var cnt := int(faction_counts[fac])
		if cnt > best_count:
			best_count = cnt
			best_faction = String(fac)

	var tip_bonus_pct := mini(slab_count * 4 + black_label_count * 12 + (18 if best_count >= 3 else 0), 120)
	return {
		"slab_count": slab_count,
		"black_label_count": black_label_count,
		"synergy_faction": best_faction if best_count >= 3 else "",
		"synergy_active": best_count >= 3,
		"tip_bonus_pct": tip_bonus_pct,
	}


static func run_apprentice_daily_batch(shop_tier: int, apprentice_slots: int, expected_daily_profit: int) -> Dictionary:
	if apprentice_slots <= 0:
		return { "orders_done": 0, "gold_earned": 0, "rep_earned": 0 }
	var orders_done := apprentice_slots * 2
	var gold_earned := roundi(float(expected_daily_profit) * 0.14 * float(apprentice_slots))
	var rep_earned := apprentice_slots * (4 + shop_tier)
	return {
		"orders_done": orders_done,
		"gold_earned": gold_earned,
		"rep_earned": rep_earned,
	}
