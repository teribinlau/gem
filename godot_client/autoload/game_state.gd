extends Node
## Persistent Session State & Save/Load Autoload (Godot 4.3).
## Holds shop progression, inventory cards, POP registry, tools, upgrades,
## daily visitor deck, and cross-scene navigation payloads.

signal state_changed

const SAVE_VERSION := 1
const SAVE_PATH := "user://save_slot_1.json"

var day: int = 1
var weekday: int = 1 # 1=周一 ... 7=周日
var shop_tier: int = 1
var gold: int = 4500
var reputation: int = 0
var stardust_tickets: int = 3
var craft_points: int = 1
var control_mode: String = "rhythm" # "rhythm" | "slider"
var audio_offset_ms: int = 0

var unlocked_tools: Array[String] = ["loupe_40x", "raking_light"]
var unlocked_blueprints: Array[String] = ["SLAB-001", "SLAB-002", "SLAB-003"]
var owned_upgrades: Array[String] = []
var locked_blueprint_id: String = ""

var inventory_cards: Array[Dictionary] = []
var pop_registry: Dictionary = {} # key: "card_id|grade_key" -> int
var discovered_cards: Dictionary = {} # card_id -> true
var discovered_fakes: Dictionary = {} # defect_id -> true
var daily_visitors: Array[Dictionary] = []

# Cross-scene navigation payloads
var active_visitor_id: String = ""
var active_card_uid: String = ""
var active_pack_cfg: Dictionary = {}
var last_grading_report: Dictionary = {}

var _next_uid: int = 1
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	if not DataRegistry.is_loaded:
		DataRegistry.load_all()
	new_game()


func new_game() -> void:
	day = 1
	weekday = 1
	shop_tier = 1
	gold = 4500
	reputation = 0
	stardust_tickets = 3
	craft_points = 1
	control_mode = "rhythm"
	audio_offset_ms = 0
	unlocked_tools = ["loupe_40x", "raking_light"]
	unlocked_blueprints = ["SLAB-001", "SLAB-002", "SLAB-003"]
	owned_upgrades = []
	locked_blueprint_id = ""
	inventory_cards.clear()
	pop_registry.clear()
	discovered_cards.clear()
	discovered_fakes.clear()
	_next_uid = 1

	# Starter card in Vault so player can immediately test Craft Workshop or fulfill Day 1 order!
	add_card_instance("AC96-005", ["surface_grime"], "初始收藏")
	_roll_daily_visitors()
	state_changed.emit()


func weekday_label() -> String:
	const NAMES := ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]
	return NAMES[clampi(weekday - 1, 0, 6)]


func weekday_event_hint() -> String:
	match weekday:
		1: return "行情更新 · 进货日"
		2: return "小镇交换市集"
		4: return "周四绝版公盘（Phase 3）"
		5: return "卡店主题夜（Phase 3）"
		6: return "周六金色大厅拍卖（Phase 3）"
		_: return "日常营业"


func add_card_instance(card_id: String, defects: Array, origin: String = "收卡") -> Dictionary:
	var raw_subs := GradingEngine.compute_raw_subgrades(defects, DataRegistry.defects_by_id)
	var min_s := minf(minf(float(raw_subs["CTR"]), float(raw_subs["CRN"])), minf(float(raw_subs["EDG"]), float(raw_subs["SRF"])))
	var avg_s := (float(raw_subs["CTR"]) + float(raw_subs["CRN"]) + float(raw_subs["EDG"]) + float(raw_subs["SRF"])) / 4.0
	var snapped := clampf(roundf(minf(avg_s, min_s + 0.5) * 2.0) / 2.0, 6.0, 10.0)
	var g_key := "Altered" if bool(raw_subs.get("is_tampered", false)) else ("%.1f" % snapped)

	var uid := "CARD-%04d" % _next_uid
	_next_uid += 1
	var inst := {
		"uid": uid,
		"card_id": card_id,
		"defects": defects.duplicate(),
		"subgrades": {
			"CTR": float(raw_subs["CTR"]),
			"CRN": float(raw_subs["CRN"]),
			"EDG": float(raw_subs["EDG"]),
			"SRF": float(raw_subs["SRF"]),
		},
		"grade_key": g_key,
		"is_slabbed": false,
		"blueprint_id": "SLAB-001",
		"pop_count": 99,
		"is_pop1": false,
		"origin": origin,
		"acquired_day": day,
	}
	inventory_cards.append(inst)
	discovered_cards[card_id] = true
	state_changed.emit()
	return inst


