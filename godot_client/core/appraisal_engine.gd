class_name AppraisalEngine
extends RefCounted
## Pure-function TCG appraisal, tool inspection, 「识破！」 spotting, haggling,
## order matching, and daily visitor generation engine.
## Mirrors taptap_lua_client/scripts/core/appraisal_engine.lua 1:1.


static func check_tool_detects(tool_id: String, defect_id: String, defects_by_id: Dictionary) -> Dictionary:
	var d: Dictionary = defects_by_id.get(defect_id, {})
	if d.is_empty():
		return { "detected": false, "tip": "", "defect_name": "" }
	var detectors: Array = d.get("detected_by", [])
	var found := false
	for det in detectors:
		if String(det) == tool_id:
			found = true
			break
	return {
		"detected": found,
		"defect_id": defect_id,
		"defect_name": String(d.get("name_cn", defect_id)),
		"category": String(d.get("category", "")),
		"tip": String(d.get("knowledge_tip", "")) if found else "",
		"counterfeit_flag": bool(d.get("counterfeit_flag", false)),
	}


static func evaluate_spot(offer: Dictionary, defect_id: String, defects_by_id: Dictionary) -> Dictionary:
	var present: Array = offer.get("true_defects", [])
	var already_spotted: Array = offer.get("spotted_defects", [])
	if defect_id in already_spotted:
		return { "ok": false, "reason": "already_spotted", "offer": offer, "stamp_text": "" }

	if defect_id in present:
		var d: Dictionary = defects_by_id.get(defect_id, {})
		var discount := float(d.get("spot_haggle_discount", 0.15))
		var new_price := maxi(roundi(float(offer.get("current_price", 0)) * (1.0 - discount)), 10)
		var updated := offer.duplicate(true)
		var spotted: Array = updated.get("spotted_defects", [])
		spotted.append(defect_id)
		updated["spotted_defects"] = spotted
		updated["current_price"] = new_price
		updated["floor_price"] = mini(int(updated.get("floor_price", new_price)), maxi(roundi(float(new_price) * 0.78), 10))
		var is_fake := bool(d.get("counterfeit_flag", false))
		var is_tampered := String(d.get("category", "")) == "tampering"
		if is_fake:
			updated["known_fake"] = true
		if is_tampered:
			updated["known_tampered"] = true
		var stamp := "识破假货！" if is_fake else ("识破补边！" if is_tampered else "识破！")
		return {
			"ok": true,
			"reason": "spotted",
			"offer": updated,
			"discount_pct": roundi(discount * 100.0),
			"new_price": new_price,
			"is_fake": is_fake,
			"is_tampered": is_tampered,
			"stamp_text": stamp,
			"tip": String(d.get("knowledge_tip", "")),
		}

	# Wrong accusation costs 1 patience
	var failed := offer.duplicate(true)
	failed["patience"] = maxi(int(failed.get("patience", 1)) - 1, 0)
	return {
		"ok": false,
		"reason": "wrong_accusation",
		"offer": failed,
		"stamp_text": "看走眼了",
		"tip": "没找到这项破绽，卖家耐心 -1。",
	}


static func push_haggle(offer: Dictionary, cut_pct: float = 0.12) -> Dictionary:
	var updated := offer.duplicate(true)
	var patience := int(updated.get("patience", 0))
	if patience <= 0:
		return { "ok": false, "reason": "no_patience", "offer": updated }
	var cur := int(updated.get("current_price", 100))
	var floor_p := int(updated.get("floor_price", 50))
	var proposed := roundi(float(cur) * (1.0 - cut_pct))
	updated["patience"] = patience - 1
	if proposed >= floor_p:
		updated["current_price"] = maxi(proposed, floor_p)
		return { "ok": true, "reason": "accepted", "offer": updated, "new_price": int(updated["current_price"]) }
	else:
		# Seller refuses to go below floor, meets halfway at best
		var counter := maxi(roundi(float(cur + floor_p) * 0.5), floor_p)
		updated["current_price"] = counter
		return { "ok": false, "reason": "counter_offer", "offer": updated, "new_price": counter }


static func check_order_match(order: Dictionary, inventory_cards: Array) -> Dictionary:
	var req_card_id := String(order.get("card_id", ""))
	var req_grade := float(order.get("min_grade", 8.0))
	var best_ready_uid := ""
	var best_repair_uid := ""

	for inst in inventory_cards:
		if String(inst.get("card_id", "")) != req_card_id:
			continue
		var is_slabbed := bool(inst.get("is_slabbed", false))
		var g_key := String(inst.get("grade_key", "7.0"))
		if is_slabbed and g_key != "Altered":
			var g_num := 10.0 if (g_key == "BL-10" or g_key == "10.0") else float(g_key)
			if g_num >= req_grade:
				best_ready_uid = String(inst.get("uid", ""))
				break
		if best_repair_uid == "" and g_key != "Altered":
			best_repair_uid = String(inst.get("uid", ""))

	if best_ready_uid != "":
		return { "status": "ready", "label": "库存可交付", "color_hex": "#3BB273", "card_uid": best_ready_uid }
	if best_repair_uid != "":
		return { "status": "needs_repair", "label": "有裸卡待修评", "color_hex": "#F2C14E", "card_uid": best_repair_uid }
	return { "status": "missing", "label": "暂无货", "color_hex": "#7D8597", "card_uid": "" }


