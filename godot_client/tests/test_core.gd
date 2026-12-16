extends SceneTree
## Headless Godot 4.3 automated verification suite for Phase 1.
## Run via: godot4 --headless --path godot_client --script res://tests/test_core.gd

const DataRegistryScript := preload("res://autoload/data_registry.gd")
const ValuationClass := preload("res://core/valuation.gd")
const GradingEngineClass := preload("res://core/grading_engine.gd")
const PackWeigherClass := preload("res://core/pack_weigher.gd")
const SlabRigScene := preload("res://scenes/slab_rig.tscn")


func _init() -> void:
	print("=== Pixel Slab Shop (Godot 4.3 Headless Test Suite) ===")
	var reg := DataRegistryScript.new()
	assert(reg.load_all(), "Failed to load shared JSON data")
	assert(reg.cards.size() == 30, "Expected 30 cards")
	assert(reg.defects.size() == 17, "Expected 17 defects")
	assert(reg.blueprints.size() == 12, "Expected 12 blueprints")
	assert(reg.shop_tiers.size() == 5, "Expected 5 shop tiers")
	print("[PASS] DataRegistry loaded 30 cards, 17 defects, 12 blueprints, 5 tiers")

	# 1. Valuation parity assertions (matching Python simulation exact values)
	var dragon: Dictionary = reg.get_card("AC96-002")
	var molten_bp: Dictionary = reg.get_blueprint("SLAB-002")
	var v_g7 := ValuationClass.calculate_value(dragon, reg.rarities, reg.grade_multipliers, reg.pop_multipliers, "7.0", {}, 99)
	assert(int(v_g7["final_value"]) == 4900, "AC96-002 G7.0 should be 4900, got %s" % str(v_g7["final_value"]))

	var v_bl10_pop1 := ValuationClass.calculate_value(dragon, reg.rarities, reg.grade_multipliers, reg.pop_multipliers, "BL-10", molten_bp, 1)
	assert(int(v_bl10_pop1["final_value"]) == 456435, "AC96-002 BL-10 POP 1 should be 456435, got %s" % str(v_bl10_pop1["final_value"]))

	var grail: Dictionary = reg.get_card("ACG-030")
	var grail_bp: Dictionary = reg.get_blueprint("SLAB-012")
	var v_grail := ValuationClass.calculate_value(grail, reg.rarities, reg.grade_multipliers, reg.pop_multipliers, "BL-10", grail_bp, 1)
	# 25000 * 25 * 60 * 45 * 1.8 * 1.4 = 4,252,500,000
	assert(int(v_grail["final_value"]) == 4252500000, "ACG-030 BL-10 POP1 + SLAB-012 resonance mismatch: %s" % str(v_grail["final_value"]))
	print("[PASS] Valuation parity checks exact across Tier 1 -> Grail (4,900 -> 4,252,500,000)")

	# 2. Dynamic order scaling check (Tier 1 & Tier 5)
	var tier5: Dictionary = reg.get_shop_tier(5)
	var misprint: Dictionary = reg.get_card("ACG-027")
	var mkt_val := ValuationClass.calculate_value(misprint, reg.rarities, reg.grade_multipliers, reg.pop_multipliers, "9.5", {}, 99)
	var order_reward := ValuationClass.calculate_order_reward(int(mkt_val["final_value"]), tier5)
	assert(order_reward == 69264000, "Tier 5 dynamic order reward should be 69,264,000, got %d" % order_reward)
	print("[PASS] Dynamic order scaling verified (Tier 5 reward = %s)" % ValuationClass.format_gold(order_reward))

	# 3. Grading engine: crease restoration vs inked Altered trap
	var inked_res := GradingEngineClass.apply_restoration_and_grade(
		["inked_edge"], ["edge_burnish"], reg.defects_by_id, 1.05, "rhythm", 0.0, 0, 0.99
	)
	assert(String(inked_res["grade_key"]) == "Altered", "Inked card must be graded Altered")

	var restored_res := GradingEngineClass.apply_restoration_and_grade(
		["surface_grime"], ["dust_deacidify"], reg.defects_by_id, 1.05, "rhythm", 0.0, 0, 0.99
	)
	assert(String(restored_res["grade_key"]) == "BL-10", "Cleanly restored grime-only card in Rhythm EX must reach BL-10, got %s" % str(restored_res))

	var slider_res := GradingEngineClass.apply_restoration_and_grade(
		["crease_shallow"], ["humidity_press"], reg.defects_by_id, 1.0, "slider", 25.0, 0, 0.99
	)
	assert(String(slider_res["grade_key"]) == "9.0" or String(slider_res["grade_key"]) == "9.5", "Slider mode should safely restore shallow crease to 9.0/9.5, got %s" % str(slider_res))
	print("[PASS] GradingEngine verified (Altered trap, BL-10 Rhythm mastery, Slider recovery)")

	# 4. Pack weigher statistical check (2000 samples)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1996
	var pack_cfg: Dictionary = reg.sealed_packs[0]
	var heavy_w_sum := 0.0
	var heavy_n := 0
	var light_w_sum := 0.0
	var light_n := 0
	for _i in range(2000):
		var p := PackWeigherClass.generate_sealed_pack(pack_cfg, rng)
		if bool(p["is_heavy"]):
			heavy_w_sum += float(p["measured_weight_g"])
			heavy_n += 1
		else:
			light_w_sum += float(p["measured_weight_g"])
			light_n += 1
	var heavy_avg := heavy_w_sum / float(heavy_n)
	var light_avg := light_w_sum / float(light_n)
	assert(absf(heavy_avg - 21.02) < 0.05, "Heavy pack mean drift: %.3f" % heavy_avg)
	assert(absf(light_avg - 20.65) < 0.05, "Light pack mean drift: %.3f" % light_avg)
	print("[PASS] PackWeigher verified (2000 packs: light=%.2fg, heavy=%.2fg)" % [light_avg, heavy_avg])

	# 5. Scene instantiation & 4-form SlabRig smoke check
	var rig: SlabRig = SlabRigScene.instantiate()
	rig._build_rig()
	for cid in ["AC96-002", "AC03-015", "AC24-026", "ACG-029"]:
		rig.configure_card(reg.get_card(cid), molten_bp, "BL-10")
	rig.set_condition(0.5, 0.5, 0.5, 0.8)
	rig.free()
	reg.free()
	print("[PASS] SlabRig 3D scene & all 4 physical slab forms instantiated cleanly")
	print("=== ALL GODOT 4.3 PHASE 1 TESTS PASSED ===")
	quit(0)