func get_card_instance(uid: String) -> Dictionary:
	for inst in inventory_cards:
		if String(inst.get("uid", "")) == uid:
			return inst
	return {}


func update_card_instance(updated: Dictionary) -> void:
	var uid := String(updated.get("uid", ""))
	for i in range(inventory_cards.size()):
		if String(inventory_cards[i].get("uid", "")) == uid:
			inventory_cards[i] = updated
			state_changed.emit()
			return


func remove_card_instance(uid: String) -> bool:
	for i in range(inventory_cards.size()):
		if String(inventory_cards[i].get("uid", "")) == uid:
			inventory_cards.remove_at(i)
			state_changed.emit()
			return true
	return false


func register_pop(card_id: String, grade_key: String) -> int:
	var key := "%s|%s" % [card_id, grade_key]
	var count := int(pop_registry.get(key, 0)) + 1
	pop_registry[key] = count
	return count


func get_card_valuation(inst: Dictionary) -> int:
	var card := DataRegistry.get_card(String(inst.get("card_id", "")))
	if card.is_empty():
		return 0
	var bp := DataRegistry.get_blueprint(String(inst.get("blueprint_id", "SLAB-001")))
	var g_key := String(inst.get("grade_key", "7.0"))
	var pop_c := int(inst.get("pop_count", 99))
	var res := Valuation.calculate_value(card, DataRegistry.rarities, DataRegistry.grade_multipliers, DataRegistry.pop_multipliers, g_key, bp, pop_c)
	return int(res["final_value"])


func get_visitor(visitor_id: String) -> Dictionary:
	for v in daily_visitors:
		if String(v.get("visitor_id", "")) == visitor_id:
			return v
	return {}


func update_visitor(updated: Dictionary) -> void:
	var vid := String(updated.get("visitor_id", ""))
	for i in range(daily_visitors.size()):
		if String(daily_visitors[i].get("visitor_id", "")) == vid:
			daily_visitors[i] = updated
			state_changed.emit()
			return


func buy_tool(tool_id: String) -> bool:
	if tool_id in unlocked_tools:
		return false
	var t: Dictionary = DataRegistry.tools.get(tool_id, {})
	if t.is_empty():
		return false
	var cost := int(t.get("cost", 0))
	if gold < cost:
		return false
	gold -= cost
	unlocked_tools.append(tool_id)
	state_changed.emit()
	return true


func buy_upgrade(item_id: String) -> bool:
	if item_id in owned_upgrades:
		return false
	for u in DataRegistry.workshop_upgrades:
		if String(u.get("item_id", "")) == item_id:
			var cost := int(u.get("cost", 0))
			if gold < cost:
				return false
			gold -= cost
			owned_upgrades.append(item_id)
			state_changed.emit()
			return true
	return false


func get_furniture_bonuses() -> Dictionary:
	var gold_line_pct := 0.0
	var slider_zone_pct := 0.0
	var perfect_ms_bonus := 0.0
	var slider_slow_pct := 0.0
	var altered_red_pct := 0.0
	for u in DataRegistry.workshop_upgrades:
		if String(u.get("item_id", "")) in owned_upgrades:
			gold_line_pct += float(u.get("rhythm_gold_line_bonus_pct", 0.0))
			slider_zone_pct += float(u.get("slider_zone_bonus_pct", 0.0))
			perfect_ms_bonus += float(u.get("rhythm_perfect_ms_bonus", 0.0))
			slider_slow_pct += float(u.get("slider_speed_slow_pct", 0.0))
			altered_red_pct += float(u.get("altered_risk_reduction_pct", 0.0))
	return {
		"rhythm_gold_line_pct": gold_line_pct,
		"slider_zone_pct": slider_zone_pct,
		"perfect_ms_bonus": perfect_ms_bonus,
		"slider_slow_pct": slider_slow_pct,
		"altered_reduction_pct": minf(altered_red_pct, 85.0),
	}


func try_upgrade_shop_tier() -> bool:
	var next_t := DataRegistry.get_shop_tier(shop_tier + 1)
	if next_t.is_empty():
		return false
	var cost := int(next_t.get("upgrade_cost", 0))
	var req_rep := int(next_t.get("rep_required", 0))
	if gold < cost or reputation < req_rep:
		return false
	gold -= cost
	shop_tier += 1
	stardust_tickets += 2
	craft_points += 1
	state_changed.emit()
	return true


