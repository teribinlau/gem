-- TapTap制造 (Lua 5.4) Weekly Market Ticker Engine
-- 1:1 parity with godot_client/core/market_engine.gd

local MarketEngine = {}

function MarketEngine.roll_weekly_events(all_events, count)
    local pool = {}
    for _, e in ipairs(all_events or {}) do pool[#pool + 1] = e end
    local picked = {}
    local target = math.min(count or 2, #pool)
    for _ = 1, target do
        local idx = math.random(1, #pool)
        picked[#picked + 1] = pool[idx]
        table.remove(pool, idx)
    end
    return picked
end

function MarketEngine.summarize_events(active_events)
    if not active_events or #active_events == 0 then
        return "本周行情平稳（无热点波动）"
    end
    local parts = {}
    for _, ev in ipairs(active_events) do
        parts[#parts + 1] = ev.headline or ""
    end
    return table.concat(parts, "  |  ")
end

return MarketEngine
