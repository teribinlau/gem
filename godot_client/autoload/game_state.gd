extends Node
## Persistent Session State & Save/Load Autoload (Godot 4.3, v1.1.0 Polish).
## Fixes & Additions:
## - Auto-loads save_slot_1.json on boot (with reset_save() support)
## - Craft Skill Tree (steady_hand / rhythm_flow / eagle_eye / auction_intel) spending craft_points
## - Shop Blueprint purchasing (SLAB-004..008) & auto-unlocking SLAB-012 on BL-10 achievement
## - Master Refiner Bench (master_refine_card) for casual player safety net
## - Zhou Ming Pencil-Marked Ember Dragon quest + NPC memorial autograph slab rewards
## - Live unclaimed achievement badge counter

signal state_changed

const SAVE_VERSION := 3
const SAVE_PATH := "user://save_slot_1.json"
const SKILL_MAX_LEVEL := 5

var day: int = 1
var weekday: int = 1 # 1=周一 ... 7=周日
var shop_tier: int = 1
var gold: int = 4500
var reputation: int = 0
var stardust_tickets: int = 4
var craft_points: int = 2
var control_mode: String = "rhythm" # "rhythm" | "slider"
var audio_offset_ms: int = 0

var unlocked_tools: Array[String] = ["loupe_40x", "raking_light"]
var unlocked_blueprints: Array[String] = ["SLAB-001", "SLAB-002", "SLAB-003"]
var owned_upgrades: Array[String] = []
var locked_blueprint_id: String = ""
var skill_levels: Dictionary = {
	"steady_hand": 0,
	"rhythm_flow": 0,
	"eagle_eye": 0,
	"auction_intel": 0,
}

var inventory_cards: Array[Dictionary] = []
var pop_registry: Dictionary = {} # key: "card_id|grade_key" -> int
var discovered_cards: Dictionary = {} # card_id -> true
var discovered_fakes: Dictionary = {} # defect_id -> true
var daily_visitors: Array[Dictionary] = []

# Phase 3 & Phase 4 & Polish state
var active_market_events: Array[Dictionary] = []
var stardust_pity_count: int = 0
var display_wall_uids: Array[String] = []
var museum_exhibit_uids: Array[String] = []
var npc_affinity: Dictionary = {}
var completed_story_events: Dictionary = {} # event_id -> true
var claimed_achievements: Dictionary = {} # ach_id -> true
var claimed_npc_gifts: Dictionary = {} # npc_id -> true
var zhouming_quest_done: bool = false
var last_daily_summary: String = ""
var no_ad_pass_active: bool = false

# Cross-scene navigation payloads
var active_visitor_id: String = ""
var active_card_uid: String = ""
var active_pack_cfg: Dictionary = {}
var active_story_event_id: String = ""
var last_grading_report: Dictionary = {}

var _next_uid: int = 1
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	if not DataRegistry.is_loaded:
		DataRegistry.load_all()
	# Auto-load existing player save on launch; only start fresh if no save exists
	if not load_from_disk(SAVE_PATH):
		new_game()


func new_game() -> void:
	day = 1
	weekday = 1
	shop_tier = 1
	gold = 4500
	reputation = 0
	stardust_tickets = 4
	craft_points = 2
	control_mode = "rhythm"
	audio_offset_ms = 0
	unlocked_tools = ["loupe_40x", "raking_light"]
	unlocked_blueprints = ["SLAB-001", "SLAB-002", "SLAB-003"]
	owned_upgrades = []
	locked_blueprint_id = ""
	skill_levels = { "steady_hand": 0, "rhythm_flow": 0, "eagle_eye": 0, "auction_intel": 0 }
	inventory_cards.clear()
	pop_registry.clear()
	discovered_cards.clear()
	discovered_fakes.clear()
	active_market_events.clear()
	stardust_pity_count = 0
	display_wall_uids.clear()
	museum_exhibit_uids.clear()
	npc_affinity.clear()
	completed_story_events.clear()
	claimed_achievements.clear()
	claimed_npc_gifts.clear()
	zhouming_quest_done = false
	last_daily_summary = ""
	_next_uid = 1

	add_card_instance("AC96-005", ["surface_grime"], "初始收藏")
	_roll_market_events()
	_roll_daily_visitors()
	state_changed.emit()


