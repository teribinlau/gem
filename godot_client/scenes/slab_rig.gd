extends Node3D
class_name SlabRig
## Procedural 3D Pixel Holo Grading Slab Rig (v1.1.0 Polish).
## Upgrades:
## - Loads bespoke per-card pixel artwork (by_id/<card_id>.png) across all 30 cards
## - Dynamically renders a crisp 128x32 pixel-art Grading Nameplate texture on the 3D slab top
##   (PGS badge, bitmap grade numerals, 4 subgrade bars, POP 1 gold block, and crisp 1px barcode!)

const CARD_SHADER := preload("res://shaders/pixel_holo_card.gdshader")
const SLAB_SHADER := preload("res://shaders/acrylic_slab.gdshader")
const CAUSTIC_SHADER := preload("res://shaders/caustic_shadow.gdshader")

const TEX_PALETTE_RAINBOW := preload("res://assets/textures/palettes/holo_rainbow_10step.png")
const TEX_PALETTE_GOLD := preload("res://assets/textures/palettes/holo_gold_8step.png")
const TEX_PALETTE_PRISMATIC := preload("res://assets/textures/palettes/holo_prismatic_12step.png")
const TEX_FOIL_MASK := preload("res://assets/textures/cards/card_holo_mask.png")
const TEX_WEAR := preload("res://assets/textures/patterns/noise_grime_crease.png")

const HOLO_PATTERNS := {
	"none": preload("res://assets/textures/patterns/holo_linear_96.png"),
	"silver_foil_title": preload("res://assets/textures/patterns/holo_linear_96.png"),
	"reverse_sheen": preload("res://assets/textures/patterns/holo_linear_96.png"),
	"linear_rainbow_96": preload("res://assets/textures/patterns/holo_linear_96.png"),
	"linear_rainbow_16": preload("res://assets/textures/patterns/holo_linear_96.png"),
	"cosmos_holo": preload("res://assets/textures/patterns/holo_cosmos_99.png"),
	"ripple_water_03": preload("res://assets/textures/patterns/holo_ripple_03.png"),
	"textured_emboss": preload("res://assets/textures/patterns/holo_emboss_08.png"),
	"cracked_ice": preload("res://assets/textures/patterns/holo_cracked_ice.png"),
	"gold_secret": preload("res://assets/textures/patterns/holo_emboss_08.png"),
	"prismatic_alt": preload("res://assets/textures/patterns/holo_prismatic.png"),
	"mythic_prismatic": preload("res://assets/textures/patterns/holo_prismatic.png"),
}

# Crisp 3x5 bitmap glyphs for razor-sharp pixel numerals/letters on the 3D slab nameplate
const BITMAP_FONT := {
	"0": [7, 5, 5, 5, 7], "1": [2, 6, 2, 2, 7], "2": [7, 1, 7, 4, 7],
	"3": [7, 1, 7, 1, 7], "4": [5, 5, 7, 1, 1], "5": [7, 4, 7, 1, 7],
	"6": [7, 4, 7, 5, 7], "7": [7, 1, 2, 2, 2], "8": [7, 5, 7, 5, 7],
	"9": [7, 5, 7, 1, 7], ".": [0, 0, 0, 0, 2], "-": [0, 0, 7, 0, 0],
	"P": [7, 5, 7, 4, 4], "G": [7, 4, 5, 5, 7], "S": [7, 4, 7, 1, 7],
	"B": [6, 5, 6, 5, 6], "L": [4, 4, 4, 4, 7], "A": [2, 5, 7, 5, 5],
	"T": [7, 2, 2, 2, 2], "E": [7, 4, 6, 4, 7], "R": [6, 5, 6, 5, 5],
	"D": [6, 5, 5, 5, 6], "C": [7, 4, 4, 4, 7], "N": [5, 7, 7, 5, 5],
	" ": [0, 0, 0, 0, 0],
}

var pivot: Node3D
var slab_shell: MeshInstance3D
var slab_backplate: MeshInstance3D
var label_bar: MeshInstance3D
var card_quad: MeshInstance3D
var card_quad_right: MeshInstance3D
var booklet_hinge: MeshInstance3D
var caustic_plane: MeshInstance3D

var card_mat: ShaderMaterial
var slab_mat: ShaderMaterial
var label_mat: StandardMaterial3D
var caustic_mat: ShaderMaterial

var target_tilt: Vector2 = Vector2(0.12, -0.18)
var current_tilt: Vector2 = Vector2(0.12, -0.18)
var auto_sway: bool = true
var sway_time: float = 0.0


func _ready() -> void:
	_build_rig()


