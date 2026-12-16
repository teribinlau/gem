-- TapTap制造 (Lua 5.4) Sealed Vintage Pack Weighing & Pull Engine
-- 1:1 mathematical parity with godot_client/core/pack_weigher.gd

local PackWeigher = {}

function PackWeigher.sample_gaussian(mean, std_dev)
    local u1 = math.max(math.random(), 1e-7)
    local u2 = math.random()
    local z0 = math.sqrt(-2.0 * math.log(u1)) * math.cos(2.0 * math.pi * u2)
    return mean + z0 * std_dev
end

function PackWeigher.generate_sealed_pack(pack_cfg, force_resealed)
    local is_heavy = (not force_resealed) and (math.random() < (pack_cfg.heavy_pack_rate or 0.32))
    local mean = is_heavy and (pack_cfg.heavy_weight_mean_g or 21.02) or (pack_cfg.light_weight_mean_g or 20.65)
    local std = pack_cfg.weight_noise_std_g or 0.14
    local weight_g = math.floor(PackWeigher.sample_gaussian(mean, std) * 100.0 + 0.5) / 100.0
    return {
        pack_id = pack_cfg.pack_id,
        name_cn = pack_cfg.name_cn,
        is_heavy = is_heavy,
        is_resealed = force_resealed and true or false,
        measured_weight_g = weight_g,
        wholesale_price = pack_cfg.wholesale_price,
    }
end

return PackWeigher