func reset_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	new_game()
	save_to_disk()


func weekday_label() -> String:
	const NAMES := ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]
	return NAMES[clampi(weekday - 1, 0, 6)]


func weekday_event_hint() -> String:
	match weekday:
		1: return "周一 · 行情更新与进货日"
		2: return "周二 · 小镇交换市集"
		4: return "周四 · 绝版整箱公盘（拍卖厅）"
		5: return "周五 · 装裱展墙主题夜"
		6: return "周六 · 金色大厅传奇拍卖会"
		_: return "日常营业 · 可随时进拍卖厅演练"


func get_active_festival() -> Dictionary:
	return MuseumFestival.get_active_festival(day)


func get_next_unseen_story_event() -> Dictionary:
	for ev in DataRegistry.story_events:
		var eid := String(ev.get("event_id", ""))
		if int(ev.get("day", 1)) <= day and not completed_story_events.has(eid):
			return ev
	return {}


func apply_story_choice(ev: Dictionary, choice: Dictionary) -> void:
	var eid := String(ev.get("event_id", ""))
	var npc_id := String(ev.get("npc_id", ""))
	completed_story_events[eid] = true
	if npc_id != "":
		npc_affinity[npc_id] = int(npc_affinity.get(npc_id, 0)) + int(choice.get("affinity", 0))
	reputation += int(choice.get("rep", 0))
	gold = maxi(gold + int(choice.get("gold_delta", 0)), 0)
	stardust_tickets += int(choice.get("stardust", 0))
	var bp_id := String(choice.get("unlock_blueprint", ""))
	if bp_id != "" and bp_id not in unlocked_blueprints:
		unlocked_blueprints.append(bp_id)
	save_to_disk()
	state_changed.emit()


func add_card_instance(card_id: String, defects: Array, origin: String = "收卡", special_tag: String = "") -> Dictionary:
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
		"special_tag": special_tag,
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
	display_wall_uids.erase(uid)
	museum_exhibit_uids.erase(uid)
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
	var res := Valuation.calculate_value(
		card,
		DataRegistry.rarities,
		DataRegistry.grade_multipliers,
		DataRegistry.pop_multipliers,
		g_key,
		bp,
		pop_c,
		active_market_events
	)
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
	save_to_disk()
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
			save_to_disk()
			state_changed.emit()
			return true
	return false


func buy_blueprint(blueprint_id: String) -> bool:
	if blueprint_id in unlocked_blueprints:
		return false
	var bp := DataRegistry.get_blueprint(blueprint_id)
	if bp.is_empty() or not bp.has("cost"):
		return false
	var cost := int(bp.get("cost", 0))
	if gold < cost:
		return false
	gold -= cost
	unlocked_blueprints.append(blueprint_id)
	save_to_disk()
	state_changed.emit()
	return true


func upgrade_skill(skill_id: String) -> bool:
	if not skill_levels.has(skill_id) or craft_points <= 0:
		return false
	var cur := int(skill_levels[skill_id])
	if cur >= SKILL_MAX_LEVEL:
		return false
	craft_points -= 1
	skill_levels[skill_id] = cur + 1
	save_to_disk()
	state_changed.emit()
	return true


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

	# Stack Skill Tree buffs directly onto tangible tactile feel!
	var steady_lv := int(skill_levels.get("steady_hand", 0))
	var rhythm_lv := int(skill_levels.get("rhythm_flow", 0))
	var eagle_lv := int(skill_levels.get("eagle_eye", 0))
	var intel_lv := int(skill_levels.get("auction_intel", 0))

	return {
		"rhythm_gold_line_pct": gold_line_pct + float(steady_lv) * 6.0,
		"slider_zone_pct": slider_zone_pct + float(steady_lv) * 6.0,
		"perfect_ms_bonus": perfect_ms_bonus + float(rhythm_lv) * 10.0,
		"slider_slow_pct": minf(slider_slow_pct + float(rhythm_lv) * 5.0, 48.0),
		"altered_reduction_pct": minf(altered_red_pct + float(steady_lv) * 8.0, 90.0),
		"eagle_eye_radius_bonus": float(eagle_lv) * 0.035,
		"auction_intel_level": intel_lv,
	}


