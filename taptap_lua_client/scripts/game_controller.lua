-- TapTap制造 (UrhoX + Lua 5.4) Full Stateful GameController (v1.2.0)
-- 1:1 behavioral & economic parity with godot_client/autoload/game_state.gd.

local Valuation = require("scripts.core.valuation")
local GradingEngine = require("scripts.core.grading_engine")
local MarketEngine = require("scripts.core.market_engine")
local GachaDisplay = require("scripts.core.gacha_display")
local MuseumFestival = require("scripts.core.museum_festival")
local SaveManager = require("scripts.save_manager")

local GameController = {}
GameController.__index = GameController

local SKILL_MAX_LEVEL = 5

local function array_contains(arr, val)
    for _, v in ipairs(arr) do
        if v == val then return true end
    end
    return false
end

local function array_remove(arr, val)
    for i = #arr, 1, -1 do
        if arr[i] == val then
            table.remove(arr, i)
            return true
        end
    end
    return false
end

function GameController.new(db, initial_state)
    local self = setmetatable({}, GameController)
    self.db = db
    self.state = initial_state or SaveManager.default_state()
    if #self.state.inventory_cards == 0 and self.state.day == 1 and self.state.next_uid == 1 then
        self:add_card_instance("AC96-005", { "surface_grime" }, "初始收藏", "")
    end
    if not self.state.active_market_events or #self.state.active_market_events == 0 then
        self.state.active_market_events = MarketEngine.roll_weekly_events(db.market_ticker_events, 2)
    end
    return self
end

function GameController:add_card_instance(card_id, defects, origin, special_tag)
    local defs = defects or {}
    local raw = GradingEngine.compute_raw_subgrades(defs, self.db.defects_by_id)
    local min_s = math.min(raw.CTR, raw.CRN, raw.EDG, raw.SRF)
    local avg_s = (raw.CTR + raw.CRN + raw.EDG + raw.SRF) / 4.0
    local snapped = math.floor(math.min(avg_s, min_s + 0.5) * 2.0 + 0.5) / 2.0
    snapped = math.max(6.0, math.min(10.0, snapped))
    local g_key = raw.is_tampered and "Altered" or string.format("%.1f", snapped)

    local uid = string.format("CARD-%04d", self.state.next_uid)
    self.state.next_uid = self.state.next_uid + 1
    local inst = {
        uid = uid,
        card_id = card_id,
        defects = defs,
        subgrades = { CTR = raw.CTR, CRN = raw.CRN, EDG = raw.EDG, SRF = raw.SRF },
        grade_key = g_key,
        is_slabbed = false,
        blueprint_id = "SLAB-001",
        pop_count = 99,
        is_pop1 = false,
        origin = origin or "收卡",
        special_tag = special_tag or "",
        acquired_day = self.state.day,
    }
    table.insert(self.state.inventory_cards, inst)
    self.state.discovered_cards[card_id] = true
    return inst
end

function GameController:get_card(uid)
    for _, inst in ipairs(self.state.inventory_cards) do
        if inst.uid == uid then return inst end
    end
    return nil
end

function GameController:remove_card(uid)
    array_remove(self.state.display_wall_uids, uid)
    array_remove(self.state.museum_exhibit_uids, uid)
    for i = #self.state.inventory_cards, 1, -1 do
        if self.state.inventory_cards[i].uid == uid then
            table.remove(self.state.inventory_cards, i)
            return true
        end
    end
    return false
end

function GameController:register_pop(card_id, grade_key)
    local key = card_id .. "|" .. grade_key
    local count = (self.state.pop_registry[key] or 0) + 1
    self.state.pop_registry[key] = count
    return count
end

function GameController:get_card_valuation(inst)
    local card = self.db.cards_by_id[inst.card_id]
    if not card then return 0 end
    local bp = self.db.blueprints_by_id[inst.blueprint_id or "SLAB-001"]
    local res = Valuation.calculate_value(
        card,
        self.db.rarities,
        self.db.grade_multipliers,
        self.db.pop_multipliers,
        inst.grade_key or "7.0",
        bp,
        inst.pop_count or 99,
        self.state.active_market_events
    )
    return res.final_value
end

function GameController:upgrade_skill(skill_id)
    local cur = self.state.skill_levels[skill_id]
    if cur == nil or self.state.craft_points <= 0 or cur >= SKILL_MAX_LEVEL then
        return false
    end
    self.state.craft_points = self.state.craft_points - 1
    self.state.skill_levels[skill_id] = cur + 1
    return true