static func pick_claim_for_defect(defect_id: String, rng: RandomNumberGenerator) -> String:
	match defect_id:
		"inked_edge":
			return "四边干净得跟刚拆包一样，没一点白边。"
		"reprint_spoof":
			return "绝对正宗 1996 创世初版，老货保真！"
		"off_center":
			return "居中刀刀精准，送评保底拿 10 分。"
		"crease_shallow":
			return "平平整整，连一丝压痕都没有。"
		"print_line":
			return "镜面闪膜无暇，出厂完美品相。"
		"surface_grime":
			return "卡套密封存了二十年，亮得反光。"
		"no_black_core", "blurry_rosette", "wrong_weight_plastic":
			return "专柜原装老闪，保证如假包换。"
		"resealed_pack_origin":
			return "三包全都没动过封口，正经库存。"
		_:
			var pool := [
				"品相你自己看，绝对值这个价。",
				"老玩家手里收的，错不了。",
			]
			return pool[rng.randi_range(0, pool.size() - 1)]


static func generate_daily_visitors(
	day: int,
	shop_tier: int,
	cards: Array,
	rarities: Dictionary,
	grade_multipliers: Dictionary,
	sealed_packs: Array,
	shop_tier_data: Dictionary,
	rng: RandomNumberGenerator
) -> Array:
	var visitors: Array = []
	var pool: Array = []
	for c in cards:
		if int(c.get("unlock_shop_tier", 1)) <= shop_tier and String(c.get("rarity", "")) != "GRAIL":
			pool.append(c)
	if pool.is_empty():
		pool = cards.duplicate()

	# Helper to grab a card dict safely
	var pick_card := func() -> Dictionary:
		return pool[rng.randi_range(0, pool.size() - 1)]

	# 1. Raw Seller #1 (Day 1 guarantees classic AC96-004 inked edge encounter matching Day 1 script!)
	var seller1_card: Dictionary = pick_card.call()
	var seller1_defects: Array = []
	var seller1_name := "林薇 · 二手卡贩"
	var seller1_ask := 0
	if day == 1:
		for c in cards:
			if String(c.get("card_id", "")) == "AC96-004":
				seller1_card = c
				break
		seller1_defects = ["inked_edge", "edge_whitening"]
		seller1_ask = 2200
	else:
		var cand_d: Array = seller1_card.get("common_defects", ["surface_grime"])
		seller1_defects.append(String(cand_d[rng.randi_range(0, cand_d.size() - 1)]))
		if rng.randf() < 0.55 and cand_d.size() > 1:
			var d2 := String(cand_d[rng.randi_range(0, cand_d.size() - 1)])
			if d2 not in seller1_defects:
				seller1_defects.append(d2)
		var base_v := float(seller1_card["base_value"]) * float(seller1_card["edition_mult"]) * float(rarities[String(seller1_card["rarity"])]["craft_mult"])
		seller1_ask = maxi(roundi(base_v * rng.randf_range(0.85, 1.35)), 120)
		seller1_name = ["林薇 · 二手卡贩", "赵哥 · 跑单商", "小周 · 怀旧卖家"][rng.randi_range(0, 2)]

	visitors.append({
		"visitor_id": "v_%d_1" % day,
		"type": "seller_raw",
		"title": seller1_name,
		"subtitle": "带了 %s 来报价" % String(seller1_card["name_cn"]),
		"card_id": String(seller1_card["card_id"]),
		"true_defects": seller1_defects,
		"spotted_defects": [],
		"claim_text": pick_claim_for_defect(String(seller1_defects[0]), rng),
		"ask_price": seller1_ask,
		"current_price": seller1_ask,
		"floor_price": maxi(roundi(float(seller1_ask) * 0.45), 50),
		"patience": 5,
		"known_fake": false,
		"known_tampered": false,
		"completed": false,
		"outcome": "",
	})

	# 2. Repair / Commission Customer (Day 1 = 小栗's dusty AC96-001!)
	var comm_card: Dictionary = pick_card.call()
	var comm_defects: Array = []
	var comm_name := "小栗 · 镇上学生"
	var comm_claim := "我爸抽屉里的《小火炭》糊了灰，想擦干净送给住院的哥哥。"
	var comm_price := 38
	if day == 1:
		for c in cards:
			if String(c.get("card_id", "")) == "AC96-001":
				comm_card = c
				break
		comm_defects = ["surface_grime"]
	else:
		comm_name = ["陈老爷子 · 退休画师", "阿凯 · 地区牌手", "小栗 · 镇上学生"][rng.randi_range(0, 2)]
		var cd: Array = comm_card.get("common_defects", ["surface_grime"])
		comm_defects = [String(cd[0])]
		if rng.randf() < 0.6:
			comm_defects.append("crease_shallow")
		var bv := float(comm_card["base_value"]) * float(comm_card["edition_mult"]) * float(rarities[String(comm_card["rarity"])]["craft_mult"])
		comm_price = maxi(roundi(bv * rng.randf_range(0.55, 0.85)), 90)
		comm_claim = "这张老卡放家里受潮了，你帮我压平修好，或者直接收走也行。"

	visitors.append({
		"visitor_id": "v_%d_2" % day,
		"type": "seller_raw",
		"title": comm_name,
		"subtitle": "寻修/转让 %s" % String(comm_card["name_cn"]),
		"card_id": String(comm_card["card_id"]),
		"true_defects": comm_defects,
		"spotted_defects": [],
		"claim_text": comm_claim,
		"ask_price": comm_price,
		"current_price": comm_price,
		"floor_price": maxi(roundi(float(comm_price) * 0.65), 30),
		"patience": 5,
		"known_fake": false,
		"known_tampered": false,
		"completed": false,
		"outcome": "",
	})

	# 3. Sealed Vintage Pack Merchant (3 packs: 1 resealed/light/heavy mix!)
	var pack_cfg: Dictionary = sealed_packs[0]
	for sp in sealed_packs:
		if int(sp.get("unlock_tier", 1)) <= shop_tier and int(sp.get("cards_per_pack", 5)) <= 5:
			pack_cfg = sp
	visitors.append({
		"visitor_id": "v_%d_3" % day,
		"type": "pack_merchant",
		"title": "老吴 · 古董包行商",
		"subtitle": "带来 3 包 %s" % String(pack_cfg["name_cn"]),
		"pack_id": String(pack_cfg["pack_id"]),
		"claim_text": "三包全都没动过封口，自己挑一包吧！",
		"completed": false,
		"outcome": "",
	})

	# 4. Dynamic Collector Order (always matches tier economy scaling!)
	var order_card: Dictionary = pick_card.call()
	if day == 1:
		for c in cards:
			if String(c.get("card_id", "")) == "AC96-005":
				order_card = c
				break
	var min_g := 8.5 if shop_tier <= 2 else 9.0
	var g_key := "%.1f" % min_g
	var mkt := Valuation.calculate_value(order_card, rarities, grade_multipliers, {}, g_key)
	var reward := Valuation.calculate_order_reward(int(mkt["final_value"]), shop_tier_data)
	visitors.append({
		"visitor_id": "v_%d_4" % day,
		"type": "collector_order",
		"title": "阿凯 · 赛事委托单",
		"subtitle": "求购 %s（≥ %.1f 分）" % [String(order_card["name_cn"]), min_g],
		"card_id": String(order_card["card_id"]),
		"min_grade": min_g,
		"reward_gold": reward,
		"rep_reward": 20 + shop_tier * 10,
		"completed": false,
		"outcome": "",
	})

	# 5. Counterfeit / High-Risk Seller (teaches loupe / black core / scale!)
	var fake_card: Dictionary = pick_card.call()
	var fake_def: String = ["blurry_rosette", "no_black_core", "wrong_weight_plastic"][rng.randi_range(0, 2)]
	var fbv := float(fake_card["base_value"]) * float(fake_card["edition_mult"]) * float(rarities[String(fake_card["rarity"])]["craft_mult"])
	var f_ask := maxi(roundi(fbv * rng.randf_range(0.70, 1.05)), 400)
	visitors.append({
		"visitor_id": "v_%d_5" % day,
		"type": "seller_raw",
		"title": "神秘蒙面客",
		"subtitle": "低价甩卖 %s" % String(fake_card["name_cn"]),
		"card_id": String(fake_card["card_id"]),
		"true_defects": [fake_def],
		"spotted_defects": [],
		"claim_text": pick_claim_for_defect(fake_def, rng),
		"ask_price": f_ask,
		"current_price": f_ask,
		"floor_price": maxi(roundi(float(f_ask) * 0.6), 100),
		"patience": 4,
		"known_fake": false,
		"known_tampered": false,
		"completed": false,
		"outcome": "",
	})

	# 6. Daily Free Junk Box (lucky vintage pull!)
	var lucky_card: Dictionary = pick_card.call()
	visitors.append({
		"visitor_id": "v_%d_6" % day,
		"type": "free_junk_box",
		"title": "每日免费 · 旧货捐献箱",
		"subtitle": "每天免费翻淘 1 张随机老卡",
		"card_id": String(lucky_card["card_id"]),
		"true_defects": ["surface_grime", "light_warp"],
		"completed": false,
		"outcome": "",
	})

	return visitors