func get_master_refine_cost(inst: Dictionary) -> int:
	if inst.is_empty():
		return 0
	var base := maxi(get_card_valuation(inst), 2400)
	return maxi(roundi(float(base) * 0.35), 1200)


func master_refine_card(uid: String) -> Dictionary:
	## Master Refiner safety net: pays gold to polish any non-Altered slab to 10.0 GEM (or BL-10 if already 10.0).
	var inst := get_card_instance(uid)
	if inst.is_empty():
		return { "ok": false, "reason": "not_found" }
	var cur_g := String(inst.get("grade_key", "7.0"))
	if cur_g == "Altered":
		return { "ok": false, "reason": "altered_cannot_refine" }
	if cur_g == "BL-10":
		return { "ok": false, "reason": "already_max" }
	var fee := get_master_refine_cost(inst)
	if gold < fee:
		return { "ok": false, "reason": "no_gold", "cost": fee }
	gold -= fee
	var target_grade := "BL-10" if cur_g == "10.0" else "10.0"
	var pop_c := register_pop(String(inst["card_id"]), target_grade)
	var upd := inst.duplicate(true)
	upd["defects"] = []
	upd["is_slabbed"] = true
	upd["grade_key"] = target_grade
	upd["subgrades"] = {
		"CTR": 10.0 if target_grade == "BL-10" else 9.5,
		"CRN": 10.0,
		"EDG": 10.0,
		"SRF": 10.0,
	}
	upd["pop_count"] = pop_c
	upd["is_pop1"] = (pop_c == 1)
	update_card_instance(upd)
	reputation += 25 if target_grade == "BL-10" else 12
	save_to_disk()
	return { "ok": true, "grade_key": target_grade, "fee": fee, "pop_count": pop_c, "card": upd }


func get_display_wall_bonuses() -> Dictionary:
	return GachaDisplay.compute_display_wall_bonuses(display_wall_uids, inventory_cards, DataRegistry.cards_by_id)


func toggle_display_wall_card(uid: String) -> bool:
	if uid in display_wall_uids:
		display_wall_uids.erase(uid)
		state_changed.emit()
		return false
	var tdata := DataRegistry.get_shop_tier(shop_tier)
	var limit := int(tdata.get("display_wall_slots", 3))
	if display_wall_uids.size() >= limit:
		return false
	display_wall_uids.append(uid)
	state_changed.emit()
	return true


func toggle_museum_exhibit(uid: String) -> bool:
	if uid in museum_exhibit_uids:
		museum_exhibit_uids.erase(uid)
		state_changed.emit()
		return false
	if museum_exhibit_uids.size() >= 6:
		return false
	museum_exhibit_uids.append(uid)
	state_changed.emit()
	return true


func get_achievement_stats() -> Dictionary:
	var bl10_c := 0
	for inst in inventory_cards:
		if String(inst.get("grade_key", "")) == "BL-10":
			bl10_c += 1
	for k in pop_registry.keys():
		if String(k).ends_with("|BL-10"):
			bl10_c = maxi(bl10_c, int(pop_registry[k]))
	return {
		"fakes_count": discovered_fakes.size(),
		"codex_count": discovered_cards.size(),
		"bl10_count": bl10_c,
		"gold": gold,
		"shop_tier": shop_tier,
	}


func get_unclaimed_achievement_count() -> int:
	var stats := get_achievement_stats()
	var n := 0
	for ach in MuseumFestival.ACHIEVEMENTS:
		var aid := String(ach["id"])
		if not claimed_achievements.has(aid) and MuseumFestival.check_achievement_progress(ach, stats):
			n += 1
	return n


