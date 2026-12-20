-- TapTap制造 (Lua 5.4) Museum Seasonal Festivals & Achievements Engine
-- 1:1 parity with godot_client/core/museum_festival.gd

local MuseumFestival = {}

MuseumFestival.FESTIVALS = {
    { id = "spring_genesis", name_cn = "春季创世初版展", start_day = 1, end_day = 10, bonus_faction = "verdant", bonus_era = 1, visitor_mult = 1.30 },
    { id = "summer_beach", name_cn = "夏季海滨卡节", start_day = 11, end_day = 20, bonus_faction = "tide", bonus_era = 3, visitor_mult = 1.35 },
    { id = "autumn_worlds", name_cn = "秋季世锦赛周", start_day = 21, end_day = 30, bonus_faction = "ember", bonus_era = 2, visitor_mult = 1.40 },
    { id = "halloween_alt", name_cn = "万圣暗黑异画夜", start_day = 31, end_day = 40, bonus_faction = "astral", bonus_era = 4, visitor_mult = 1.45 },
    { id = "winter_box", name_cn = "冬季典藏礼盒季", start_day = 41, end_day = 50, bonus_faction = "ember", bonus_era = 5, visitor_mult = 1.50 },
    { id = "newyear_grail", name_cn = "跨年孤品盛典", start_day = 51, end_day = 60, bonus_faction = "astral", bonus_era = 6, visitor_mult = 1.60 },
}

function MuseumFestival.get_active_festival(day)
    local cycle_day = ((day - 1) % 60) + 1
    for _, f in ipairs(MuseumFestival.FESTIVALS) do
        if cycle_day >= f.start_day and cycle_day <= f.end_day then return f end
    end
    return MuseumFestival.FESTIVALS[1]
end

function MuseumFestival.calculate_exhibition_income(exhibit_uids, inventory_cards, cards_by_id, festival, shop_tier)
    local score = 0
    for _, uid in ipairs(exhibit_uids or {}) do
        for _, inst in ipairs(inventory_cards or {}) do
            if inst.uid == uid then
                local c = cards_by_id[inst.card_id] or {}
                local pts = 100
                if inst.grade_key == "BL-10" then pts = 450
                elseif inst.grade_key == "10.0" then pts = 260
                elseif c.rarity == "GRAIL" then pts = 600 end
                if c.faction == festival.bonus_faction or c.era == festival.bonus_era then
                    pts = math.floor(pts * festival.visitor_mult + 0.5)
                end
                score = score + pts
                break
            end
        end
    end
    return {
        exhibition_score = score,
        daily_ticket_income = math.floor(score * math.max(shop_tier, 1) * 2.5 + 0.5),
    }
end

return MuseumFestival
