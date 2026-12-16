shader_type canvas_item;

// 1px Hard Dark Pixel Contour Post-Process on the 180x240 SubViewportContainer
// Detects transparency edges at the native low-res pixel grid so the tilted 3D slab
// always pops with a crisp retro pixel-art outline.

uniform vec4 outline_color : source_color = vec4(0.08, 0.10, 0.16, 1.0);
uniform float alpha_threshold : hint_range(0.05, 0.95) = 0.55;

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	if (col.a >= alpha_threshold) {
		COLOR = col;
	} else {
		vec2 px = TEXTURE_PIXEL_SIZE;
		float a_up = texture(TEXTURE, UV + vec2(0.0, -px.y)).a;
		float a_dn = texture(TEXTURE, UV + vec2(0.0, px.y)).a;
		float a_lt = texture(TEXTURE, UV + vec2(-px.x, 0.0)).a;
		float a_rt = texture(TEXTURE, UV + vec2(px.x, 0.0)).a;
		float neighbor = max(max(a_up, a_dn), max(a_lt, a_rt));
		if (neighbor >= alpha_threshold) {
			COLOR = outline_color;
		} else {
			COLOR = col;
		}
	}
}
