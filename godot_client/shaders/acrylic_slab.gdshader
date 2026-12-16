shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_opaque, cull_back;

// Translucent Pixel-Quantized Acrylic Grading Slab Shader
// Renders crisp beveled glass highlights, blueprint border color tint,
// ultrasonic weld dots, and Black-Label Pristine 10 gold prism shimmer.

uniform vec4 border_tint : source_color = vec4(0.91, 0.93, 0.95, 1.0);
uniform bool is_black_label = false;
uniform float gloss_strength : hint_range(0.0, 1.5) = 0.95;

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float fresnel = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 2.2);

	// Hard-quantized Fresnel edge glow (pixelated acrylic bevel)
	float q_edge = floor(fresnel * 4.0) / 4.0;

	// Diagonal quantized acrylic specular sweep
	float sweep = fract(UV.x * 1.15 - UV.y * 0.65 + v.x * 0.9 + v.y * 0.5);
	float glass_bar = step(0.46, sweep) * step(sweep, 0.51);

	// Perimeter ultrasonic frame rim
	float edge_x = min(UV.x, 1.0 - UV.x);
	float edge_y = min(UV.y, 1.0 - UV.y);
	float rim = 1.0 - step(0.065, min(edge_x, edge_y));

	vec3 base_col = border_tint.rgb;
	if (is_black_label) {
		// Obsidian matte frame with gold bevel accent
		base_col = mix(vec3(0.11, 0.11, 0.14), vec3(0.96, 0.78, 0.30), step(0.35, q_edge) + glass_bar * 0.65);
	} else {
		base_col = mix(border_tint.rgb * 0.82, vec3(1.0, 1.0, 1.0), q_edge * 0.75 + glass_bar * 0.55);
	}

	ALBEDO = base_col;
	// Clear center window so the holo card shines crisply inside; opaque/frosted beveled frame
	float center_alpha = 0.07 + glass_bar * 0.22 * gloss_strength;
	float rim_alpha = is_black_label ? 0.92 : (0.52 + q_edge * 0.38);
	ALPHA = clamp(mix(center_alpha, rim_alpha, rim), 0.05, 0.96);
}