func claim_achievement(ach_id: String) -> bool:
	if claimed_achievements.has(ach_id):
		return false
	var stats := get_achievement_stats()
	for ach in MuseumFestival.ACHIEVEMENTS:
		if String(ach["id"]) == ach_id:
			if MuseumFestival.check_achievement_progress(ach, stats):
				claimed_achievements[ach_id] = true
				stardust_tickets += int(ach["stardust"])
				craft_points += int(ach["craft_pts"])
				# First BL-10 achievement automatically unlocks SLAB-012 Obsidian Gold Pristine Vault!
				if ach_id == "ach_bl10_first" and "SLAB-012" not in unlocked_blueprints:
					unlocked_blueprints.append("SLAB-012")
				save_to_disk()
				state_changed.emit()
				return true
			return false
	return false


func find_zhouming_pencil_card() -> String:
	for inst in inventory_cards:
		if String(inst.get("special_tag", "")) == "zhouming_pencil_ming":
			return String(inst["uid"])
	return ""


func deliver_zhouming_quest(uid: String) -> bool:
	if zhouming_quest_done:
		return false
	var inst := get_card_instance(uid)
	if inst.is_empty() or String(inst.get("special_tag", "")) != "zhouming_pencil_ming":
		return false
	remove_card_instance(uid)
	zhouming_quest_done = true
	npc_affinity["zhouming"] = int(npc_affinity.get("zhouming", 0)) + 35
	gold += 12000
	reputation += 50
	stardust_tickets += 3
	save_to_disk()
	state_changed.emit()
	return true


func claim_npc_memorial_card(npc_id: String) -> Dictionary:
	if claimed_npc_gifts.has(npc_id) or int(npc_affinity.get(npc_id, 0)) < 35:
		return {}
	var npc: Dictionary = DataRegistry.npcs.get(npc_id, {})
	if npc.is_empty():
		return {}
	claimed_npc_gifts[npc_id] = true
	var cid := String(npc.get("gift_card_id", "AC96-001"))
	var inst := add_card_instance(cid, [], "%s纪念签绘" % String(npc["name_cn"]), "npc_memorial_" + npc_id)
	var upd := inst.duplicate(true)
	upd["is_slabbed"] = true
	upd["grade_key"] = "10.0"
	upd["blueprint_id"] = "SLAB-011" if ("SLAB-011" in unlocked_blueprints) else "SLAB-001"
	update_card_instance(upd)
	save_to_disk()
	return upd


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
	save_to_disk()
	state_changed.emit()
	return true


func complete_order(visitor: Dictionary, card_uid: String) -> bool:
	if bool(visitor.get("completed", false)):
		return false
	if not remove_card_instance(card_uid):
		return false
	var wall_b := get_display_wall_bonuses()
	var tip_mult := 1.0 + float(wall_b["tip_bonus_pct"]) / 100.0
	var payout := roundi(float(visitor.get("reward_gold", 0)) * tip_mult)
	gold += payout
	reputation += int(visitor.get("rep_reward", 20))
	var upd := visitor.duplicate(true)
	upd["completed"] = true
	upd["outcome"] = "已交付 +%s" % Valuation.format_gold(payout)
	update_visitor(upd)
	save_to_disk()
	return true


func advance_day() -> void:
	var notes: PackedStringArray = []
	var tdata := DataRegistry.get_shop_tier(shop_tier)

	var app_res := GachaDisplay.run_apprentice_daily_batch(
		shop_tier,
		int(tdata.get("apprentice_slots", 0)),
		int(tdata.get("expected_daily_net_profit", 2400))
	)
	if int(app_res["gold_earned"]) > 0:
		gold += int(app_res["gold_earned"])
		reputation += int(app_res["rep_earned"])
		notes.append("学徒代做 %d 单 +%s" % [int(app_res["orders_done"]), Valuation.format_gold(int(app_res["gold_earned"]))])

	if not museum_exhibit_uids.is_empty():
		var m_res := MuseumFestival.calculate_exhibition_income(
			museum_exhibit_uids, inventory_cards, DataRegistry.cards_by_id, get_active_festival(), shop_tier
		)
		gold += int(m_res["daily_ticket_income"])
		notes.append("博物馆门票 +%s" % Valuation.format_gold(int(m_res["daily_ticket_income"])))

	day += 1
	weekday = (weekday % 7) + 1
	if weekday == 1:
		_roll_market_events()
		notes.append("周一卡价行情已刷新！")
	_roll_daily_visitors()
	last_daily_summary = "  |  ".join(notes) if not notes.is_empty() else "新的一天已自动存档。"
	save_to_disk()
	state_changed.emit()