end

function GameController:buy_tool(tool_id)
    if array_contains(self.state.unlocked_tools, tool_id) then return false end
    local t = self.db.tools[tool_id]
    if not t or self.state.gold < (t.cost or 0) then return false end
    self.state.gold = self.state.gold - (t.cost or 0)
    table.insert(self.state.unlocked_tools, tool_id)
    return true
end

function GameController:buy_blueprint(blueprint_id)
    if array_contains(self.state.unlocked_blueprints, blueprint_id) then return false end
    local bp = self.db.blueprints_by_id[blueprint_id]
    if not bp or not bp.cost or self.state.gold < bp.cost then return false end
    self.state.gold = self.state.gold - bp.cost
    table.insert(self.state.unlocked_blueprints, blueprint_id)
    return true
end

function GameController:get_master_refine_cost(inst)
    local base = math.max(self:get_card_valuation(inst), 2400)
    return math.max(math.floor(base * 0.35 + 0.5), 1200)
end

function GameController:master_refine_card(uid)
    local inst = self:get_card(uid)
    if not inst then return { ok = false, reason = "not_found" } end
    if inst.grade_key == "Altered" then return { ok = false, reason = "altered_cannot_refine" } end
    if inst.grade_key == "BL-10" then return { ok = false, reason = "already_max" } end
    local fee = self:get_master_refine_cost(inst)
    if self.state.gold < fee then return { ok = false, reason = "no_gold", cost = fee } end

    self.state.gold = self.state.gold - fee
    local target = (inst.grade_key == "10.0") and "BL-10" or "10.0"
    local pop_c = self:register_pop(inst.card_id, target)
    inst.defects = {}
    inst.is_slabbed = true
    inst.grade_key = target
    inst.subgrades = { CTR = (target == "BL-10") and 10.0 or 9.5, CRN = 10.0, EDG = 10.0, SRF = 10.0 }
    inst.pop_count = pop_c
    inst.is_pop1 = (pop_c == 1)
    self.state.reputation = self.state.reputation + ((target == "BL-10") and 25 or 12)
    return { ok = true, grade_key = target, fee = fee, pop_count = pop_c, card = inst }
end

function GameController:get_next_story_event()
    for _, ev in ipairs(self.db.story_events) do
        if (ev.day or 1) <= self.state.day and not self.state.completed_story_events[ev.event_id] then
            return ev
        end
    end
    return nil
end

function GameController:apply_story_choice(ev, choice_idx)
    local choice = ev.choices[choice_idx or 1]
    if not choice then return false end
    self.state.completed_story_events[ev.event_id] = true
    if ev.npc_id and ev.npc_id ~= "" then
        self.state.npc_affinity[ev.npc_id] = (self.state.npc_affinity[ev.npc_id] or 0) + (choice.affinity or 0)
    end
    self.state.reputation = self.state.reputation + (choice.rep or 0)
    self.state.gold = math.max(0, self.state.gold + (choice.gold_delta or 0))
    self.state.stardust_tickets = self.state.stardust_tickets + (choice.stardust or 0)
    if choice.unlock_blueprint and choice.unlock_blueprint ~= "" and not array_contains(self.state.unlocked_blueprints, choice.unlock_blueprint) then
        table.insert(self.state.unlocked_blueprints, choice.unlock_blueprint)
    end
    return true
end

function GameController:deliver_zhouming_quest(uid)
    if self.state.zhouming_quest_done then return false end
    local inst = self:get_card(uid)
    if not inst or inst.special_tag ~= "zhouming_pencil_ming" then return false end
    self:remove_card(uid)
    self.state.zhouming_quest_done = true
    self.state.npc_affinity.zhouming = (self.state.npc_affinity.zhouming or 0) + 35
    self.state.gold = self.state.gold + 12000
    self.state.reputation = self.state.reputation + 50
    self.state.stardust_tickets = self.state.stardust_tickets + 3
    return true
end

function GameController:claim_npc_memorial_card(npc_id)
    if self.state.claimed_npc_gifts[npc_id] or (self.state.npc_affinity[npc_id] or 0) < 35 then
        return nil
    end
    local npc = self.db.npcs[npc_id]
    if not npc then return nil end
    self.state.claimed_npc_gifts[npc_id] = true
    local inst = self:add_card_instance(npc.gift_card_id or "AC96-001", {}, npc.name_cn .. "纪念签绘", "npc_memorial_" .. npc_id)
    inst.is_slabbed = true
    inst.grade_key = "10.0"
    inst.blueprint_id = array_contains(self.state.unlocked_blueprints, "SLAB-011") and "SLAB-011" or "SLAB-001"
    return inst
