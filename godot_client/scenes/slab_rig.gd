extends Node3D
class_name SlabRig
## Procedural 3D Pixel Holo Grading Slab Rig.
## Supports all 4 physical slab forms (35pt_standard, 130pt_relic, booklet_double, autograph_slab),
## real-time interactive mouse/gyroscope tilt, live restoration shader uniforms,
## and dynamic tabletop rainbow caustic shadow.

const CARD_SHADER := preload("res://shaders/pixel_holo_card.gdshader")
const SLAB_SHADER := preload("res://shaders/acrylic_slab.gdshader")
const CAUSTIC_SHADER := preload("res://shaders/caustic_shadow.gdshader")

const TEX_PALETTE_RAINBOW := preload("res://assets/textures/palettes/holo_rainbow_10step.png")
const TEX_PALETTE_GOLD := preload("res://assets/textures/palettes/holo_gold_8step.png")
const TEX_PALETTE_PRISMATIC := preload("res://assets/textures/palettes/holo_prismatic_12step.png")

const TEX_FOIL_MASK := preload("res://assets/textures/cards/card_holo_mask.png")
const TEX_WEAR := preload("res://assets/textures/patterns/noise_grime_crease.png")

const FACTION_CARD_TEXTURES := {
	"ember": preload("res://assets/textures/cards/card_ember_dragon.png"),
	"tide": preload("res://assets/textures/cards/card_tide_leviathan.png"),
	"verdant": preload("res://assets/textures/cards/card_verdant_treant.png"),
	"astral": preload("res://assets/textures/cards/card_astral_oracle.png"),
}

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
	# Pivot holds the tilting grading slab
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
	label_mat.albedo_color = Color(0.12, 0.12, 0.16)

	caustic_mat = ShaderMaterial.new()
	caustic_mat.shader = CAUSTIC_SHADER
	caustic_mat.set_shader_parameter("palette_tex", TEX_PALETTE_RAINBOW)

	# 1. Inner opaque matte backing plate behind the card
	slab_backplate = MeshInstance3D.new()
	var back_mat := StandardMaterial3D.new()
	back_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	back_mat.albedo_color = Color(0.16, 0.19, 0.25)
	slab_backplate.material_override = back_mat
	pivot.add_child(slab_backplate)

	# 2. Inner holographic card face
	card_quad = MeshInstance3D.new()
	card_quad.material_override = card_mat
	pivot.add_child(card_quad)

	# Optional right panel & spine for double Booklet slabs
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

	# 3. Top grading label header strip inside the slab
	label_bar = MeshInstance3D.new()
	label_bar.material_override = label_mat
	pivot.add_child(label_bar)

	# 4. Outer translucent acrylic grading slab shell
	slab_shell = MeshInstance3D.new()
	slab_shell.material_override = slab_mat
	pivot.add_child(slab_shell)

	# 5. Ground plane casting the pixel rainbow caustic shadow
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
			# Visibly thick, armored relic slab
			shell_mesh.size = Vector3(1.18, 1.72, 0.20)
			back_mesh.size = Vector3(1.06, 1.58, 0.10)
			card_mesh.size = Vector2(0.92, 1.22)
			label_mesh.size = Vector2(0.96, 0.24)
			card_quad.position = Vector3(0.0, -0.14, 0.058)
			label_bar.position = Vector3(0.0, 0.64, 0.062)
			card_mat.set_shader_parameter("parallax_depth", 0.068)
		"booklet_double":
			# Wide panoramic double-hinged gallery slab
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
			# Prestige museum autograph slab
			shell_mesh.size = Vector3(1.18, 1.74, 0.12)
			back_mesh.size = Vector3(1.06, 1.60, 0.05)
			card_mesh.size = Vector2(0.92, 1.22)
			label_mesh.size = Vector2(0.98, 0.25)
			card_quad.position = Vector3(0.0, -0.14, 0.032)
			label_bar.position = Vector3(0.0, 0.65, 0.036)
			card_mat.set_shader_parameter("parallax_depth", 0.042)
		_:
			# 35pt_standard classic sleek slab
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


func configure_card(card: Dictionary, blueprint: Dictionary, grade_key: String) -> void:
	if card.is_empty():
		return

	var faction := String(card.get("faction", "ember"))
	var holo_type := String(card.get("holo_type", "linear_rainbow_96"))
	var slab_form := String(card.get("slab_form", "35pt_standard"))
	var is_bl10 := grade_key == "BL-10"

	_apply_slab_geometry(slab_form)

	# Card face & diffraction pattern textures
	card_mat.set_shader_parameter("card_tex", FACTION_CARD_TEXTURES.get(faction, FACTION_CARD_TEXTURES["ember"]))
	card_mat.set_shader_parameter("pattern_tex", HOLO_PATTERNS.get(holo_type, HOLO_PATTERNS["linear_rainbow_96"]))
	card_mat.set_shader_parameter("u_has_autograph", slab_form == "autograph_slab")
	card_mat.set_shader_parameter("u_is_relic", slab_form == "130pt_relic")

	# Holo mode & palette selection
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

	# Slab blueprint visual styling
	var shader_preset: Dictionary = blueprint.get("shader_preset", {})
	var border_hex := String(shader_preset.get("border_hex", "#E8EEF2"))
	var caustic_int := float(shader_preset.get("caustic_intensity", 0.85))
	slab_mat.set_shader_parameter("border_tint", Color.from_string(border_hex, Color(0.91, 0.93, 0.95)))
	slab_mat.set_shader_parameter("is_black_label", is_bl10)
	caustic_mat.set_shader_parameter("caustic_intensity", caustic_int * (1.25 if is_bl10 else 1.0))

	# Top grading header color
	if is_bl10:
		label_mat.albedo_color = Color(0.08, 0.08, 0.11)
	elif grade_key == "10.0" or grade_key == "9.5" or grade_key == "9.0":
		label_mat.albedo_color = Color(0.86, 0.70, 0.24)
	elif grade_key == "Altered":
		label_mat.albedo_color = Color(0.45, 0.18, 0.18)
	else:
		label_mat.albedo_color = Color(0.76, 0.20, 0.22)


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
		# Subtle gyroscope assist on mobile devices when available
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