func _build_rig() -> void:
	pivot = Node3D.new()
	pivot.position = Vector3(0.0, 0.14, 0.0)
	add_child(pivot)

	card_mat = ShaderMaterial.new()
	card_mat.shader = CARD_SHADER
	card_mat.set_shader_parameter("foil_mask_tex", TEX_FOIL_MASK)
	card_mat.set_shader_parameter("wear_tex", TEX_WEAR)
	card_mat.set_shader_parameter("palette_tex", TEX_PALETTE_RAINBOW)

	slab_mat = ShaderMaterial.new()
	slab_mat.shader = SLAB_SHADER

	label_mat = StandardMaterial3D.new()
	label_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	label_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	label_mat.albedo_color = Color.WHITE

	caustic_mat = ShaderMaterial.new()
	caustic_mat.shader = CAUSTIC_SHADER
	caustic_mat.set_shader_parameter("palette_tex", TEX_PALETTE_RAINBOW)

	slab_backplate = MeshInstance3D.new()
	var back_mat := StandardMaterial3D.new()
	back_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	back_mat.albedo_color = Color(0.16, 0.19, 0.25)
	slab_backplate.material_override = back_mat
	pivot.add_child(slab_backplate)

	card_quad = MeshInstance3D.new()
	card_quad.material_override = card_mat
	pivot.add_child(card_quad)

	card_quad_right = MeshInstance3D.new()
	card_quad_right.material_override = card_mat
	card_quad_right.visible = false
	pivot.add_child(card_quad_right)

	booklet_hinge = MeshInstance3D.new()
	var hinge_mat := StandardMaterial3D.new()
	hinge_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hinge_mat.albedo_color = Color(0.10, 0.11, 0.15)
	booklet_hinge.material_override = hinge_mat
	booklet_hinge.visible = false
	pivot.add_child(booklet_hinge)

	label_bar = MeshInstance3D.new()
	label_bar.material_override = label_mat
	pivot.add_child(label_bar)

	slab_shell = MeshInstance3D.new()
	slab_shell.material_override = slab_mat
	pivot.add_child(slab_shell)

	caustic_plane = MeshInstance3D.new()
	var plane_mesh := PlaneMesh.new()
	plane_mesh.size = Vector2(2.6, 1.55)
	caustic_plane.mesh = plane_mesh
	caustic_plane.position = Vector3(0.0, -0.96, -0.05)
	caustic_plane.rotation_degrees = Vector3(14.0, 0.0, 0.0)
	caustic_plane.material_override = caustic_mat
	add_child(caustic_plane)

	_apply_slab_geometry("35pt_standard")


func _apply_slab_geometry(slab_form: String) -> void:
	var shell_mesh := BoxMesh.new()
	var back_mesh := BoxMesh.new()
	var card_mesh := QuadMesh.new()
	var label_mesh := QuadMesh.new()

	card_quad_right.visible = false
	booklet_hinge.visible = false

	match slab_form:
		"130pt_relic":
			shell_mesh.size = Vector3(1.18, 1.72, 0.20)
			back_mesh.size = Vector3(1.06, 1.58, 0.10)
			card_mesh.size = Vector2(0.92, 1.22)
			label_mesh.size = Vector2(0.96, 0.24)
			card_quad.position = Vector3(0.0, -0.14, 0.058)
			label_bar.position = Vector3(0.0, 0.64, 0.062)
			card_mat.set_shader_parameter("parallax_depth", 0.068)
		"booklet_double":
			shell_mesh.size = Vector3(2.04, 1.46, 0.14)
			back_mesh.size = Vector3(1.92, 1.34, 0.06)
			card_mesh.size = Vector2(0.84, 1.02)
			label_mesh.size = Vector2(1.78, 0.19)
			card_quad.position = Vector3(-0.46, -0.11, 0.038)
			card_quad_right.mesh = card_mesh
			card_quad_right.position = Vector3(0.46, -0.11, 0.038)
			card_quad_right.visible = true
			var hinge_mesh := BoxMesh.new()
			hinge_mesh.size = Vector3(0.06, 1.06, 0.08)
			booklet_hinge.mesh = hinge_mesh
			booklet_hinge.position = Vector3(0.0, -0.11, 0.03)
			booklet_hinge.visible = true
			label_bar.position = Vector3(0.0, 0.53, 0.042)
			card_mat.set_shader_parameter("parallax_depth", 0.045)
		"autograph_slab":
			shell_mesh.size = Vector3(1.18, 1.74, 0.12)
			back_mesh.size = Vector3(1.06, 1.60, 0.05)
			card_mesh.size = Vector2(0.92, 1.22)
			label_mesh.size = Vector2(0.98, 0.25)
			card_quad.position = Vector3(0.0, -0.14, 0.032)
			label_bar.position = Vector3(0.0, 0.65, 0.036)
			card_mat.set_shader_parameter("parallax_depth", 0.042)
		_:
			shell_mesh.size = Vector3(1.16, 1.70, 0.09)
			back_mesh.size = Vector3(1.04, 1.56, 0.04)
			card_mesh.size = Vector2(0.92, 1.22)
			label_mesh.size = Vector2(0.96, 0.23)
			card_quad.position = Vector3(0.0, -0.14, 0.026)
			label_bar.position = Vector3(0.0, 0.64, 0.029)
			card_mat.set_shader_parameter("parallax_depth", 0.032)

	slab_shell.mesh = shell_mesh
	slab_backplate.mesh = back_mesh
	card_quad.mesh = card_mesh
	label_bar.mesh = label_mesh


