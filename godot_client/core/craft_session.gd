class_name CraftSession
extends RefCounted
## Unified dual-mode (Rhythm / Relaxed Slider) restoration craft evaluator.
## Both modes emit the same CraftResult dictionary consumed by GradingEngine.
## Mirrors taptap_lua_client/scripts/core/craft_session.lua 1:1.


static func judge_note_hit(delta_ms: float, perfect_window_ms: float, good_window_ms: float) -> Dictionary:
	var ad := absf(delta_ms)
	if ad <= perfect_window_ms:
		return { "grade": "PERFECT", "score": 1.0, "is_fault": false }
	if ad <= good_window_ms:
		return { "grade": "GOOD", "score": 0.72, "is_fault": false }
	return { "grade": "MISS", "score": 0.15, "is_fault": true }


static func judge_slider_stop(pos: float, target_center: float, zone_half_width: float) -> Dictionary:
	var dist := absf(pos - target_center)
	if dist <= zone_half_width * 0.45:
		return { "grade": "GREAT", "score": 0.92, "is_fault": false }
	if dist <= zone_half_width:
		return { "grade": "OK", "score": 0.70, "is_fault": false }
	return { "grade": "OVERPRESSURE", "score": 0.25, "is_fault": true }


static func build_craft_result(hit_scores: Array, overpressure_faults: int, control_mode: String) -> Dictionary:
	if hit_scores.is_empty():
		return {
			"quality_score": 0.0,
			"perfect_ratio": 0.0,
			"overpressure_faults": overpressure_faults,
			"rank_label": "C",
		}
	var sum_s := 0.0
	var perfect_n := 0
	for s in hit_scores:
		var fs := float(s)
		sum_s += fs
		if fs >= 0.90:
			perfect_n += 1
	var avg := sum_s / float(hit_scores.size())
	var perfect_ratio := float(perfect_n) / float(hit_scores.size())

	# Rhythm mode rewards high mastery with up to 1.05 (pushes 9.5 -> 10.0 for BL-10).
	# Slider mode stays gentle and caps cleanly at 0.92.
	var quality := avg
	if control_mode == "rhythm":
		if perfect_ratio >= 0.80 and overpressure_faults == 0:
			quality = minf(1.05, avg * 1.06)
		else:
			quality = clampf(avg, 0.0, 1.00)
	else:
		quality = clampf(avg, 0.0, 0.92)

	var rank := "EX" if quality >= 1.02 else ("S" if quality >= 0.88 else ("A" if quality >= 0.72 else ("B" if quality >= 0.50 else "C")))
	return {
		"quality_score": quality,
		"perfect_ratio": perfect_ratio,
		"overpressure_faults": overpressure_faults,
		"rank_label": rank,
	}
