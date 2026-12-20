-- Executable Lua 5.4 Parity Test Suite for TapTap制造 Core
-- Run via: lua5.4 tests/test_core.lua (from taptap_lua_client/)

package.path = "./?.lua;./?/init.lua;" .. package.path

local DataLoader = require("scripts.data_loader")
local Valuation = require("scripts.core.valuation")
local GradingEngine = require("scripts.core.grading_engine")
local PackWeigher = require("scripts.core.pack_weigher")

print("=== Pixel Slab Shop (TapTap制造 Lua 5.4 Parity Test Suite) ===")

local db = DataLoader.load_all("data")
assert(#db.cards == 30, "Expected 30 cards")
assert(#db.defects == 17, "Expected 17 defects")
assert(#db.blueprints == 12, "Expected 12 blueprints")
assert(#db.shop_tiers == 5, "Expected 5 shop tiers")
print("[PASS] Lua DataLoader parsed all 4 shared JSON files cleanly")

-- 1. Valuation parity with Godot 4.3 & Python simulation
local dragon = db.cards_by_id["AC96-002"]
local molten = db.blueprints_by_id["SLAB-002"]
local v_g7 = Valuation.calculate_value(dragon, db.rarities, db.grade_multipliers, db.pop_multipliers, "7.0", nil, 99)
assert(v_g7.final_value == 4900, "AC96-002 G7.0 mismatch: " .. tostring(v_g7.final_value))

local v_bl10 = Valuation.calculate_value(dragon, db.rarities, db.grade_multipliers, db.pop_multipliers, "BL-10", molten, 1)
assert(v_bl10.final_value == 456435, "AC96-002 BL-10 POP 1 mismatch: " .. tostring(v_bl10.final_value))

local grail = db.cards_by_id["ACG-030"]
local grail_bp = db.blueprints_by_id["SLAB-012"]
local v_grail = Valuation.calculate_value(grail, db.rarities, db.grade_multipliers, db.pop_multipliers, "BL-10", grail_bp, 1)
assert(v_grail.final_value == 4252500000, "ACG-030 BL-10 POP 1 mismatch: " .. tostring(v_grail.final_value))
print("[PASS] Valuation parity exact with Godot 4.3 (4,900 -> 456,435 -> 4,252,500,000)")

-- 2. Dynamic order scaling check
local tier5 = db:get_shop_tier(5)
local misprint = db.cards_by_id["ACG-027"]
local mkt = Valuation.calculate_value(misprint, db.rarities, db.grade_multipliers, db.pop_multipliers, "9.5", nil, 99)
local order_reward = Valuation.calculate_order_reward(mkt.final_value, tier5)
assert(order_reward == 69264000, "Tier 5 order reward mismatch: " .. tostring(order_reward))
print("[PASS] Dynamic order scaling exact (Tier 5 reward = 69,264,000)")

-- 3. GradingEngine parity check
local inked = GradingEngine.apply_restoration_and_grade({"inked_edge"}, {"edge_burnish"}, db.defects_by_id, 1.05, "rhythm", 0, 0, 0.99)
assert(inked.grade_key == "Altered", "Inked card must grade Altered")

local bl10 = GradingEngine.apply_restoration_and_grade({"surface_grime"}, {"dust_deacidify"}, db.defects_by_id, 1.05, "rhythm", 0, 0, 0.99)
assert(bl10.grade_key == "BL-10", "Clean rhythm restore must reach BL-10, got " .. tostring(bl10.grade_key))

local slider = GradingEngine.apply_restoration_and_grade({"crease_shallow"}, {"humidity_press"}, db.defects_by_id, 1.0, "slider", 25.0, 0, 0.99)
assert(slider.grade_key == "9.0" or slider.grade_key == "9.5", "Slider mode crease restore failed: " .. tostring(slider.grade_key))
print("[PASS] GradingEngine parity exact (Altered, BL-10 Rhythm, Slider 9.0/9.5)")

-- 4. PackWeigher statistical parity
math.randomseed(1996)
local pack_cfg = db.sealed_packs[1]
local h_sum, h_n, l_sum, l_n = 0, 0, 0, 0
for _ = 1, 2000 do
    local p = PackWeigher.generate_sealed_pack(pack_cfg, false)
    if p.is_heavy then h_sum = h_sum + p.measured_weight_g; h_n = h_n + 1
    else l_sum = l_sum + p.measured_weight_g; l_n = l_n + 1 end
end
local h_avg, l_avg = h_sum / h_n, l_sum / l_n
assert(math.abs(h_avg - 21.02) < 0.05, "Heavy mean drift: " .. tostring(h_avg))
assert(math.abs(l_avg - 20.65) < 0.05, "Light mean drift: " .. tostring(l_avg))
print(string.format("[PASS] PackWeigher verified (2000 packs: light=%.2fg, heavy=%.2fg)", l_avg, h_avg))

-- 5. Phase 2: AppraisalEngine & Order Match parity
local AppraisalEngine = require("scripts.core.appraisal_engine")
local CraftSession = require("scripts.core.craft_session")

local det_uv = AppraisalEngine.check_tool_detects("uv_365nm", "inked_edge", db.defects_by_id)
assert(det_uv.detected == true, "UV 365nm must detect inked_edge")
local det_loupe = AppraisalEngine.check_tool_detects("loupe_40x", "no_black_core", db.defects_by_id)
assert(det_loupe.detected == false, "Loupe 40x should not detect no_black_core")

local offer = {
    current_price = 2200,
    floor_price = 990,
    patience = 5,
    true_defects = { "inked_edge", "edge_whitening" },
    spotted_defects = {},
}
local spot = AppraisalEngine.evaluate_spot(offer, "inked_edge", db.defects_by_id)
assert(spot.ok == true and spot.new_price == 770 and spot.is_tampered == true, "Spot inked_edge discount mismatch")
local wrong = AppraisalEngine.evaluate_spot(spot.offer, "reprint_spoof", db.defects_by_id)
assert(wrong.ok == false and wrong.offer.patience == 4, "Wrong accusation patience drop mismatch")

local order = { card_id = "AC96-005", min_grade = 8.5 }
assert(AppraisalEngine.check_order_match(order, {}).status == "missing", "Empty vault must return missing")
assert(AppraisalEngine.check_order_match(order, {{ uid = "C1", card_id = "AC96-005", is_slabbed = false, grade_key = "8.5" }}).status == "needs_repair", "Raw card must return needs_repair")
assert(AppraisalEngine.check_order_match(order, {{ uid = "C1", card_id = "AC96-005", is_slabbed = true, grade_key = "9.0" }}).status == "ready", "Slabbed 9.0 must return ready")
print("[PASS] AppraisalEngine parity exact (UV detect, 「识破！」 2200->770, order match badges)")

-- 6. Phase 2: Dual-mode CraftSession parity
local r_res = CraftSession.build_craft_result({ 1.0, 1.0, 1.0, 1.0, 1.0, 1.0 }, 0, "rhythm")
assert(r_res.rank_label == "EX" and r_res.quality_score >= 1.02, "EX rhythm craft result mismatch")
local s_res = CraftSession.build_craft_result({ 0.92, 0.92, 0.92, 0.70, 0.92, 0.92 }, 0, "slider")
assert(s_res.quality_score <= 0.92, "Slider mode must cap at 0.92")
print("[PASS] CraftSession dual-mode parity exact (Rhythm EX >= 1.02, Slider <= 0.92)")

-- 7. Phase 3 & Phase 4 parity tests + scripts.main boot
local MarketEngine = require("scripts.core.market_engine")
local AuctionEngine = require("scripts.core.auction_engine")
local GachaDisplay = require("scripts.core.gacha_display")
local MuseumFestival = require("scripts.core.museum_festival")
local MainApp = require("scripts.main")

assert(#db.story_events == 10, "Expected 10 Day 1-7 story events in Lua DataLoader")
local mk = MarketEngine.roll_weekly_events(db.market_ticker_events, 2)
assert(#mk == 2 and mk[1].event_id ~= mk[2].event_id, "Weekly market events must be distinct")

local lot = AuctionEngine.create_lot("LOT-T", "Test Grail", "ACG-027", "9.5", 10000, "grail", false)
local res_lot = AuctionEngine.auto_resolve_to_hammer(lot, 500000)
assert(res_lot.state == "SOLD" and res_lot.is_player_high == true, "Proxy auction win failed")

local legacy = {}
for _, b in ipairs(db.blueprints) do
    if b.tier == "legacy_gacha" then legacy[#legacy + 1] = b end
end
local pity_hit = GachaDisplay.roll_blueprint(legacy, { "SLAB-001" }, 119)
assert(pity_hit.tier == "legacy_gacha" and pity_hit.is_pity == true and pity_hit.new_pity == 0, "120-pull pity failed")

local inv = {
    { uid = "U1", card_id = "AC96-001", grade_key = "9.0" },
    { uid = "U2", card_id = "AC96-002", grade_key = "BL-10" },
    { uid = "U3", card_id = "AC99-009", grade_key = "9.5" },
}
local wb = GachaDisplay.compute_display_wall_bonuses({ "U1", "U2", "U3" }, inv, db.cards_by_id)
assert(wb.synergy_active == true and wb.synergy_faction == "ember" and wb.tip_bonus_pct == 42, "Display wall synergy mismatch")

local app_batch = GachaDisplay.run_apprentice_daily_batch(3, 1, 160000)
assert(app_batch.orders_done == 2 and app_batch.gold_earned == 22400, "Apprentice batch mismatch")

local fest1 = MuseumFestival.get_active_festival(5)
assert(fest1.id == "spring_genesis", "Day 5 festival mismatch")
local m_inc = MuseumFestival.calculate_exhibition_income({ "U2" }, inv, db.cards_by_id, fest1, 5)
assert(m_inc.daily_ticket_income > 0, "Museum ticket income must be > 0")

local booted = MainApp.init("data")
assert(booted.state.day == 1 and #booted.state.active_market_events == 2, "MainApp.init failed")

-- 8. Polish + v1.2.0: GameController, UrhoXSlabController & SaveManager v3 round-trip
local ctrl = booted.controller
assert(ctrl:upgrade_skill("steady_hand") == true and ctrl.state.skill_levels.steady_hand == 1, "Skill upgrade failed")
ctrl.state.gold = 500000
assert(ctrl:buy_blueprint("SLAB-004") == true, "Blueprint buy failed")
local c_ref = ctrl:add_card_instance("AC96-001", { "surface_grime" }, "测试", "")
assert(ctrl:master_refine_card(c_ref.uid).grade_key == "10.0", "Refiner 10.0 failed")
assert(ctrl:master_refine_card(c_ref.uid).grade_key == "BL-10", "Refiner BL-10 failed")
assert(ctrl:claim_achievement("ach_bl10_first") == true, "BL-10 achievement claim failed")
local zm = ctrl:add_card_instance("AC96-001", { "surface_grime" }, "旧货箱", "zhouming_pencil_ming")
assert(ctrl:deliver_zhouming_quest(zm.uid) == true and ctrl.state.zhouming_quest_done == true, "Zhou Ming quest failed")
local gift = ctrl:claim_npc_memorial_card("zhouming")
assert(gift ~= nil and gift.special_tag == "npc_memorial_zhouming", "NPC memorial card failed")

local u = booted.slab_controller:configure_card(db.cards_by_id["ACG-030"], db.blueprints_by_id["SLAB-012"], "BL-10")
assert(u.cHoloMode == 6 and u.cHoloStrength > 1.1 and u.cPaletteSteps == 8.0, "UrhoXSlabController uniform mapping failed")
booted.slab_controller:on_touch_drag(20, -12)
local p, y = booted.slab_controller:update(0.1)
assert(p ~= 0 and y ~= 0, "UrhoXSlabController tilt physics failed")

local encoded = ctrl:export_save()
local ok, err = ctrl:import_save(encoded)
assert(ok and err == nil and ctrl.state.save_version == 3 and ctrl.state.zhouming_quest_done == true, "SaveManager round-trip mismatch")
print("[PASS] Phase 3 & 4 + GameController + UrhoXSlabController + Save v3 exact")
print("=== ALL LUA 5.4 v1.2.0 TESTS PASSED ===")