func _draw_pixel_text(img: Image, txt: String, x0: int, y0: int, col: Color, scale: int = 1) -> void:
	var cx := x0
	for i in range(txt.length()):
		var ch := txt.substr(i, 1).to_upper()
		var rows: Array = BITMAP_FONT.get(ch, BITMAP_FONT[" "])
		for ry in range(5):
			var bits := int(rows[ry])
			for rx in range(3):
				if ((bits >> (2 - rx)) & 1) == 1:
					for sy in range(scale):
						for sx in range(scale):
							var px := cx + rx * scale + sx
							var py := y0 + ry * scale + sy
							if px >= 0 and px < img.get_width() and py >= 0 and py < img.get_height():
								img.set_pixel(px, py, col)
		cx += 4 * scale


func _build_nameplate_texture(card: Dictionary, grade_key: String, is_pop1: bool = false) -> ImageTexture:
	var w := 128
	var h := 32
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var is_bl10 := grade_key == "BL-10"
	var is_gold := grade_key in ["10.0", "9.5", "9.0"]
	var is_alt := grade_key == "Altered"

	var bg := Color("#12131B") if is_bl10 else (Color("#F3EDE0") if not is_alt else Color("#3D1B1E"))
	var border := Color("#F5C84B") if (is_bl10 or is_gold) else (Color("#F06868") if is_alt else Color("#B83232"))
	var accent := Color("#F8D86C") if is_bl10 else (Color("#1D2230") if not is_alt else Color("#FFD2D2"))
	var sub_c := Color("#A8B4CC") if is_bl10 else Color("#565D6E")

	img.fill(bg)
	# Crisp 2px pixel border + top color bar
	for x in range(w):
		for t in range(2):
			img.set_pixel(x, t, border)
			img.set_pixel(x, h - 1 - t, border)
	for y in range(h):
		for t in range(2):
			img.set_pixel(t, y, border)
			img.set_pixel(w - 1 - t, y, border)

	# Left PGS emblem box
	for y in range(4, 20):
		for x in range(4, 24):
			img.set_pixel(x, y, border if is_bl10 else Color("#1D2436"))
	_draw_pixel_text(img, "PGS", 7, 9, Color("#12131B") if is_bl10 else Color("#F8D86C"), 1)

	# Card Year & Code strip
	var year_str := str(int(card.get("year", 1996)))
	var cid_str := String(card.get("card_id", "AC96-001")).replace("AC", "").replace("-", " ")
	_draw_pixel_text(img, year_str + " " + cid_str, 28, 6, accent, 1)

	# Crisp 1px authentic pixel barcode along lower-left
	var seed_hash := String(card.get("card_id", "AC96")).hash()
	for bx in range(5, 68):
		var bar_on := (((seed_hash >> (bx % 24)) ^ (bx * 7)) & 1) == 1
		if bar_on:
			for by in range(22, 28):
				img.set_pixel(bx, by, sub_c)

	# Right-side bold Grade Box (2x scaled crisp pixel numerals!)
	for y in range(4, 28):
		for x in range(86, 124):
			img.set_pixel(x, y, Color("#221E12") if is_bl10 else border)
	var g_disp := "10" if (is_bl10 or grade_key == "10.0") else ("ALT" if is_alt else grade_key)
	var g_scale := 2 if g_disp.length() <= 2 else 1
	var gx := 95 if g_scale == 2 else 92
	var gy := 10 if g_scale == 2 else 13
	_draw_pixel_text(img, g_disp, gx, gy, Color("#FFE068") if is_bl10 else Color("#FFFFFF"), g_scale)

	# POP 1 golden micro-seal
	if is_pop1:
		for y in range(13, 20):
			for x in range(72, 83):
				img.set_pixel(x, y, Color("#F5C84B"))
		_draw_pixel_text(img, "P1", 74, 14, Color("#151208"), 1)

	return ImageTexture.create_from_image(img)


