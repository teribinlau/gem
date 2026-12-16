-- TapTap制造 (Lua 5.4) Pure-Function Card Valuation & Dynamic Order Engine
-- 1:1 mathematical parity with godot_client/core/valuation.gd

local Valuation = {}

local function roundi(x)
    return math.floor(x + 0.5)
end

function Valuation.get_resonance_multiplier(card, blueprint)
    if not blueprint then return 1.0 end
    local tag = blueprint.resonance_tag or "any"
    local bonus = blueprint.resonance_bonus or 1.0
    if tag == "any" then return 1.0 end
    if tag == card.faction or tag == card.slab_form or tag == card.rarity then
        return bonus
    end
    local era_str = tag:match("^era_(%d+)$")
    if era_str and tonumber(era_str) == card.era then
        return bonus
    end
    return 1.0
end

function Valuation.get_pop_multiplier(pop_count, pop_table)
    if pop_count <= 1 then return pop_table.pop_1 or 1.80 end
    if pop_count <= 5 then return pop_table.pop_2_to_5 or 1.35 end
    if pop_count <= 20 then return pop_table.pop_6_to_20 or 1.15 end
    return pop_table.pop_gt_20 or 1.00
end

function Valuation.get_market_multiplier(card, active_events)
    local mult = 1.0
    for _, ev in ipairs(active_events or {}) do
        if ev.filter_key and card[ev.filter_key] == ev.filter_val then
            mult = mult * (ev.mult or 1.0)
        end
    end
    return mult
end

function Valuation.calculate_value(card, rarities, grade_multipliers, pop_multipliers, grade_key, blueprint, pop_count, active_market_events)
    pop_count = pop_count or 99
    local base_val = card.base_value or 0
    local edition_m = card.edition_mult or 1.0
    local rarity_entry = rarities[card.rarity or "C"] or {}
    local craft_m = rarity_entry.craft_mult or 1.0
    local grade_m = grade_multipliers[grade_key] or 1.0
    local pop_m = (grade_key == "10.0" or grade_key == "BL-10") and Valuation.get_pop_multiplier(pop_count, pop_multipliers) or 1.0
    local market_m = Valuation.get_market_multiplier(card, active_market_events)
    local resonance_m = (grade_key ~= "Altered") and Valuation.get_resonance_multiplier(card, blueprint) or 1.0

    local final_value = roundi(base_val * edition_m * craft_m * grade_m * pop_m * market_m * resonance_m)
    return {
        final_value = final_value,
        raw_g7_value = roundi(base_val * edition_m * craft_m),
        edition_mult = edition_m,
        craft_mult = craft_m,
        grade_mult = grade_m,
        pop_mult = pop_m,
        market_mult = market_m,
        resonance_mult = resonance_m,
    }
end

function Valuation.calculate_order_reward(market_value, shop_tier_data)
    local premium = (shop_tier_data and shop_tier_data.order_premium_mult) or 1.25
    return roundi(market_value * premium)
end

return Valuation
