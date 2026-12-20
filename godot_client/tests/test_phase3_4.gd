extends SceneTree
## Headless Godot 4.3 automated verification suite for Phase 3 & Phase 4.
## Tests: dialogues JSON (anti-AI-slop <=25 char ui_tip), MarketEngine,
## AuctionEngine fast-forward/hammer/consignment, GachaDisplay 120-pity,
## Display Wall synergy, Apprentice daily batch, MuseumFestival & Achievements.

const DataRegistryScript := preload("res://autoload/data_registry.gd")
const MarketEngineClass := preload("res://core/market_engine.gd")
const AuctionEngineClass := preload("res://core/auction_engine.gd")
const GachaDisplayClass := preload("res://core/gacha_display.gd")
const MuseumFestivalClass := preload("res://core/museum_festival.gd")


func _init() -> void:
	print("=== Pixel Slab Shop (Godot 4.3 Phase 3 + Phase 4 Headless Test Suite) ===")
	var reg := DataRegistryScript.new()
	assert(reg.load_all(), "Failed to load shared JSON data")
	assert(reg.story_events.size() == 10, "Expected 10 Day 1-7 story events")
	assert(reg.npcs.size() == 7, "Expected 7 NPCs")

	# Anti-AI-slop & UI tip <= 25 chars verification on runtime JSON
	var blacklist := ["稳了", "接住了", "命运的齿轮", "仿佛在诉说着", "嘴角勾起"]
	for ev in reg.story_events:
		var tip := String(ev.get("ui_tip", ""))
		assert(tip.length() <= 25, "UI tip too long (%d): %s" % [tip.length(), tip])
		for ln in ev.get("lines", []):
			var txt := String(ln.get("text", ""))
			for bad in blacklist:
				assert(txt.find(bad) == -1, "Banned AI phrase '%s' in %s" % [bad, txt])
	print("[PASS] Story JSON verified (10 Day 1-7 events, 7 NPCs, all tips <=25 chars, zero banned phrases)")

	# 1. MarketEngine weekly roll
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var mk := MarketEngineClass.roll_weekly_events(reg.market_ticker_events, 2, rng)
	assert(mk.size() == 2, "Expected 2 weekly market events")
	assert(String(mk[0]["event_id"]) != String(mk[1]["event_id"]), "Weekly market events must not duplicate")
	print("[PASS] MarketEngine weekly ticker verified")

	# 2. AuctionEngine fast-forward & hammer resolution
	var lot := AuctionEngineClass.create_lot("LOT-T", "Test Grail", "ACG-027", "9.5", 10000, "grail", rng, false)
	var resolved := AuctionEngineClass.auto_resolve_to_hammer(lot, 500000)
	assert(String(resolved["state"]) == "SOLD", "Auto resolve must terminate at SOLD")
	assert(bool(resolved["is_player_high"]), "High proxy cap should win auction")

	var consign := AuctionEngineClass.create_lot("CON-T", "Player Slab", "AC96-002", "BL-10", 50000, "consignment", rng, true)
	var c_done := AuctionEngineClass.auto_resolve_to_hammer(consign, 0)
	assert(String(c_done["state"]) == "SOLD" and int(c_done["current_bid"]) > 50000, "Consignment must attract AI bids above start price")
	print("[PASS] AuctionEngine state machine, proxy skip-to-hammer, and consignment verified")

	# 3. GachaDisplay 120-pull hard pity guarantee
	var legacy: Array = []
	for b in reg.blueprints:
		if String(b.get("tier", "")) == "legacy_gacha":
			legacy.append(b)
	var pity_hit := GachaDisplayClass.roll_blueprint(legacy, ["SLAB-001"], 119, rng)
	assert(String(pity_hit["tier"]) == "legacy_gacha" and bool(pity_hit["is_pity"]) and int(pity_hit["new_pity"]) == 0, "120th pull must guarantee legacy blueprint pity")
	print("[PASS] GachaDisplay 120-pull hard pity verified")

	# 4. Display wall synergy & Apprentice batch
	var inv := [
		{ "uid": "U1", "card_id": "AC96-001", "grade_key": "9.0" },
		{ "uid": "U2", "card_id": "AC96-002", "grade_key": "BL-10" },
		{ "uid": "U3", "card_id": "AC99-009", "grade_key": "9.5" },
	]
	var wb := GachaDisplayClass.compute_display_wall_bonuses(["U1", "U2", "U3"], inv, reg.cards_by_id)
	assert(bool(wb["synergy_active"]) and String(wb["synergy_faction"]) == "ember", "3 Ember cards must trigger ember synergy")
	assert(int(wb["tip_bonus_pct"]) == 42, "3 slabs(12) + 1 BL-10(12) + synergy(18) = 42%%, got %d" % int(wb["tip_bonus_pct"]))

	var app := GachaDisplayClass.run_apprentice_daily_batch(3, 1, 160000)
	assert(int(app["orders_done"]) == 2 and int(app["gold_earned"]) == 22400, "Tier 3 apprentice batch mismatch")
	print("[PASS] Display Wall synergy (+42% tip) & Apprentice automation verified")

	# 5. MuseumFestival & Achievements
	var fest1 := MuseumFestivalClass.get_active_festival(5)
	assert(String(fest1["id"]) == "spring_genesis", "Day 5 must be Spring Genesis")
	var fest6 := MuseumFestivalClass.get_active_festival(55)
	assert(String(fest6["id"]) == "newyear_grail", "Day 55 must be New Year Grail")
	var m_inc := MuseumFestivalClass.calculate_exhibition_income(["U2"], inv, reg.cards_by_id, fest1, 5)
	assert(int(m_inc["daily_ticket_income"]) > 0, "Exhibition ticket income must be > 0")
	print("[PASS] MuseumFestival 6-season cycle & ticket income verified")

	reg.free()
	print("=== ALL GODOT 4.3 PHASE 3 + PHASE 4 TESTS PASSED ===")
	quit(0)
