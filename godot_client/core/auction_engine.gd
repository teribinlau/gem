class_name AuctionEngine
extends RefCounted
## Fast-forwardable Auction Hall Finite State Machine & AI Bidding Simulator.
## Addresses Pixel Gem Shop's "slow, tedious auction" complaint with 1x/2x/4x speed,
## proxy bid limit auto-resolve, and instant skip-to-hammer!
## Mirrors taptap_lua_client/scripts/core/auction_engine.lua 1:1.


static func create_lot(
	lot_id: String,
	title: String,
	card_id: String,
	grade_key: String,
	start_price: int,
	lot_type: String,
	rng: RandomNumberGenerator,
	is_player_consignment: bool = false
) -> Dictionary:
	var ai_ceil_mult := rng.randf_range(1.25, 2.35) if is_player_consignment else rng.randf_range(1.18, 1.95)
	var step := maxi(roundi(float(start_price) * 0.08 / 10.0) * 10, 50)
	return {
		"lot_id": lot_id,
		"title": title,
		"card_id": card_id,
		"grade_key": grade_key,
		"lot_type": lot_type, # "sealed_case" | "grail" | "vintage_slab" | "consignment"
		"start_price": start_price,
		"current_bid": start_price,
		"bid_step": step,
		"highest_bidder": "起拍价",
		"is_player_high": false,
		"is_player_consignment": is_player_consignment,
		"ai_ceiling": maxi(roundi(float(start_price) * ai_ceil_mult), start_price + step * 2),
		"state": "BID_ROUND", # BID_ROUND -> GOING_ONCE -> GOING_TWICE -> SOLD
		"round_ticks": 0,
		"last_log": "拍品登场！起拍价 %d" % start_price,
	}


static func place_player_bid(lot: Dictionary, custom_bid: int = -1) -> Dictionary:
	var upd := lot.duplicate(true)
	if String(upd.get("state", "")) == "SOLD":
		return { "ok": false, "lot": upd, "reason": "already_sold" }
	var min_bid := int(upd["current_bid"]) + int(upd["bid_step"])
	var bid: int = maxi(custom_bid, min_bid) if custom_bid > 0 else min_bid
	upd["current_bid"] = bid
	upd["highest_bidder"] = "玩家店铺"
	upd["is_player_high"] = true
	upd["state"] = "BID_ROUND"
	upd["round_ticks"] = 0
	upd["last_log"] = "你举牌出价 %d！" % bid
	return { "ok": true, "lot": upd, "bid": bid }


static func advance_tick(lot: Dictionary, ai_names: Array = ["苏白代理", "海湾藏家", "京城财阀", "神秘富商"]) -> Dictionary:
	var upd := lot.duplicate(true)
	if String(upd.get("state", "")) == "SOLD":
		return upd

	var cur := int(upd["current_bid"])
	var step := int(upd["bid_step"])
	var ceil_p := int(upd["ai_ceiling"])
	var is_p_high := bool(upd["is_player_high"])

	# AI counters if player isn't already above AI ceiling (or if this is player consignment!)
	var should_ai_bid := (not bool(upd["is_player_consignment"])) and ((cur + step) <= ceil_p) and (is_p_high or int(upd["round_ticks"]) == 0)
	if bool(upd["is_player_consignment"]) and (cur + step) <= ceil_p:
		should_ai_bid = true

	if should_ai_bid:
		var next_bid := cur + step
		var ai_name := String(ai_names[int(upd["round_ticks"]) % ai_names.size()])
		upd["current_bid"] = next_bid
		upd["highest_bidder"] = ai_name
		upd["is_player_high"] = false
		upd["state"] = "BID_ROUND"
		upd["round_ticks"] = int(upd["round_ticks"]) + 1
		upd["last_log"] = "%s 跟进加价至 %d！" % [ai_name, next_bid]
		return upd

	# No AI counter -> advance hammer state
	match String(upd["state"]):
		"BID_ROUND":
			upd["state"] = "GOING_ONCE"
			upd["last_log"] = "第一次！当前 %d（%s）" % [cur, String(upd["highest_bidder"])]
		"GOING_ONCE":
			upd["state"] = "GOING_TWICE"
			upd["last_log"] = "第二次！即将落槌！"
		"GOING_TWICE":
			upd["state"] = "SOLD"
			upd["last_log"] = "成交落槌！%s 以 %d 拿下拍品！" % [String(upd["highest_bidder"]), cur]
	return upd


static func auto_resolve_to_hammer(lot: Dictionary, player_max_bid: int = 0) -> Dictionary:
	var upd := lot.duplicate(true)
	var safety := 0
	while String(upd["state"]) != "SOLD" and safety < 80:
		safety += 1
		if not bool(upd["is_player_consignment"]) and not bool(upd["is_player_high"]) and player_max_bid > 0:
			var next_p := int(upd["current_bid"]) + int(upd["bid_step"])
			if next_p <= player_max_bid:
				upd = place_player_bid(upd, next_p)["lot"]
				continue
		upd = advance_tick(upd)
	return upd
