shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;

// Tabletop Holographic Caustic Shadow Shader
// Signature visual element inspired by Pixel Gem Shop:
// soft pixel-dithered gray shadow paired with a vivid quantized rainbow caustic light patch
// that shifts hue and offset dynamically as the slab tilts!

uniform sampler2D palette_tex : source_color, filter_nearest, repeat_disable;
uniform vec2 tilt_offset = vec2(0.0, 0.0);
uniform float caustic_intensity : hint_range(0.0, 1.5) = 0.9;
uniform float palette_steps : hint_range(4.0, 16.0) = 10.0;
uniform vec2 grid_res = vec2(72.0, 48.0);


void fragment() {
	// Quantize ground UV to chunky pixel grid
	vec2 p_uv = (floor(UV * grid_res) + 0.5) / grid_res;
	vec2 center = vec2(0.5, 0.5) + tilt_offset * 0.12;

	// Elliptical drop shadow under the slab
	vec2 d_shadow = (p_uv - center) / vec2(0.42, 0.26);
	float r_shadow = length(d_shadow);
	float shadow_band = 1.0 - smoothstep(0.65, 1.02, r_shadow);
	// Pixel Bayer-style checkerboard dither near outer shadow boundary
	vec2 px = floor(UV * grid_res);
	float checker = mod(px.x + px.y, 2.0);
	float shadow_alpha = step(0.18, shadow_band) * (shadow_band > 0.52 ? 0.24 : 0.13 * checker);

	// Rainbow caustic patch offset opposite the tilt light vector
	vec2 c_center = vec2(0.44, 0.56) - tilt_offset * 0.22;
	vec2 d_caustic = (p_uv - c_center) / vec2(0.32, 0.19);
	float r_caustic = length(d_caustic);
	float c_mask = clamp(1.0 - r_caustic, 0.0, 1.0);
	float q_cmask = floor(c_mask * 4.0) / 4.0;

	// Spectral rainbow sweep across caustic patch
	float phase = fract((p_uv.x * 1.45 - p_uv.y * 0.55) + tilt_offset.x * 0.45);
	float q_phase = (floor(phase * palette_steps) + 0.5) / palette_steps;
	vec3 rainbow = texture(palette_tex, vec2(q_phase, 0.5)).rgb;
	// Bright white hot core in the center of the caustic patch
	rainbow = mix(rainbow, vec3(1.0, 0.99, 0.96), step(0.74, q_cmask) * 0.72);

	float c_alpha = q_cmask * 0.62 * caustic_intensity;
	vec3 final_rgb = mix(vec3(0.45, 0.44, 0.42), rainbow, clamp(c_alpha * 1.6, 0.0, 1.0));
	float final_a = clamp(max(shadow_alpha, c_alpha), 0.0, 0.85);

	ALBEDO = final_rgb;
	ALPHA = final_a;
}
