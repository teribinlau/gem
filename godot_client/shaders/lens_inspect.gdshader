shader_type canvas_item;

// Interactive Multi-Tool Appraisal Lens Shader (Pixel Slab Shop Phase 2)
// Sweeps a crisp circular pixel inspection lens over a raw card or sealed pack.
// tool_mode:
//   0 = naked eye
//   1 = loupe_40x     (2.2x zoom + CMYK rosette dots OR blurry fake inkjet smudge)
//   2 = raking_light  (warm 30° side spotlight exposing creases, print lines, grime)
//   3 = uv_365nm      (indigo UV wash revealing cyan watermark / inked black patches / resealed glue!)
//   4 = swatch_card   (1996 deep cobalt reference strip vs card tint)
//   5 = centering_ruler (precision border ratio crosshairs)
//   6 = black_core_light (backlight revealing opaque dark core vs bleed-through fake!)

uniform vec2 lens_pos = vec2(0.5, 0.5);
uniform float lens_radius = 0.22;
uniform int tool_mode = 0;

uniform bool has_grime = false;
uniform bool has_crease = false;
uniform bool has_whitening = false;
uniform bool has_inked = false;
uniform bool has_print_line = false;
uniform bool has_off_center = false;
uniform bool has_reprint_spoof = false;
uniform bool has_blurry_rosette = false;
uniform bool has_no_black_core = false;
uniform bool has_resealed_glue = false;

uniform bool is_pack_mode = false;


