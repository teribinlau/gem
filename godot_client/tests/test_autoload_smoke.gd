extends Node
## Permanent CI Live Autoload + 13-Scene Boot Smoke Test (v1.2.0).
## Run headless via: godot4 --headless --path godot_client res://tests/test_autoload_smoke.tscn --quit-after 20

func _ready() -> void:
	print("=== Pixel Slab Shop v1.2.0 Permanent Live Autoload + 13-Scene Smoke Test ===")
	GameState.new_game()

	# 1. Skill Tree
	assert(GameState.craft_points == 2, "Expected 2 starting craft points")
	assert(GameState.upgrade_skill("steady_hand"), "upgrade steady_hand failed")
	assert(GameState.upgrade_skill("eagle_eye"), "upgrade eagle_eye failed")
	var bonuses := GameState.get_furniture_bonuses()
	assert(is_equal_approx(float(bonuses["rhythm_gold_line_pct"]), 6.0), "steady_hand bonus mismatch")
	assert(is_equal_approx(float(bonuses["eagle_eye_radius_bonus"]), 0.035), "eagle_eye radius bonus mismatch")
	print("[PASS] Craft Skill Tree upgrades & tactile bonuses verified")

	# 2. Blueprint shop purchase + Day 7 story SLAB-010 unlock
	GameState.gold = 500000
	assert(GameState.buy_blueprint("SLAB-004"), "buy_blueprint SLAB-004 failed")
	assert("SLAB-004" in GameState.unlocked_blueprints, "SLAB-004 not unlocked")
	var ev7: Dictionary = {}
	for ev in DataRegistry.story_events:
		if String(ev.get("event_id", "")) == "day7_chen_museum":
			ev7 = ev
			break
	assert(not ev7.is_empty(), "Missing Day 7 Chen museum story event")
	GameState.apply_story_choice(ev7, ev7["choices"][0])
	assert("SLAB-010" in GameState.unlocked_blueprints, "Day 7 story must unlock SLAB-010")
	print("[PASS] Blueprint shop purchase (SLAB-004) & Day 7 story unlock (SLAB-010) verified")

	# 3. Master Refiner (Raw -> 10.0 -> BL-10) + BL-10 achievement -> SLAB-012
	var test_card := GameState.add_card_instance("AC96-001", ["surface_grime"], "测试")
	assert(String(GameState.master_refine_card(String(test_card["uid"])).get("grade_key", "")) == "10.0", "Refiner 10.0 failed")
	assert(String(GameState.master_refine_card(String(test_card["uid"])).get("grade_key", "")) == "BL-10", "Refiner BL-10 failed")
	assert(GameState.get_unclaimed_achievement_count() >= 1, "Expected unclaimed achievement")
	assert(GameState.claim_achievement("ach_bl10_first"), "claim_achievement failed")
	assert("SLAB-012" in GameState.unlocked_blueprints, "SLAB-012 auto-unlock failed")
	print("[PASS] Master Refiner & BL-10 achievement SLAB-012 unlock verified")

	# 4. Zhou Ming side-quest & NPC memorial autograph slab
	var zm_card := GameState.add_card_instance("AC96-001", ["surface_grime"], "周明旧盒", "zhouming_pencil_ming")
	assert(GameState.deliver_zhouming_quest(GameState.find_zhouming_pencil_card()), "deliver_zhouming_quest failed")
	var gift := GameState.claim_npc_memorial_card("zhouming")
	assert(not gift.is_empty() and String(gift.get("special_tag", "")) == "npc_memorial_zhouming", "NPC memorial failed")
	print("[PASS] Zhou Ming side-quest & NPC memorial autograph slab verified")

	# 5. Save v3 Disk Round-Trip
	assert(GameState.save_to_disk(), "save_to_disk failed")
	var saved_gold := GameState.gold
	GameState.gold = 1
	GameState.zhouming_quest_done = false
	assert(GameState.load_from_disk(), "load_from_disk failed")
	assert(GameState.gold == saved_gold and GameState.zhouming_quest_done, "Save v3 round-trip mismatch")
	print("[PASS] Save v3 disk round-trip verified")

	# 6. AudioSynth 9 procedural channels
	AudioSynth.play_spot_stamp()
	AudioSynth.play_beat_tick(true)
	AudioSynth.play_hit_perfect()
	AudioSynth.play_hit_miss()
	AudioSynth.play_reveal_flip(3)
	AudioSynth.play_tear_zip()
	AudioSynth.play_bl10_fanfare()
	AudioSynth.play_hammer_sold()
	print("[PASS] AudioSynth procedural channels verified")

	# 7. Instantiate and run _ready() on ALL 13 scenes with live Autoloads
	if not GameState.daily_visitors.is_empty():
		GameState.active_visitor_id = String(GameState.daily_visitors[0]["visitor_id"])
	if not GameState.inventory_cards.is_empty():
		GameState.active_card_uid = String(GameState.inventory_cards[0]["uid"])
	GameState.active_story_event_id = "day4_akai"
	GameState.last_grading_report = {
		"card_uid": GameState.active_card_uid,
		"grade_key": "BL-10",
		"is_black_label": true,
		"subgrades": {"CTR": 10.0, "CRN": 10.0, "EDG": 10.0, "SRF": 10.0},
		"pop_count": 1,
		"is_pop1": true,
		"valuation": 456435,
		"craft_rank": "EX",
	}

	var scenes := [
		"res://scenes/main_hub.tscn",
		"res://scenes/appraisal_counter.tscn",
		"res://scenes/pack_rip_scene.tscn",
		"res://scenes/craft_workshop.tscn",
		"res://scenes/grading_reveal.tscn",
		"res://scenes/vault_view.tscn",
		"res://scenes/showcase_demo.tscn",
		"res://scenes/slab_rig.tscn",
		"res://scenes/auction_hall.tscn",
		"res://scenes/stardust_gacha.tscn",
		"res://scenes/collection_wall.tscn",
		"res://scenes/dialogue_overlay.tscn",
		"res://scenes/museum_hall.tscn",
	]
	for p in scenes:
		var ps: PackedScene = load(p)
		assert(ps != null, "Failed to load: " + p)
		var inst := ps.instantiate()
		assert(inst != null, "Failed to instantiate: " + p)
		add_child(inst)
		inst.queue_free()
	print("[PASS] All %d Godot scenes booted cleanly with live Autoloads" % scenes.size())

	if FileAccess.file_exists(GameState.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))

	print("=== ALL PERMANENT AUTOLOAD & 13-SCENE CI SMOKE TESTS PASSED ===")
	get_tree().quit(0)