func complete_order(visitor: Dictionary, card_uid: String) -> bool:
	if bool(visitor.get("completed", false)):
		return false
	if not remove_card_instance(card_uid):
		return false
	gold += int(visitor.get("reward_gold", 0))
	reputation += int(visitor.get("rep_reward", 20))
	var upd := visitor.duplicate(true)
	upd["completed"] = true
	upd["outcome"] = "已交付 +%s" % Valuation.format_gold(int(visitor.get("reward_gold", 0)))
	update_visitor(upd)
	return true


func advance_day() -> void:
	day += 1
	weekday = ((weekday) % 7) + 1
	_roll_daily_visitors()
	save_to_disk()
	state_changed.emit()


func _roll_daily_visitors() -> void:
	var tier_data := DataRegistry.get_shop_tier(shop_tier)
	var raw := AppraisalEngine.generate_daily_visitors(
		day,
		shop_tier,
		DataRegistry.cards,
		DataRegistry.rarities,
		DataRegistry.grade_multipliers,
		DataRegistry.sealed_packs,
		tier_data,
		_rng
	)
	daily_visitors.clear()
	for v in raw:
		daily_visitors.append(v)


func filter_inventory(status_filter: String = "all", faction_filter: String = "all", sort_by: String = "value_desc") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for inst in inventory_cards:
		var card := DataRegistry.get_card(String(inst.get("card_id", "")))
		if faction_filter != "all" and String(card.get("faction", "")) != faction_filter:
			continue
		var is_slabbed := bool(inst.get("is_slabbed", false))
		var g_key := String(inst.get("grade_key", "7.0"))
		match status_filter:
			"raw":
				if is_slabbed: continue
			"slabbed":
				if not is_slabbed: continue
			"bl10":
				if g_key != "BL-10": continue
			"grail":
				if String(card.get("rarity", "")) != "GRAIL": continue
		out.append(inst)

	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if sort_by == "grade_desc":
			var ga := 11.0 if String(a["grade_key"]) == "BL-10" else (-1.0 if String(a["grade_key"]) == "Altered" else float(a["grade_key"]))
			var gb := 11.0 if String(b["grade_key"]) == "BL-10" else (-1.0 if String(b["grade_key"]) == "Altered" else float(b["grade_key"]))
			return ga > gb
		elif sort_by == "newest":
			return String(a["uid"]) > String(b["uid"])
		else:
			return get_card_valuation(a) > get_card_valuation(b)
	)
	return out


func save_to_disk(path: String = SAVE_PATH) -> bool:
	var payload := {
		"save_version": SAVE_VERSION,
		"day": day,
		"weekday": weekday,
		"shop_tier": shop_tier,
		"gold": gold,
		"reputation": reputation,
		"stardust_tickets": stardust_tickets,
		"craft_points": craft_points,
		"control_mode": control_mode,
		"audio_offset_ms": audio_offset_ms,
		"unlocked_tools": unlocked_tools,
		"unlocked_blueprints": unlocked_blueprints,
		"owned_upgrades": owned_upgrades,
		"locked_blueprint_id": locked_blueprint_id,
		"inventory_cards": inventory_cards,
		"pop_registry": pop_registry,
		"discovered_cards": discovered_cards,
		"discovered_fakes": discovered_fakes,
		"next_uid": _next_uid,
	}
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	return true


func load_from_disk(path: String = SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var raw := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var p: Dictionary = parsed
	day = int(p.get("day", 1))
	weekday = int(p.get("weekday", 1))
	shop_tier = int(p.get("shop_tier", 1))
	gold = int(p.get("gold", 4500))
	reputation = int(p.get("reputation", 0))
	stardust_tickets = int(p.get("stardust_tickets", 3))
	craft_points = int(p.get("craft_points", 1))
	control_mode = String(p.get("control_mode", "rhythm"))
	audio_offset_ms = int(p.get("audio_offset_ms", 0))
	unlocked_tools.assign(p.get("unlocked_tools", ["loupe_40x", "raking_light"]))
	unlocked_blueprints.assign(p.get("unlocked_blueprints", ["SLAB-001", "SLAB-002", "SLAB-003"]))
	owned_upgrades.assign(p.get("owned_upgrades", []))
	locked_blueprint_id = String(p.get("locked_blueprint_id", ""))
	inventory_cards.clear()
	for entry in p.get("inventory_cards", []):
		inventory_cards.append(entry)
	pop_registry = p.get("pop_registry", {})
	discovered_cards = p.get("discovered_cards", {})
	discovered_fakes = p.get("discovered_fakes", {})
	_next_uid = int(p.get("next_uid", 1))
	_roll_daily_visitors()
	state_changed.emit()
	return true
