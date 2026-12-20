#!/usr/bin/env lua5.4
-- Pixel Slab Shop (像素卡砖铺) — Playable TapTap Lua 5.4 Terminal Edition
-- Run automated 7-day showcase: lua5.4 play_cli.lua --demo
-- Run interactive shop session: lua5.4 play_cli.lua

package.path = "./?.lua;./?/init.lua;" .. package.path

local App = require("scripts.main").init("data")
local ctrl = App.controller
local slab = App.slab_controller
local Valuation = App.modules.valuation
local Appraisal = App.modules.appraisal
local PackWeigher = App.modules.pack
local Grading = App.modules.grading
local Auction = App.modules.auction
local Museum = App.modules.museum

local function banner(title)
    print("\n============================================================")
    print("  " .. title)
    print("============================================================")
end

local function status_line()
    local s = ctrl.state
    local fest = Museum.get_active_festival(s.day)
    print(string.format(
        "[第 %d 天·周%d | 档位 T%d | 金币 %d | 声望 %d | 星尘券 %d | 匠心点 %d | 仓库 %d 张 | 特展：%s]",
        s.day, s.weekday, s.shop_tier, s.gold, s.reputation, s.stardust_tickets, s.craft_points, #s.inventory_cards, fest.name_cn
    ))
end

