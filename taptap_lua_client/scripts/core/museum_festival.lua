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

MuseumFestival.ACHIEVEMENTS = {
    { id = "ach_first_spot", title = "火眼金睛 · 铜", desc = "识破 1 类假卡或补边陷阱", req_type = "fakes", req_val = 1, stardust = 2, craft_pts = 1 },
    { id = "ach_collector_5", title = "初窥门径 · 铜", desc = "图鉴收录 5 种原创卡牌", req_type = "codex", req_val = 5, stardust = 2, craft_pts = 1 },
    { id = "ach_collector_15", title = "镇店图鉴师 · 银", desc = "图鉴收录 15 种原创卡牌", req_type = "codex", req_val = 15, stardust = 5, craft_pts = 2 },
    { id = "ach_bl10_first", title = "黑金传说 · 金", desc = "亲手封出首张 BL-10 黑金满十", req_type = "bl10", req_val = 1, stardust = 8, craft_pts = 2 },
    { id = "ach_millionaire", title = "百万掌柜 · 银", desc = "持有金币突破 100 万", req_type = "gold", req_val = 1000000, stardust = 6, craft_pts = 2 },
    { id = "ach_tier3", title = "专业工坊 · 银", desc = "店铺升至 3 档解锁学徒", req_type = "tier", req_val = 3, stardust = 4, craft_pts = 2 },
    { id = "ach_fakes_3", title = "打假先锋 · 金", desc = "集齐 3 类假卡黑名单档案", req_type = "fakes", req_val = 3, stardust = 6, craft_pts = 2 },
    { id = "ach_tier5", title = "秘境馆长 · 金", desc = "店铺升至 5 档殿堂博物馆", req_type = "tier", req_val = 5, stardust = 12, craft_pts = 4 },
}

function MuseumFestival.get_active_festival(day)
    local cycle_day = ((day - 1) % 60) + 1
    for _, f in ipairs(MuseumFestival.FESTIVALS) do
        if cycle_day >= f.start_day and cycle_day <= f.end_day then return f end
    end
    return MuseumFestival.FESTIVALS[1]
end

function MuseumFestival.check_achievement_progress(ach, stats)
    local rtype = ach.req_type or ""
    local rval = ach.req_val or 1
    if rtype == "fakes" then return (stats.fakes_count or 0) >= rval
    elseif rtype == "codex" then return (stats.codex_count or 0) >= rval
    elseif rtype == "bl10" then return (stats.bl10_count or 0) >= rval
    elseif rtype == "gold" then return (stats.gold or 0) >= rval
    elseif rtype == "tier" then return (stats.shop_tier or 1) >= rval
    end
    return false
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
