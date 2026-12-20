-- TapTap制造 (Lua 5.4) Stardust Blueprint Pool, Display Wall Synergy & Apprentice Batch Engine
-- 1:1 parity with godot_client/core/gacha_display.gd

local GachaDisplay = { PITY_LIMIT = 120 }

local function in_list(val, list)
    for _, x in ipairs(list or {}) do if x == val then return true end end
    return false
end

function GachaDisplay.roll_blueprint(legacy_blueprints, owned_ids, pity_count)
    if not legacy_blueprints or #legacy_blueprints == 0 then
        return { ok = false, blueprint_id = "", is_new = false, is_pity = false, new_pity = pity_count, refund_gold = 0 }
    end
    local next_pity = (pity_count or 0) + 1
    local is_pity = next_pity >= GachaDisplay.PITY_LIMIT
    if is_pity or (math.random() < 0.08) then
        local unowned = {}
        for _, b in ipairs(legacy_blueprints) do
            if not in_list(b.blueprint_id, owned_ids) then unowned[#unowned + 1] = b end
        end
        local pool = (#unowned > 0) and unowned or legacy_blueprints
        local chosen = pool[math.random(1, #pool)]
        local is_new = not in_list(chosen.blueprint_id, owned_ids)
        return {
            ok = true,
            tier = "legacy_gacha",
            blueprint_id = chosen.blueprint_id,
            name_cn = chosen.name_cn,
            signature_hint = chosen.signature_obtain_hint or "",
            is_new = is_new,
            is_pity = is_pity,
            new_pity = 0,
            refund_gold = is_new and 0 or 5000,
        }
    end
    return {
        ok = true,
        tier = "material",
        blueprint_id = "",
        name_cn = "防静电金箔耗材礼袋",
        is_new = false,
        is_pity = false,
        new_pity = next_pity,
        refund_gold = 650,
    }
end

function GachaDisplay.compute_display_wall_bonuses(wall_uids, inventory_cards, cards_by_id)
    local counts = { ember = 0, tide = 0, verdant = 0, astral = 0 }
    local bl10, total = 0, 0
    for _, uid in ipairs(wall_uids or {}) do
        for _, inst in ipairs(inventory_cards or {}) do
            if inst.uid == uid then
                total = total + 1
                local c = cards_by_id[inst.card_id] or {}
                if counts[c.faction] ~= nil then counts[c.faction] = counts[c.faction] + 1 end
                if inst.grade_key == "BL-10" then bl10 = bl10 + 1 end
                break
            end
        end
    end
    local best_fac, best_cnt = "", 0
    for fac, cnt in pairs(counts) do
        if cnt > best_cnt then best_fac = fac; best_cnt = cnt end
    end
    local tip_pct = math.min(total * 4 + bl10 * 12 + ((best_cnt >= 3) and 18 or 0), 120)
    return {
        slab_count = total,
        black_label_count = bl10,
        synergy_faction = (best_cnt >= 3) and best_fac or "",
        synergy_active = best_cnt >= 3,
        tip_bonus_pct = tip_pct,
    }
end

function GachaDisplay.run_apprentice_daily_batch(shop_tier, apprentice_slots, expected_daily_profit)
    if (apprentice_slots or 0) <= 0 then
        return { orders_done = 0, gold_earned = 0, rep_earned = 0 }
    end
    return {
        orders_done = apprentice_slots * 2,
        gold_earned = math.floor(expected_daily_profit * 0.14 * apprentice_slots + 0.5),
        rep_earned = apprentice_slots * (4 + shop_tier),
    }
end

return GachaDisplay
