shader_type spatial;
render_mode unshaded, cull_back;

// Real-Time 3D Pixel-Quantized Holographic Card Shader (Pixel Slab Shop)
// Implements: tangent-space parallax depth, view-angle rainbow diffraction,
// hard-quantized palette LUT lookup, physical wear overlay (grime/crease/whitening),
// and 4-point pixel star sparkles.

uniform sampler2D card_tex : source_color, filter_nearest, repeat_disable;
uniform sampler2D foil_mask_tex : filter_nearest, repeat_disable;
uniform sampler2D pattern_tex : filter_nearest, repeat_enable;
uniform sampler2D palette_tex : source_color, filter_nearest, repeat_disable;
uniform sampler2D wear_tex : filter_nearest, repeat_disable;

// 0=none, 1=silver_title, 2=reverse, 3=classic_holo, 4=full_emboss, 5=gold_secret, 6=prismatic_mythic
uniform int holo_mode = 3;
uniform float holo_strength : hint_range(0.0, 1.5) = 0.85;
uniform float pattern_freq : hint_range(0.5, 4.0) = 1.4;
uniform float palette_steps : hint_range(4.0, 16.0) = 10.0;
uniform float parallax_depth : hint_range(0.0, 0.12) = 0.032;

// Real-time restoration condition uniforms (0.0 = pristine, 1.0 = heavy damage)
uniform float u_grime : hint_range(0.0, 1.0) = 0.0;
uniform float u_crease : hint_range(0.0, 1.0) = 0.0;
uniform float u_whitening : hint_range(0.0, 1.0) = 0.0;
uniform float u_polish : hint_range(0.0, 1.0) = 0.9;

uniform bool u_has_autograph = false;
uniform bool u_is_relic = false;
uniform vec2 pixel_grid = vec2(96.0, 128.0);


float pixel_star(vec2 uv, vec2 center, float radius) {
	vec2 p = floor((uv - center) * pixel_grid);
	float ax = abs(p.x);
	float ay = abs(p.y);
	if (ax < 0.6 && ay <= radius) return 1.0;
	if (ay < 0.6 && ax <= radius) return 1.0;
	if (ax <= 1.2 && ay <= 1.2 && radius >= 2.0) return 0.9;
	return 0.0;
}


