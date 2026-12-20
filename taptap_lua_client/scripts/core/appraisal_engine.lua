-- TapTap制造 (Lua 5.4) Pure-Function TCG Appraisal, Spotting, Haggle & Order Match Engine
-- 1:1 parity with godot_client/core/appraisal_engine.gd

local AppraisalEngine = {}

local function roundi(x)
    return math.floor(x + 0.5)
end

local function in_list(val, list)
    for _, item in ipairs(list or {}) do
        if item == val then return true end
    end
    return false
end

local function copy_table(t)
    if type(t) ~= "table" then return t end
    local res = {}
    for k, v in pairs(t) do
        res[k] = copy_table(v)
    end
    return res
end

function AppraisalEngine.check_tool_detects(tool_id, defect_id, defects_by_id)
    local d = defects_by_id[defect_id]
    if not d then
        return { detected = false, tip = "", defect_name = "" }
    end
    local found = in_list(tool_id, d.detected_by)
    return {
        detected = found,
        defect_id = defect_id,
        defect_name = d.name_cn or defect_id,
        category = d.category or "",
        tip = found and (d.knowledge_tip or "") or "",
        counterfeit_flag = d.counterfeit_flag == true,
    }
end

function AppraisalEngine.evaluate_spot(offer, defect_id, defects_by_id)
    if in_list(defect_id, offer.spotted_defects) then
        return { ok = false, reason = "already_spotted", offer = offer, stamp_text = "" }
    end
    if in_list(defect_id, offer.true_defects) then
        local d = defects_by_id[defect_id] or {}
        local discount = d.spot_haggle_discount or 0.15
        local new_price = math.max(roundi((offer.current_price or 0) * (1.0 - discount)), 10)
        local upd = copy_table(offer)
        upd.spotted_defects = upd.spotted_defects or {}
        upd.spotted_defects[#upd.spotted_defects + 1] = defect_id
        upd.current_price = new_price
        upd.floor_price = math.min(upd.floor_price or new_price, math.max(roundi(new_price * 0.78), 10))
        local is_fake = d.counterfeit_flag == true
        local is_tampered = (d.category == "tampering")
        if is_fake then upd.known_fake = true end
        if is_tampered then upd.known_tampered = true end
        local stamp = is_fake and "识破假货！" or (is_tampered and "识破补边！" or "识破！")
        return {
            ok = true,
            reason = "spotted",
            offer = upd,
            discount_pct = roundi(discount * 100.0),
            new_price = new_price,
            is_fake = is_fake,
            is_tampered = is_tampered,
            stamp_text = stamp,
            tip = d.knowledge_tip or "",
        }
    end
    local failed = copy_table(offer)
    failed.patience = math.max((failed.patience or 1) - 1, 0)
    return {
        ok = false,
        reason = "wrong_accusation",
        offer = failed,
        stamp_text = "看走眼了",
        tip = "没找到这项破绽，卖家耐心 -1。",
    }
end

function AppraisalEngine.push_haggle(offer, cut_pct)
    cut_pct = cut_pct or 0.12
    local upd = copy_table(offer)
    local pat = upd.patience or 0
    if pat <= 0 then
        return { ok = false, reason = "no_patience", offer = upd }
    end
    local cur = upd.current_price or 100
    local floor_p = upd.floor_price or 50
    local proposed = roundi(cur * (1.0 - cut_pct))
    upd.patience = pat - 1
    if proposed >= floor_p then
        upd.current_price = math.max(proposed, floor_p)
        return { ok = true, reason = "accepted", offer = upd, new_price = upd.current_price }
    else
        local counter = math.max(roundi((cur + floor_p) * 0.5), floor_p)
        upd.current_price = counter
        return { ok = false, reason = "counter_offer", offer = upd, new_price = counter }
    end
end

function AppraisalEngine.check_order_match(order, inventory_cards)
    local req_id = order.card_id
    local req_grade = order.min_grade or 8.0
    local ready_uid, repair_uid = "", ""
    for _, inst in ipairs(inventory_cards or {}) do
        if inst.card_id == req_id then
            local g_key = inst.grade_key or "7.0"
            if inst.is_slabbed and g_key ~= "Altered" then
                local g_num = (g_key == "BL-10" or g_key == "10.0") and 10.0 or tonumber(g_key) or 0.0
                if g_num >= req_grade then
                    ready_uid = inst.uid
                    break
                end
            end
            if repair_uid == "" and g_key ~= "Altered" then
                repair_uid = inst.uid
            end
        end
    end
    if ready_uid ~= "" then
        return { status = "ready", label = "库存可交付", card_uid = ready_uid }
    end
    if repair_uid ~= "" then
        return { status = "needs_repair", label = "有裸卡待修评", card_uid = repair_uid }
    end
    return { status = "missing", label = "暂无货", card_uid = "" }
end

return AppraisalEngine