func _roll_market_events() -> void:
	var picked := MarketEngine.roll_weekly_events(DataRegistry.market_ticker_events, 2, _rng)
	active_market_events.clear()
	for ev in picked:
		active_market_events.append(ev)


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
		# Inject Zhou Ming's pencil-marked Ember Dragon into Junk Box once Day >= 2 story accepted!
		if String(v.get("type", "")) == "free_junk_box" and day >= 2 and completed_story_events.has("day2_zhouming") and not zhouming_quest_done and find_zhouming_pencil_card() == "":
			v["card_id"] = "AC96-002"
			v["true_defects"] = ["crease_shallow", "surface_grime"]
			v["special_tag"] = "zhouming_pencil_ming"
			v["subtitle"] = "箱底露出一张背面带铅笔字的老卡！"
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
		"skill_levels": skill_levels,
		"inventory_cards": inventory_cards,
		"pop_registry": pop_registry,
		"discovered_cards": discovered_cards,
		"discovered_fakes": discovered_fakes,
		"active_market_events": active_market_events,
		"stardust_pity_count": stardust_pity_count,
		"display_wall_uids": display_wall_uids,
		"museum_exhibit_uids": museum_exhibit_uids,
		"npc_affinity": npc_affinity,
		"completed_story_events": completed_story_events,
		"claimed_achievements": claimed_achievements,
		"claimed_npc_gifts": claimed_npc_gifts,
		"zhouming_quest_done": zhouming_quest_done,
		"no_ad_pass_active": no_ad_pass_active,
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
	stardust_tickets = int(p.get("stardust_tickets", 4))
	craft_points = int(p.get("craft_points", 2))
	control_mode = String(p.get("control_mode", "rhythm"))
	audio_offset_ms = int(p.get("audio_offset_ms", 0))
	unlocked_tools.assign(p.get("unlocked_tools", ["loupe_40x", "raking_light"]))
	unlocked_blueprints.assign(p.get("unlocked_blueprints", ["SLAB-001", "SLAB-002", "SLAB-003"]))
	owned_upgrades.assign(p.get("owned_upgrades", []))
	locked_blueprint_id = String(p.get("locked_blueprint_id", ""))
	var loaded_skills: Dictionary = p.get("skill_levels", {})
	skill_levels = {
		"steady_hand": int(loaded_skills.get("steady_hand", 0)),
		"rhythm_flow": int(loaded_skills.get("rhythm_flow", 0)),
		"eagle_eye": int(loaded_skills.get("eagle_eye", 0)),
		"auction_intel": int(loaded_skills.get("auction_intel", 0)),
	}
	inventory_cards.clear()
	for entry in p.get("inventory_cards", []):
		inventory_cards.append(entry)
	pop_registry = p.get("pop_registry", {})
	discovered_cards = p.get("discovered_cards", {})
	discovered_fakes = p.get("discovered_fakes", {})
	active_market_events.clear()
	for entry in p.get("active_market_events", []):
		active_market_events.append(entry)
	if active_market_events.is_empty():
		_roll_market_events()
	stardust_pity_count = int(p.get("stardust_pity_count", 0))
	display_wall_uids.assign(p.get("display_wall_uids", []))
	museum_exhibit_uids.assign(p.get("museum_exhibit_uids", []))
	npc_affinity = p.get("npc_affinity", {})
	completed_story_events = p.get("completed_story_events", {})
	claimed_achievements = p.get("claimed_achievements", {})
	claimed_npc_gifts = p.get("claimed_npc_gifts", {})
	zhouming_quest_done = bool(p.get("zhouming_quest_done", false))
	no_ad_pass_active = bool(p.get("no_ad_pass_active", false))
	_next_uid = int(p.get("next_uid", 1))
	_roll_daily_visitors()
	state_changed.emit()
	return true
