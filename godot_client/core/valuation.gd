class_name Valuation
extends RefCounted
## Pure-function card valuation & dynamic order scaling engine.
## Mathematically identical to taptap_lua_client/scripts/core/valuation.lua.


static func get_resonance_multiplier(card: Dictionary, blueprint: Dictionary) -> float:
	if blueprint.is_empty():
		return 1.0
	var tag := String(blueprint.get("resonance_tag", "any"))
	var bonus := float(blueprint.get("resonance_bonus", 1.0))
	if tag == "any":
		return 1.0
	if tag == String(card.get("faction", "")):
		return bonus
	if tag == String(card.get("slab_form", "")):
		return bonus
	if tag == String(card.get("rarity", "")):
		return bonus
	if tag.begins_with("era_"):
		var era_num := int(tag.trim_prefix("era_"))
		if int(card.get("era", 0)) == era_num:
			return bonus
	return 1.0


static func get_pop_multiplier(pop_count: int, pop_table: Dictionary) -> float:
	if pop_count <= 1:
		return float(pop_table.get("pop_1", 1.80))
	if pop_count <= 5:
		return float(pop_table.get("pop_2_to_5", 1.35))
	if pop_count <= 20:
		return float(pop_table.get("pop_6_to_20", 1.15))
	return float(pop_table.get("pop_gt_20", 1.00))


static func get_market_multiplier(card: Dictionary, active_events: Array) -> float:
	var mult := 1.0
	for ev in active_events:
		var key := String(ev.get("filter_key", ""))
		var target: Variant = ev.get("filter_val", null)
		if key != "" and card.has(key) and card[key] == target:
			mult *= float(ev.get("mult", 1.0))
	return mult


static func calculate_value(
	card: Dictionary,
	rarities: Dictionary,
	grade_multipliers: Dictionary,
	pop_multipliers: Dictionary,
	grade_key: String,
	blueprint: Dictionary = {},
	pop_count: int = 99,
	active_market_events: Array = []
) -> Dictionary:
	var base_val := float(card.get("base_value", 0.0))
	var edition_m := float(card.get("edition_mult", 1.0))
	var rarity_code := String(card.get("rarity", "C"))
	var craft_m := float(rarities.get(rarity_code, {}).get("craft_mult", 1.0))
	var grade_m := float(grade_multipliers.get(grade_key, 1.0))
	var pop_m := get_pop_multiplier(pop_count, pop_multipliers) if (grade_key == "10.0" or grade_key == "BL-10") else 1.0
	var market_m := get_market_multiplier(card, active_market_events)
	var resonance_m := get_resonance_multiplier(card, blueprint) if grade_key != "Altered" else 1.0

	var final_value := roundi(base_val * edition_m * craft_m * grade_m * pop_m * market_m * resonance_m)
	return {
		"final_value": final_value,
		"raw_g7_value": roundi(base_val * edition_m * craft_m),
		"edition_mult": edition_m,
		"craft_mult": craft_m,
		"grade_mult": grade_m,
		"pop_mult": pop_m,
		"market_mult": market_m,
		"resonance_mult": resonance_m,
	}


static func calculate_order_reward(market_value: int, shop_tier_data: Dictionary) -> int:
	var premium := float(shop_tier_data.get("order_premium_mult", 1.25))
	return roundi(float(market_value) * premium)


static func format_gold(amount: int) -> String:
	if amount >= 100_000_000:
		return "%.2f 亿" % (float(amount) / 100_000_000.0)
	if amount >= 10_000:
		return "%.2f 万" % (float(amount) / 10_000.0)
	var s := str(amount)
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = s[i] + out
		count += 1
	return out