end

function GameController:get_achievement_stats()
    local bl10_c, fakes_c, codex_c = 0, 0, 0
    for _, inst in ipairs(self.state.inventory_cards) do
        if inst.grade_key == "BL-10" then bl10_c = bl10_c + 1 end
    end
    for k, v in pairs(self.state.pop_registry) do
        if k:sub(-6) == "|BL-10" then bl10_c = math.max(bl10_c, v) end
    end
    for _ in pairs(self.state.discovered_fakes) do fakes_c = fakes_c + 1 end
    for _ in pairs(self.state.discovered_cards) do codex_c = codex_c + 1 end
    return {
        fakes_count = fakes_c,
        codex_count = codex_c,
        bl10_count = bl10_c,
        gold = self.state.gold,
        shop_tier = self.state.shop_tier,
    }
end

function GameController:claim_achievement(ach_id)
    if self.state.claimed_achievements[ach_id] then return false end
    local stats = self:get_achievement_stats()
    for _, ach in ipairs(MuseumFestival.ACHIEVEMENTS) do
        if ach.id == ach_id then
            if MuseumFestival.check_achievement_progress(ach, stats) then
                self.state.claimed_achievements[ach_id] = true
                self.state.stardust_tickets = self.state.stardust_tickets + ach.stardust
                self.state.craft_points = self.state.craft_points + ach.craft_pts
                if ach_id == "ach_bl10_first" and not array_contains(self.state.unlocked_blueprints, "SLAB-012") then
                    table.insert(self.state.unlocked_blueprints, "SLAB-012")
                end
                return true
            end
            return false
        end
    end
    return false
end

function GameController:pull_stardust(count)
    local n = count or 1
    if self.state.stardust_tickets < n then return nil, "no_tickets" end
    self.state.stardust_tickets = self.state.stardust_tickets - n
    local pool = {}
    for _, b in ipairs(self.db.blueprints) do
        if b.tier == "legacy_gacha" then pool[#pool + 1] = b end
    end
    local results = {}
    for _ = 1, n do
        local r = GachaDisplay.roll_blueprint(pool, self.state.unlocked_blueprints, self.state.stardust_pity_count)
        self.state.stardust_pity_count = r.new_pity
        if r.tier == "legacy_gacha" and r.is_new then
            table.insert(self.state.unlocked_blueprints, r.blueprint_id)
        else
            self.state.gold = self.state.gold + (r.refund_gold or 0)
        end
        results[#results + 1] = r
    end
    return results, nil
end

function GameController:advance_day()
    local notes = {}
    local tdata = self.db:get_shop_tier(self.state.shop_tier)
    local app = GachaDisplay.run_apprentice_daily_batch(self.state.shop_tier, tdata.apprentice_slots or 0, tdata.expected_daily_net_profit or 2400)
    if app.gold_earned > 0 then
        self.state.gold = self.state.gold + app.gold_earned
        self.state.reputation = self.state.reputation + app.rep_earned
        notes[#notes + 1] = string.format("学徒代做 %d 单 +%d", app.orders_done, app.gold_earned)
    end
    if #self.state.museum_exhibit_uids > 0 then
        local fest = MuseumFestival.get_active_festival(self.state.day)
        local m_inc = MuseumFestival.calculate_exhibition_income(self.state.museum_exhibit_uids, self.state.inventory_cards, self.db.cards_by_id, fest, self.state.shop_tier)
        self.state.gold = self.state.gold + m_inc.daily_ticket_income
        notes[#notes + 1] = string.format("博物馆门票 +%d", m_inc.daily_ticket_income)
    end
    self.state.day = self.state.day + 1
    self.state.weekday = (self.state.weekday % 7) + 1
    if self.state.weekday == 1 then
        self.state.active_market_events = MarketEngine.roll_weekly_events(self.db.market_ticker_events, 2)
        notes[#notes + 1] = "周一卡价行情已刷新"
    end
    return notes
end

function GameController:export_save()
    return SaveManager.serialize(self.state)
end

function GameController:import_save(raw_json)
    local restored, err = SaveManager.deserialize(raw_json)
    if not restored then return false, err end
    self.state = restored
    return true, nil
end

return GameController