void fragment() {
	vec2 p_uv = UV;
	vec4 base = texture(TEXTURE, p_uv);

	// Aspect-corrected distance to cursor lens (card canvas is ~3:4)
	vec2 diff = p_uv - lens_pos;
	diff.x *= 0.75;
	float dist = length(diff);
	bool in_lens = (tool_mode > 0) && (dist <= lens_radius);
	bool on_rim = (tool_mode > 0) && (dist > lens_radius) && (dist <= lens_radius + 0.012);

	vec3 col = base.rgb;

	// Subtle naked-eye wear hints (deliberately muted so tools feel rewarding!)
	if (has_grime && !is_pack_mode) {
		float g = fract(sin(dot(floor(p_uv * 24.0), vec2(12.9898, 78.233))) * 43758.5453);
		col = mix(col, vec3(0.56, 0.50, 0.36), step(0.62, g) * 0.24);
	}

	if (in_lens) {
		if (tool_mode == 1) {
			// 40x LOUPE: Zoom 2.2x inside lens
			vec2 z_uv = clamp(lens_pos + (p_uv - lens_pos) / 2.2, 0.0, 1.0);
			col = texture(TEXTURE, z_uv).rgb;
			vec2 grid = floor(z_uv * 96.0);
			if (has_blurry_rosette) {
				// Blurry smeared inkjet fake dots (red/blue muddy bleed!)
				float smear = sin(z_uv.x * 45.0) * cos(z_uv.y * 42.0);
				col = mix(col, vec3(0.85, 0.22, 0.42), step(0.25, smear) * 0.48);
				col = mix(col, vec3(0.20, 0.45, 0.85), step(0.25, -smear) * 0.36);
			} else {
				// Authentic crisp CMYK offset rosette pattern dots
				float dot_pat = mod(grid.x + grid.y * 2.0, 3.0);
				col *= (dot_pat < 1.0) ? 1.08 : 0.96;
			}
			// Corner whitening visible near edges under 40x
			if (has_whitening && (z_uv.x < 0.09 || z_uv.x > 0.91 || z_uv.y < 0.07 || z_uv.y > 0.93)) {
				col = mix(col, vec3(0.96, 0.95, 0.90), 0.78);
			}
		} else if (tool_mode == 2) {
			// 30° RAKING LIGHT: Warm spotlight exposing creases, print lines & grime
			col = col * 1.18 + vec3(0.10, 0.08, 0.02);
			if (has_crease) {
				float c_line = abs((p_uv.x * 0.72 + p_uv.y * 0.69) - 0.82);
				float ridge = step(c_line, 0.018);
				col = mix(col, vec3(1.0, 0.96, 0.74), ridge * 0.88);
			}
			if (has_print_line) {
				float pl = step(abs(p_uv.x - 0.62), 0.008) + step(abs(p_uv.y - 0.42), 0.006);
				col = mix(col, vec3(0.98, 0.88, 0.44), clamp(pl, 0.0, 1.0) * 0.85);
			}
			if (has_grime) {
				float g = fract(sin(dot(floor(p_uv * 24.0), vec2(12.9898, 78.233))) * 43758.5453);
				col = mix(col, vec3(0.95, 0.72, 0.25), step(0.55, g) * 0.65);
			}
		} else if (tool_mode == 3) {
			// 365nm UV LAMP: Deep indigo wash illuminating fluorescence / inked / glue!
			col = mix(col * vec3(0.28, 0.30, 0.72), vec3(0.08, 0.10, 0.36), 0.48);
			if (is_pack_mode) {
				if (has_resealed_glue && (p_uv.y < 0.16 || p_uv.y > 0.86)) {
					// Bright neon yellow-green hot-melt glue smear!
					float glue = step(0.35, fract(sin(dot(floor(p_uv * 32.0), vec2(19.1, 47.2))) * 9123.5));
					col = mix(col, vec3(0.65, 1.0, 0.22), 0.72 * glue + 0.25);
				}
			} else {
				// Authentic cyan fluorescent security watermark rune ring in center-right
				float wr = length((p_uv - vec2(0.56, 0.46)) * vec2(1.0, 1.3));
				float ring = step(0.11, wr) * step(wr, 0.14);
				float inner = step(wr, 0.045);
				if (!has_no_black_core) {
					col = mix(col, vec3(0.22, 0.96, 1.0), clamp(ring + inner, 0.0, 1.0) * 0.85);
				}
				// Tampered inked edge: dead-black UV-absorbing blocks along lower-left border!
				if (has_inked && (p_uv.x < 0.12 || p_uv.y > 0.88)) {
					col = vec3(0.02, 0.01, 0.04);
				}
			}
		} else if (tool_mode == 4) {
			// 1996 COLOR SWATCH CARD: Splits right half of lens with true 1996 cobalt swatch
			if (p_uv.x > lens_pos.x) {
				col = vec3(0.16, 0.34, 0.72); // Reference 1996 cobalt ink
			} else if (has_reprint_spoof) {
				col = mix(col, vec3(0.45, 0.72, 0.94), 0.65); // Noticeably paler 2016 reprint tint!
			} else {
				col = mix(col, vec3(0.16, 0.34, 0.72), 0.45);
			}
		} else if (tool_mode == 5) {
			// LASER CENTERING RULER: Red/cyan crosshairs showing border alignment
			float grid_l = step(abs(p_uv.x - 0.10), 0.008) + step(abs(p_uv.x - 0.90), 0.008);
			grid_l += step(abs(p_uv.y - 0.08), 0.008) + step(abs(p_uv.y - 0.92), 0.008);
			if (has_off_center) {
				// Shifted frame line (visually obvious 68/32 mismatch!)
				grid_l += step(abs(p_uv.x - 0.22), 0.010);
				col = mix(col, vec3(1.0, 0.28, 0.28), clamp(grid_l, 0.0, 1.0));
			} else {
				col = mix(col, vec3(0.24, 1.0, 0.72), clamp(grid_l, 0.0, 1.0));
			}
		} else if (tool_mode == 6) {
			// BLACK-CORE BACKLIGHT: Authentic stays dark opaque; fake bleeds bright white/red!
			if (has_no_black_core) {
				col = mix(col, vec3(1.0, 0.92, 0.78), 0.72);
			} else {
				col = col * 0.24 + vec3(0.03, 0.04, 0.06);
			}
		}
	}

	// Crisp pixel rim ring around active lens
	if (on_rim) {
		col = (tool_mode == 3) ? vec3(0.45, 0.92, 1.0) : ((tool_mode == 2) ? vec3(1.0, 0.85, 0.32) : vec3(0.95, 0.95, 0.92));
	}

	COLOR = vec4(col, base.a);
}