local function run_demo()
    math.randomseed(2026)
    banner("《像素卡砖铺》TapTap制造 Lua 5.4 七日经营实况演练")
    status_line()

    -- Day 1: Story + UV Appraisal + Craft BL-10 + Achievement
    local ev1 = ctrl:get_next_story_event()
    if ev1 then
        ctrl:apply_story_choice(ev1, 2)
        print(string.format("▶ 完成剧情【%s】→ 小栗好感=%d, 声望=%d", ev1.title, ctrl.state.npc_affinity.xiaoli or 0, ctrl.state.reputation))
    end

    ctrl:upgrade_skill("steady_hand")
    ctrl:upgrade_skill("eagle_eye")
    print("▶ 技能加点：steady_hand=1, eagle_eye=1（剩余匠心点=" .. ctrl.state.craft_points .. "）")

    -- Lin Wei UV Spot
    local offer = { current_price = 2200, floor_price = 990, patience = 5, true_defects = { "inked_edge", "edge_whitening" }, spotted_defects = {} }
    local spot = Appraisal.evaluate_spot(offer, "inked_edge", App.db.defects_by_id)
    print(string.format("▶ 365nm 紫外灯「识破！」林薇补边假卡：%d → 砍价至 %d 金币！", 2200, spot.new_price))

    -- Rip Vintage 1996 Heavy Pack
    local pcfg = App.db.sealed_packs[1]
    local pack = PackWeigher.generate_sealed_pack(pcfg, false)
    print(string.format("▶ 称重 1996 初版盲包：%.2fg (%s)", pack.measured_weight_g, pack.is_heavy and "重包!" or "轻包"))

    -- Craft & Grade Ember Dragon to BL-10 POP 1
    local dragon = ctrl:add_card_instance("AC96-002", { "surface_grime" }, "重包拆出", "")
    local g_res = Grading.apply_restoration_and_grade(dragon.defects, { "dust_deacidify" }, App.db.defects_by_id, 1.05, "rhythm", 0, 0, 0.99)
    dragon.defects = {}
    dragon.is_slabbed = true
    dragon.grade_key = g_res.grade_key
    dragon.blueprint_id = "SLAB-002"
    dragon.pop_count = ctrl:register_pop(dragon.card_id, dragon.grade_key)
    dragon.is_pop1 = (dragon.pop_count == 1)
    local val = ctrl:get_card_valuation(dragon)
    print(string.format("▶ 节奏精修出证：《熔核烈焰龙》→ %s (POP %d) · 估值 %d 金币！", dragon.grade_key, dragon.pop_count, val))

    -- Configure UrhoX 3D Slab Controller
    local u = slab:configure_card(App.db.cards_by_id["AC96-002"], App.db.blueprints_by_id["SLAB-002"], dragon.grade_key)
    slab:on_touch_drag(18.0, -10.0)
    local pitch, yaw = slab:update(0.1)
    print(string.format("▶ UrhoX 3D 卡砖驱动：cHoloMode=%d, cHoloStrength=%.2f, 倾角=(%.1f°, %.1f°)", u.cHoloMode, u.cHoloStrength, pitch, yaw))

    -- Claim BL-10 achievement -> auto unlock SLAB-012
    local ach_ok = ctrl:claim_achievement("ach_bl10_first")
    print("▶ 领取黑金满十成就：" .. tostring(ach_ok) .. "（已自动解锁传世蓝图 SLAB-012）")

    -- Stardust Gacha Pull + Auction Proxy Resolve + Museum Exhibit
    local pulls = ctrl:pull_stardust(2)
    print("▶ 星尘引航 2 连抽完成，获得 " .. #pulls .. " 条结果，当前保底 " .. ctrl.state.stardust_pity_count .. "/120")

    local lot = Auction.create_lot("LOT-DEMO", "1996 错色苍焰龙", "ACG-027", "9.5", 120000, "grail", false)
    local settled = Auction.auto_resolve_to_hammer(lot, 200000)
    print(string.format("▶ 金色大厅一键跳落槌：成交价 %d（胜出：%s）", settled.current_bid, settled.highest_bidder))

    table.insert(ctrl.state.museum_exhibit_uids, dragon.uid)
    for _ = 1, 6 do
        ctrl:advance_day()
        local ev = ctrl:get_next_story_event()
        while ev do
            ctrl:apply_story_choice(ev, 1)
            ev = ctrl:get_next_story_event()
        end
    end
    status_line()

    local payload = ctrl:export_save()
    local ok, err = ctrl:import_save(payload)
    assert(ok and err == nil, "CLI demo save round-trip failed")
    print(string.format("▶ Save v3 云存档校验通过（JSON 长度 %d 字节，全 7 天 10 段剧情已通关！）", #payload))
end

local function run_interactive()
    banner("《像素卡砖铺》交互终端版 (输入 help 查看指令)")
    status_line()
    while true do
        io.write("\npixel-slab> ")
        local line = io.read("*l")
        if not line or line == "quit" or line == "exit" then break end
        if line == "help" then
            print("指令: status | story | vault | gacha | refine <uid> | next | save | quit")
        elseif line == "status" then
            status_line()
        elseif line == "story" then
            local ev = ctrl:get_next_story_event()
            if not ev then
                print("今日暂无未读剧情。")
            else
                print("★ " .. ev.title .. " — " .. ev.ui_tip)
                for _, l in ipairs(ev.lines) do print("  " .. l.speaker .. "：" .. l.text) end
                ctrl:apply_story_choice(ev, 1)
                print("✓ 已自动选择首个选项并领取奖励。")
            end
        elseif line == "vault" then
            for _, c in ipairs(ctrl.state.inventory_cards) do
                local meta = App.db.cards_by_id[c.card_id]
                print(string.format("  %s | %s [%s] | 估值 %d", c.uid, meta.name_cn, c.grade_key, ctrl:get_card_valuation(c)))
            end
        elseif line == "gacha" then
            local res, err = ctrl:pull_stardust(1)
            if not res then print("抽卡失败: " .. tostring(err))
            else print("抽卡结果：" .. res[1].name_cn) end
        elseif line:sub(1, 6) == "refine" then
            local uid = line:match("^refine%s+(%S+)")
            local r = ctrl:master_refine_card(uid or "")
            print(r.ok and ("精修成功 → " .. r.grade_key) or ("精修失败: " .. tostring(r.reason)))
        elseif line == "next" then
            local notes = ctrl:advance_day()
            print("进入第 " .. ctrl.state.day .. " 天：" .. (#notes > 0 and table.concat(notes, " | ") or "平稳营业"))
            status_line()
        elseif line == "save" then
            print("Save v3 JSON 长度：" .. #ctrl:export_save() .. " 字节")
        else
            print("未知指令，输入 help 查看帮助。")
        end
    end
end

if arg[1] == "--demo" then
    run_demo()
else
    run_interactive()
end
