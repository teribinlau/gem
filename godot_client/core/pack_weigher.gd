class_name PackWeigher
extends RefCounted
## Sealed vintage pack Gaussian weighing & hit pull engine.
## Mirrors taptap_lua_client/scripts/core/pack_weigher.lua 1:1.


static func sample_gaussian(rng: RandomNumberGenerator, mean: float, std_dev: float) -> float:
	var u1 := maxf(rng.randf(), 1e-7)
	var u2 := rng.randf()
	var z0 := sqrt(-2.0 * log(u1)) * cos(TAU * u2)
	return mean + z0 * std_dev


static func generate_sealed_pack(pack_cfg: Dictionary, rng: RandomNumberGenerator, force_resealed: bool = false) -> Dictionary:
	var is_heavy := (not force_resealed) and (rng.randf() < float(pack_cfg.get("heavy_pack_rate", 0.32)))
	var mean := float(pack_cfg.get("heavy_weight_mean_g", 21.02)) if is_heavy else float(pack_cfg.get("light_weight_mean_g", 20.65))
	var std := float(pack_cfg.get("weight_noise_std_g", 0.14))
	var weight_g := roundf(sample_gaussian(rng, mean, std) * 100.0) / 100.0
	return {
		"pack_id": String(pack_cfg.get("pack_id", "")),
		"name_cn": String(pack_cfg.get("name_cn", "")),
		"is_heavy": is_heavy,
		"is_resealed": force_resealed,
		"measured_weight_g": weight_g,
		"wholesale_price": int(pack_cfg.get("wholesale_price", 4200)),
	}


static func roll_hit_rarity(pack_cfg: Dictionary, is_heavy: bool, is_resealed: bool, rng: RandomNumberGenerator) -> String:
	if is_resealed:
		return "C"
	var table: Dictionary = pack_cfg.get("heavy_pull_table", {}) if is_heavy else pack_cfg.get("light_pull_table", {})
	var roll := rng.randf()
	var acc := 0.0
	var last_key := "C"
	for k in table.keys():
		last_key = String(k)
		acc += float(table[k])
		if roll <= acc:
			return last_key
	return last_key
