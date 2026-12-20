class_name MuseumFestival
extends RefCounted
## Endgame 2F Museum Exhibition Planner, 6 Seasonal Festivals & Achievement Engine.
## Mirrors taptap_lua_client/scripts/core/museum_festival.lua 1:1.

const FESTIVALS := [
	{ "id": "spring_genesis", "name_cn": "春季创世初版展", "season_days": [1, 10], "bonus_faction": "verdant", "bonus_era": 1, "visitor_mult": 1.30, "desc": "1996 创世老卡与翡翠系展品人气 +30%" },
	{ "id": "summer_beach", "name_cn": "夏季海滨卡节", "season_days": [11, 20], "bonus_faction": "tide", "bonus_era": 3, "visitor_mult": 1.35, "desc": "潮汐秘术与 2003 深海密约展品人气 +35%" },
	{ "id": "autumn_worlds", "name_cn": "秋季世锦赛周", "season_days": [21, 30], "bonus_faction": "ember", "bonus_era": 2, "visitor_mult": 1.40, "desc": "炎狱龙裔与赛事奖杯卡人气 +40%" },
	{ "id": "halloween_alt", "name_cn": "万圣暗黑异画夜", "season_days": [31, 40], "bonus_faction": "astral", "bonus_era": 4, "visitor_mult": 1.45, "desc": "虚空圣器与全图异画展品人气 +45%" },
	{ "id": "winter_box", "name_cn": "冬季典藏礼盒季", "season_days": [41, 50], "bonus_faction": "ember", "bonus_era": 5, "visitor_mult": 1.50, "desc": "24K 金边秘藏与密封礼盒热度 +50%" },
	{ "id": "newyear_grail", "name_cn": "跨年孤品盛典", "season_days": [51, 60], "bonus_faction": "astral", "bonus_era": 6, "visitor_mult": 1.60, "desc": "传世孤品与 2024 万象终章展品人气 +60%" },
]

const ACHIEVEMENTS := [
	{ "id": "ach_first_spot", "title": "火眼金睛 · 铜", "desc": "识破 1 类假卡或补边陷阱", "req_type": "fakes", "req_val": 1, "stardust": 2, "craft_pts": 1 },
	{ "id": "ach_collector_5", "title": "初窥门径 · 铜", "desc": "图鉴收录 5 种原创卡牌", "req_type": "codex", "req_val": 5, "stardust": 2, "craft_pts": 1 },
	{ "id": "ach_collector_15", "title": "镇店图鉴师 · 银", "desc": "图鉴收录 15 种原创卡牌", "req_type": "codex", "req_val": 15, "stardust": 5, "craft_pts": 2 },
	{ "id": "ach_bl10_first", "title": "黑金传说 · 金", "desc": "亲手封出首张 BL-10 黑金满十", "req_type": "bl10", "req_val": 1, "stardust": 8, "craft_pts": 2 },
	{ "id": "ach_millionaire", "title": "百万掌柜 · 银", "desc": "持有金币突破 100 万", "req_type": "gold", "req_val": 1000000, "stardust": 6, "craft_pts": 2 },
	{ "id": "ach_tier3", "title": "专业工坊 · 银", "desc": "店铺升至 3 档解锁学徒", "req_type": "tier", "req_val": 3, "stardust": 4, "craft_pts": 2 },
	{ "id": "ach_fakes_3", "title": "打假先锋 · 金", "desc": "集齐 3 类假卡黑名单档案", "req_type": "fakes", "req_val": 3, "stardust": 6, "craft_pts": 2 },
	{ "id": "ach_tier5", "title": "秘境馆长 · 金", "desc": "店铺升至 5 档殿堂博物馆", "req_type": "tier", "req_val": 5, "stardust": 12, "craft_pts": 4 },
]


static func get_active_festival(day: int) -> Dictionary:
	var cycle_day := ((day - 1) % 60) + 1
	for f in FESTIVALS:
		var range_arr: Array = f["season_days"]
		if cycle_day >= int(range_arr[0]) and cycle_day <= int(range_arr[1]):
			return f
	return FESTIVALS[0]


static func check_achievement_progress(ach: Dictionary, stats: Dictionary) -> bool:
	var rtype := String(ach.get("req_type", ""))
	var rval := int(ach.get("req_val", 1))
	match rtype:
		"fakes": return int(stats.get("fakes_count", 0)) >= rval
		"codex": return int(stats.get("codex_count", 0)) >= rval
		"bl10": return int(stats.get("bl10_count", 0)) >= rval
		"gold": return int(stats.get("gold", 0)) >= rval
		"tier": return int(stats.get("shop_tier", 1)) >= rval
	return false


static func calculate_exhibition_income(exhibit_uids: Array, inventory_cards: Array, cards_by_id: Dictionary, festival: Dictionary, shop_tier: int) -> Dictionary:
	var score := 0
	var bonus_fac := String(festival.get("bonus_faction", ""))
	var bonus_era := int(festival.get("bonus_era", 0))
	for uid in exhibit_uids:
		for inst in inventory_cards:
			if String(inst.get("uid", "")) == String(uid):
				var c: Dictionary = cards_by_id.get(String(inst.get("card_id", "")), {})
				var g_key := String(inst.get("grade_key", "7.0"))
				var pts := 100
				if g_key == "BL-10": pts = 450
				elif g_key == "10.0": pts = 260
				elif String(c.get("rarity", "")) == "GRAIL": pts = 600
				if String(c.get("faction", "")) == bonus_fac or int(c.get("era", 0)) == bonus_era:
					pts = roundi(float(pts) * float(festival.get("visitor_mult", 1.3)))
				score += pts
				break
	var ticket_income := roundi(float(score) * float(maxi(shop_tier, 1)) * 2.5)
	return { "exhibition_score": score, "daily_ticket_income": ticket_income }
