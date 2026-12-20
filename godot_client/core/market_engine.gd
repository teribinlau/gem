class_name MarketEngine
extends RefCounted
## Weekly Monday Market Ticker generator (2 non-overlapping market headlines).
## Mirrors taptap_lua_client/scripts/core/market_engine.lua 1:1.


static func roll_weekly_events(all_events: Array, count: int, rng: RandomNumberGenerator) -> Array:
	if all_events.is_empty():
		return []
	var pool: Array = all_events.duplicate()
	var picked: Array = []
	var target := mini(count, pool.size())
	for _i in range(target):
		var idx := rng.randi_range(0, pool.size() - 1)
		picked.append(pool[idx])
		pool.remove_at(idx)
	return picked


static func summarize_events(active_events: Array) -> String:
	if active_events.is_empty():
		return "本周行情平稳（无热点波动）"
	var parts: PackedStringArray = []
	for ev in active_events:
		parts.append(String(ev.get("headline", "")))
	return "  |  ".join(parts)
