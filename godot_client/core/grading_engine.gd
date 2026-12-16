class_name GradingEngine
extends RefCounted
## Pure-function 4-subgrade (CTR/CRN/EDG/SRF) restoration & grading calculator.
## Mirrors taptap_lua_client/scripts/core/grading_engine.lua 1:1.

const SUBGRADE_KEYS := ["CTR", "CRN", "EDG", "SRF"]


static func compute_raw_subgrades(defect_ids: Array, defects_by_id: Dictionary) -> Dictionary:
	var subs := { "CTR": 10.0, "CRN": 10.0, "EDG": 10.0, "SRF": 10.0 }
	var has_tampering := false
	for did in defect_ids:
		var d: Dictionary = defects_by_id.get(String(did), {})
		if d.is_empty():
			continue
		if String(d.get("category", "")) == "tampering":
			has_tampering = true
		var pen: Dictionary = d.get("subgrade_penalty", {})
		for k in SUBGRADE_KEYS:
			subs[k] = clampf(float(subs[k]) + float(pen.get(k, 0.0)), 1.0, 10.0)
	subs["is_tampered"] = has_tampering
	return subs


static func calculate_altered_risk(
	defect_ids: Array,
	chosen_methods: Array,
	defects_by_id: Dictionary,
	furniture_reduction_pct: float,
	overpressure_faults: int = 0
) -> float:
	var risk := 0.0
	for did in defect_ids:
		var d: Dictionary = defects_by_id.get(String(did), {})
		if d.is_empty():
			continue
		var method := String(d.get("restoration_method", ""))
		if method == "none_altered":
			return 1.0
		if method in chosen_methods:
			risk += float(d.get("altered_risk_base", 0.0))
	risk += float(overpressure_faults) * 0.06
	var reduction := clampf(furniture_reduction_pct / 100.0, 0.0, 0.85)
	return clampf(risk * (1.0 - reduction), 0.0, 1.0)


static func apply_restoration_and_grade(
	defect_ids: Array,
	chosen_methods: Array,
	defects_by_id: Dictionary,
	craft_quality: float,
	control_mode: String,
	furniture_reduction_pct: float = 0.0,
	overpressure_faults: int = 0,
	altered_roll: float = 0.99
) -> Dictionary:
	var subs := compute_raw_subgrades(defect_ids, defects_by_id)
	var is_tampered := bool(subs.get("is_tampered", false))

	# Mode caps: Rhythm allows up to 1.05 (pushes 9.5 -> 10.0 for BL-10); Slider caps at 0.92.
	var max_q := 1.05 if control_mode == "rhythm" else 0.92
	var eff_q := clampf(craft_quality, 0.0, max_q)

	var risk := calculate_altered_risk(defect_ids, chosen_methods, defects_by_id, furniture_reduction_pct, overpressure_faults)
	if is_tampered or (risk > 0.0 and altered_roll < risk):
		return {
			"grade_key": "Altered",
			"is_black_label": false,
			"altered_risk": risk,
			"subgrades": { "CTR": subs["CTR"], "CRN": subs["CRN"], "EDG": subs["EDG"], "SRF": subs["SRF"] },
		}

	for did in defect_ids:
		var d: Dictionary = defects_by_id.get(String(did), {})
		if d.is_empty():
			continue
		var method := String(d.get("restoration_method", ""))
		if method not in chosen_methods:
			continue
		var max_rec := float(d.get("max_recovery", 0.0))
		var pen: Dictionary = d.get("subgrade_penalty", {})
		var rec_amount := max_rec * minf(eff_q, 1.0)
		# Distribute recovery proportionally across penalized dimensions
		var total_pen := 0.0
		for k in SUBGRADE_KEYS:
			if float(pen.get(k, 0.0)) < 0.0:
				total_pen += absf(float(pen.get(k, 0.0)))
		if total_pen > 0.0:
			for k in SUBGRADE_KEYS:
				var pk := float(pen.get(k, 0.0))
				if pk < 0.0:
					var share := (absf(pk) / total_pen) * rec_amount
					subs[k] = clampf(float(subs[k]) + minf(share, absf(pk)), 1.0, 10.0)

	# Rhythm mastery bonus: craft_quality >= 1.02 lifts any 9.5 non-CTR dimension to 10.0
	if control_mode == "rhythm" and eff_q >= 1.02:
		for k in ["CRN", "EDG", "SRF"]:
			if float(subs[k]) >= 9.5:
				subs[k] = 10.0

	# Round subgrades to nearest 0.5 step
	var final_subs := {}
	var sum_val := 0.0
	var min_val := 10.0
	for k in SUBGRADE_KEYS:
		var stepped := roundf(float(subs[k]) * 2.0) / 2.0
		final_subs[k] = stepped
		sum_val += stepped
		min_val = minf(min_val, stepped)

	var avg := sum_val / 4.0
	# Authentic BGS-style grading rule: overall grade cannot exceed lowest subgrade + 0.5
	var capped := minf(avg, min_val + 0.5)
	var snapped := clampf(roundf(capped * 2.0) / 2.0, 6.0, 10.0)

	var is_bl10 := (
		float(final_subs["CTR"]) >= 10.0
		and float(final_subs["CRN"]) >= 10.0
		and float(final_subs["EDG"]) >= 10.0
		and float(final_subs["SRF"]) >= 10.0
	)
	var grade_key := "BL-10" if is_bl10 else ("%.1f" % snapped)

	return {
		"grade_key": grade_key,
		"is_black_label": is_bl10,
		"altered_risk": risk,
		"subgrades": final_subs,
	}