void fragment() {
	// Snap UV to card pixel grid for authentic crisp pixels
	vec2 p_uv = (floor(UV * pixel_grid) + 0.5) / pixel_grid;

	// Tangent-space view vector for physical depth parallax inside the acrylic slab
	vec3 v_ts = normalize(vec3(
		dot(VIEW, TANGENT),
		dot(VIEW, BINORMAL),
		max(dot(VIEW, NORMAL), 0.25)
	));

	// Parallax offset applied to holo diffraction foil layer
	vec2 holo_uv = p_uv - (v_ts.xy / max(v_ts.z, 0.3)) * parallax_depth;
	holo_uv = (floor(holo_uv * pixel_grid) + 0.5) / pixel_grid;

	vec4 base_col = texture(card_tex, p_uv);
	vec3 mask = texture(foil_mask_tex, p_uv).rgb;
	vec3 wear = texture(wear_tex, p_uv).rgb;

	// Determine foil weight from card rarity/craft mode
	float foil_w = 0.0;
	if (holo_mode == 1) {
		foil_w = mask.b * 0.95; // silver foil title only
	} else if (holo_mode == 2) {
		foil_w = mask.g * 0.85; // reverse holo frame
	} else if (holo_mode == 3) {
		foil_w = mask.r * 1.0 + mask.b * 0.35; // classic art window + subtle title
	} else if (holo_mode == 4) {
		foil_w = max(mask.r, mask.g * 0.85); // full art SAR / cracked ice
	} else if (holo_mode == 5) {
		foil_w = clamp(mask.r * 0.75 + mask.g * 1.0 + mask.b, 0.0, 1.0); // 24K Gold Secret
	} else if (holo_mode == 6) {
		foil_w = 1.0; // mythic prismatic full holo
	}

	// View-angle & azimuth diffraction phase
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float azim = atan(v_ts.y, v_ts.x) / 6.2831853;
	float pat = texture(pattern_tex, holo_uv * pattern_freq).r;

	// Crease bends surface reflection angle along the diagonal ridge!
	float crease_factor = wear.g * u_crease;
	float phase = fract(pat * 1.15 + ndotv * 1.65 + azim * 0.85 + crease_factor * 0.45);

	// Hard-quantize phase into crisp retro pixel color bands
	float q_phase = (floor(phase * palette_steps) + 0.5) / palette_steps;
	vec3 holo_rgb = texture(palette_tex, vec2(q_phase, 0.5)).rgb;

	// Specular diagonal light bar sweep across the foil
	float sheen_diag = fract(p_uv.x * 0.9 + p_uv.y * 0.55 - v_ts.x * 1.4 + v_ts.y * 0.7);
	float sheen_band = step(0.44, sheen_diag) * step(sheen_diag, 0.54) * (0.45 + 0.55 * u_polish);

	vec3 lit_col = base_col.rgb;
	if (holo_mode > 0) {
		float effective_holo = foil_w * holo_strength * (0.45 + 0.55 * u_polish);
		// Blend quantized rainbow/gold holo over card art while preserving crisp dark pixel outlines
		float art_luma = dot(base_col.rgb, vec3(0.299, 0.587, 0.114));
		float preserve_ink = smoothstep(0.08, 0.22, art_luma);
		lit_col = mix(lit_col, lit_col * 0.62 + holo_rgb * 0.68, effective_holo * preserve_ink);
		lit_col += holo_rgb * sheen_band * foil_w * 0.42 * preserve_ink;
	}

	// Relic metallic inset frame glint (130pt thick cards)
	if (u_is_relic) {
		float relic_box = step(0.28, p_uv.x) * step(p_uv.x, 0.72) * step(0.64, p_uv.y) * step(p_uv.y, 0.86);
		float relic_border = relic_box - (step(0.31, p_uv.x) * step(p_uv.x, 0.69) * step(0.67, p_uv.y) * step(p_uv.y, 0.83));
		lit_col = mix(lit_col, vec3(0.92, 0.66, 0.34) + vec3(0.25) * sheen_band, relic_border * 0.9);
	}

	// Artist gold metallic autograph stroke overlay
	if (u_has_autograph) {
		float sx = (p_uv.x - 0.55) * 10.0;
		float wave_y = 0.78 + 0.035 * sin(sx * 2.4) + 0.015 * cos(sx * 5.2);
		float ink_stroke = step(0.48, p_uv.x) * step(p_uv.x, 0.86) * step(abs(p_uv.y - wave_y), 0.014);
		vec3 gold_ink = mix(vec3(0.95, 0.78, 0.28), vec3(1.0, 0.98, 0.82), sheen_band);
		lit_col = mix(lit_col, gold_ink, ink_stroke);
	}

	// Physical wear overlays (real-time preview of restoration progress!)
	// 1. Grime haze (yellowish vintage oil film)
	float grime_m = step(0.35, wear.r) * u_grime * 0.62;
	lit_col = mix(lit_col, vec3(0.56, 0.50, 0.36), grime_m);

	// 2. Diagonal crease highlight/shadow ridge
	if (crease_factor > 0.12) {
		float ridge_hi = step(0.55, wear.g) * u_crease;
		float ridge_lo = step(0.22, wear.g) * (1.0 - step(0.55, wear.g)) * u_crease;
		lit_col = mix(lit_col, vec3(0.92, 0.90, 0.84), ridge_hi * 0.75);
		lit_col = mix(lit_col, vec3(0.18, 0.15, 0.14), ridge_lo * 0.55);
	}

	// 3. Edge whitening (exposed white paper core along damaged perimeter)
	float white_chip = wear.b * u_whitening;
	lit_col = mix(lit_col, vec3(0.94, 0.93, 0.88), step(0.45, white_chip));

	// 4. Sparkling 4-point pixel star glints (flare with polish & tilt!)
	if (holo_mode >= 3 && u_polish > 0.45) {
		float spark_r = floor(1.0 + u_polish * 2.8);
		float pulse_a = step(0.62, fract(v_ts.x * 1.9 + v_ts.y * 1.1 + 0.25));
		float pulse_b = step(0.58, fract(-v_ts.x * 1.6 + v_ts.y * 1.7 + 0.6));
		float stars = 0.0;
		stars = max(stars, pixel_star(p_uv, vec2(0.14, 0.22), spark_r) * pulse_a);
		stars = max(stars, pixel_star(p_uv, vec2(0.84, 0.26), spark_r) * pulse_b);
		stars = max(stars, pixel_star(p_uv, vec2(0.76, 0.68), spark_r) * pulse_a);
		stars = max(stars, pixel_star(p_uv, vec2(0.18, 0.88), spark_r) * pulse_b);
		lit_col = mix(lit_col, vec3(1.0, 0.99, 0.94), stars * (1.0 - u_grime * 0.8));
	}

	ALBEDO = lit_col;
	ALPHA = base_col.a;
}