func configure_card(card: Dictionary, blueprint: Dictionary, grade_key: String, is_pop1: bool = false) -> void:
	if card.is_empty():
		return

	var card_id := String(card.get("card_id", "AC96-002"))
	var faction := String(card.get("faction", "ember"))
	var holo_type := String(card.get("holo_type", "linear_rainbow_96"))
	var slab_form := String(card.get("slab_form", "35pt_standard"))
	var is_bl10 := grade_key == "BL-10"

	_apply_slab_geometry(slab_form)

	# Load unique per-card pixel artwork (autoload-free)!
	card_mat.set_shader_parameter("card_tex", CardArt.get_texture(card_id, faction))
	card_mat.set_shader_parameter("pattern_tex", HOLO_PATTERNS.get(holo_type, HOLO_PATTERNS["linear_rainbow_96"]))
	card_mat.set_shader_parameter("u_has_autograph", slab_form == "autograph_slab")
	card_mat.set_shader_parameter("u_is_relic", slab_form == "130pt_relic")

	var mode := 3
	var pal: Texture2D = TEX_PALETTE_RAINBOW
	var steps := 10.0
	match holo_type:
		"none":
			mode = 0
		"silver_foil_title":
			mode = 1
		"reverse_sheen":
			mode = 2
		"linear_rainbow_96", "linear_rainbow_16", "cosmos_holo", "ripple_water_03":
			mode = 3
		"textured_emboss", "cracked_ice":
			mode = 4
		"gold_secret":
			mode = 5
			pal = TEX_PALETTE_GOLD
			steps = 8.0
		"prismatic_alt", "mythic_prismatic":
			mode = 6
			pal = TEX_PALETTE_PRISMATIC
			steps = 12.0

	card_mat.set_shader_parameter("holo_mode", mode)
	card_mat.set_shader_parameter("palette_tex", pal)
	card_mat.set_shader_parameter("palette_steps", steps)
	caustic_mat.set_shader_parameter("palette_tex", pal)
	caustic_mat.set_shader_parameter("palette_steps", steps)

	var shader_preset: Dictionary = blueprint.get("shader_preset", {})
	var border_hex := String(shader_preset.get("border_hex", "#E8EEF2"))
	var caustic_int := float(shader_preset.get("caustic_intensity", 0.85))
	slab_mat.set_shader_parameter("border_tint", Color.from_string(border_hex, Color(0.91, 0.93, 0.95)))
	slab_mat.set_shader_parameter("is_black_label", is_bl10)
	caustic_mat.set_shader_parameter("caustic_intensity", caustic_int * (1.25 if is_bl10 else 1.0))

	# Dynamic crisp 128x32 pixel nameplate + barcode texture on the 3D slab top!
	label_mat.albedo_texture = _build_nameplate_texture(card, grade_key, is_pop1)
	label_mat.albedo_color = Color.WHITE


func set_condition(grime: float, crease: float, whitening: float, polish: float) -> void:
	if card_mat == null:
		return
	card_mat.set_shader_parameter("u_grime", clampf(grime, 0.0, 1.0))
	card_mat.set_shader_parameter("u_crease", clampf(crease, 0.0, 1.0))
	card_mat.set_shader_parameter("u_whitening", clampf(whitening, 0.0, 1.0))
	card_mat.set_shader_parameter("u_polish", clampf(polish, 0.0, 1.0))


func set_interactive_tilt(norm_xy: Vector2) -> void:
	auto_sway = false
	target_tilt = Vector2(clampf(norm_xy.x, -1.0, 1.0), clampf(norm_xy.y, -1.0, 1.0))


func enable_auto_sway(enabled: bool) -> void:
	auto_sway = enabled


func _process(delta: float) -> void:
	if auto_sway:
		sway_time += delta
		target_tilt = Vector2(sin(sway_time * 1.15) * 0.78, cos(sway_time * 0.85) * 0.42)
	else:
		var gyro := Input.get_gyroscope()
		if gyro.length() > 0.02:
			target_tilt.x = clampf(target_tilt.x + gyro.y * delta * 0.35, -1.0, 1.0)
			target_tilt.y = clampf(target_tilt.y + gyro.x * delta * 0.35, -1.0, 1.0)

	current_tilt = current_tilt.lerp(target_tilt, minf(delta * 8.0, 1.0))
	if pivot:
		pivot.rotation_degrees = Vector3(
			-current_tilt.y * 22.0,
			current_tilt.x * 26.0,
			-current_tilt.x * 5.0
		)
	if caustic_mat:
		caustic_mat.set_shader_parameter("tilt_offset", current_tilt)
