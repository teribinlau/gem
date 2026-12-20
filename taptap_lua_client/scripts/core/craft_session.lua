-- TapTap制造 (Lua 5.4) Dual-Mode (Rhythm / Slider) Craft Evaluator
-- 1:1 parity with godot_client/core/craft_session.gd

local CraftSession = {}

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

function CraftSession.judge_note_hit(delta_ms, perfect_window_ms, good_window_ms)
    local ad = math.abs(delta_ms)
    if ad <= perfect_window_ms then
        return { grade = "PERFECT", score = 1.0, is_fault = false }
    end
    if ad <= good_window_ms then
        return { grade = "GOOD", score = 0.72, is_fault = false }
    end
    return { grade = "MISS", score = 0.15, is_fault = true }
end

function CraftSession.judge_slider_stop(pos, target_center, zone_half_width)
    local dist = math.abs(pos - target_center)
    if dist <= zone_half_width * 0.45 then
        return { grade = "GREAT", score = 0.92, is_fault = false }
    end
    if dist <= zone_half_width then
        return { grade = "OK", score = 0.70, is_fault = false }
    end
    return { grade = "OVERPRESSURE", score = 0.25, is_fault = true }
end

function CraftSession.build_craft_result(hit_scores, overpressure_faults, control_mode)
    if not hit_scores or #hit_scores == 0 then
        return { quality_score = 0.0, perfect_ratio = 0.0, overpressure_faults = overpressure_faults or 0, rank_label = "C" }
    end
    local sum_s, perf_n = 0.0, 0
    for _, s in ipairs(hit_scores) do
        sum_s = sum_s + s
        if s >= 0.90 then perf_n = perf_n + 1 end
    end
    local avg = sum_s / #hit_scores
    local perf_ratio = perf_n / #hit_scores
    local quality = avg
    if control_mode == "rhythm" then
        if perf_ratio >= 0.80 and (overpressure_faults or 0) == 0 then
            quality = math.min(1.05, avg * 1.06)
        else
            quality = clamp(avg, 0.0, 1.00)
        end
    else
        quality = clamp(avg, 0.0, 0.92)
    end
    local rank = (quality >= 1.02) and "EX" or ((quality >= 0.88) and "S" or ((quality >= 0.72) and "A" or ((quality >= 0.50) and "B" or "C")))
    return {
        quality_score = quality,
        perfect_ratio = perf_ratio,
        overpressure_faults = overpressure_faults or 0,
        rank_label = rank,
    }
end

return CraftSession
