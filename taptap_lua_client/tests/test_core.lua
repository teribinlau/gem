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
print("=== ALL LUA 5.4 PHASE 1 TESTS PASSED ===")
