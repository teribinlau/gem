-- TapTap制造 (Lua 5.4) 4-Subgrade Restoration & Grading Engine
-- 1:1 mathematical parity with godot_client/core/grading_engine.gd

local GradingEngine = {}
local SUBGRADE_KEYS = { "CTR", "CRN", "EDG", "SRF" }

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function in_list(val, list)
    for _, item in ipairs(list or {}) do
        if item == val then return true end
    end
    return false
end

function GradingEngine.compute_raw_subgrades(defect_ids, defects_by_id)
    local subs = { CTR = 10.0, CRN = 10.0, EDG = 10.0, SRF = 10.0, is_tampered = false }
    for _, did in ipairs(defect_ids or {}) do
        local d = defects_by_id[did]
        if d then
            if d.category == "tampering" then subs.is_tampered = true end
            local pen = d.subgrade_penalty or {}
            for _, k in ipairs(SUBGRADE_KEYS) do
                subs[k] = clamp(subs[k] + (pen[k] or 0.0), 1.0, 10.0)
            end
        end
    end
    return subs
end

function GradingEngine.calculate_altered_risk(defect_ids, chosen_methods, defects_by_id, furniture_reduction_pct, overpressure_faults)
    overpressure_faults = overpressure_faults or 0
    local risk = 0.0
    for _, did in ipairs(defect_ids or {}) do
        local d = defects_by_id[did]
        if d then
            if d.restoration_method == "none_altered" then return 1.0 end
            if in_list(d.restoration_method, chosen_methods) then
                risk = risk + (d.altered_risk_base or 0.0)
            end
        end
    end
    risk = risk + overpressure_faults * 0.06
    local reduction = clamp((furniture_reduction_pct or 0.0) / 100.0, 0.0, 0.85)
    return clamp(risk * (1.0 - reduction), 0.0, 1.0)
end

function GradingEngine.apply_restoration_and_grade(defect_ids, chosen_methods, defects_by_id, craft_quality, control_mode, furniture_reduction_pct, overpressure_faults, altered_roll)
    furniture_reduction_pct = furniture_reduction_pct or 0.0
    overpressure_faults = overpressure_faults or 0
    altered_roll = altered_roll or 0.99

    local subs = GradingEngine.compute_raw_subgrades(defect_ids, defects_by_id)
    local max_q = (control_mode == "rhythm") and 1.05 or 0.92
    local eff_q = clamp(craft_quality, 0.0, max_q)
    local risk = GradingEngine.calculate_altered_risk(defect_ids, chosen_methods, defects_by_id, furniture_reduction_pct, overpressure_faults)

    if subs.is_tampered or (risk > 0.0 and altered_roll < risk) then
        return {
            grade_key = "Altered",
            is_black_label = false,
            altered_risk = risk,
            subgrades = { CTR = subs.CTR, CRN = subs.CRN, EDG = subs.EDG, SRF = subs.SRF },
        }
    end

    for _, did in ipairs(defect_ids or {}) do
        local d = defects_by_id[did]
        if d and in_list(d.restoration_method, chosen_methods) then
            local rec_amount = (d.max_recovery or 0.0) * math.min(eff_q, 1.0)
            local pen = d.subgrade_penalty or {}
            local total_pen = 0.0
            for _, k in ipairs(SUBGRADE_KEYS) do
                if (pen[k] or 0.0) < 0.0 then total_pen = total_pen + math.abs(pen[k]) end
            end
            if total_pen > 0.0 then
                for _, k in ipairs(SUBGRADE_KEYS) do
                    local pk = pen[k] or 0.0
                    if pk < 0.0 then
                        local share = (math.abs(pk) / total_pen) * rec_amount
                        subs[k] = clamp(subs[k] + math.min(share, math.abs(pk)), 1.0, 10.0)
                    end
                end
            end
        end
    end

    if control_mode == "rhythm" and eff_q >= 1.02 then
        for _, k in ipairs({ "CRN", "EDG", "SRF" }) do
            if subs[k] >= 9.5 then subs[k] = 10.0 end
        end
    end

    local final_subs = {}
    local sum_val = 0.0
    local min_val = 10.0
    for _, k in ipairs(SUBGRADE_KEYS) do
        local stepped = math.floor(subs[k] * 2.0 + 0.5) / 2.0
        final_subs[k] = stepped
        sum_val = sum_val + stepped
        if stepped < min_val then min_val = stepped end
    end

    -- Authentic BGS-style grading rule: overall grade cannot exceed lowest subgrade + 0.5
    local capped = math.min(sum_val / 4.0, min_val + 0.5)
    local snapped = clamp(math.floor(capped * 2.0 + 0.5) / 2.0, 6.0, 10.0)
    local is_bl10 = (final_subs.CTR >= 10.0 and final_subs.CRN >= 10.0 and final_subs.EDG >= 10.0 and final_subs.SRF >= 10.0)
    local grade_key = is_bl10 and "BL-10" or string.format("%.1f", snapped)

    return {
        grade_key = grade_key,
        is_black_label = is_bl10,
        altered_risk = risk,
        subgrades = final_subs,
    }
end

return GradingEngine
