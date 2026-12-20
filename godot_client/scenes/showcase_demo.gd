extends Control
## Phase 1 Flagship Demo: Museum-Grade 3D Pixel Holo Grading Slab Showcase.
## Features:
## - Real-time 180x240 nearest-neighbor SubViewport + 1px dark contour outline
## - Switch across all 30 original cards & 12 slab blueprints with live resonance math
## - Live restoration sliders (Grime / Crease / Whitening / Polish) + animated restore tween
## - 1-click Museum Exhibition Poster PNG export to user://exports/

const SLAB_RIG_SCENE := preload("res://scenes/slab_rig.tscn")
const OUTLINE_SHADER := preload("res://shaders/pixel_outline_post.gdshader")

const GRADE_PRESETS: PackedStringArray = ["BL-10", "10.0", "9.5", "9.0", "8.5", "7.0", "Altered"]

var slab_rig: SlabRig
var poster_panel: PanelContainer
var sv_container: SubViewportContainer
var sub_viewport: SubViewport

# Museum poster dynamic labels
var lbl_era_header: Label
var lbl_card_title: Label
var badge_panel: PanelContainer
var lbl_grade_badge: Label
var lbl_subgrades: Label
var badge_pop: PanelContainer
var lbl_pop: Label
var lbl_valuation: Label
var lbl_flavor: Label
var lbl_toast: Label

# Inspector controls
var opt_card: OptionButton
var opt_blueprint: OptionButton
var opt_grade: OptionButton
var chk_pop1: CheckButton
var chk_auto_sway: CheckButton
var sld_grime: HSlider
var sld_crease: HSlider
var sld_whitening: HSlider
var sld_polish: HSlider
var lbl_stats_detail: Label

var is_dragging_slab: bool = false


func _ready() -> void:
	if not DataRegistry.is_loaded:
		DataRegistry.load_all()
	_build_ui()
	_populate_options()
	# Sync from active Vault/Reveal card when navigated from shop loop
	var active_inst := GameState.get_card_instance(GameState.active_card_uid)
	if not active_inst.is_empty():
		var c_idx := 0
		for i in range(DataRegistry.cards.size()):
			if String(DataRegistry.cards[i]["card_id"]) == String(active_inst["card_id"]):
				c_idx = i
				break
		var b_idx := 0
		for i in range(DataRegistry.blueprints.size()):
			if String(DataRegistry.blueprints[i]["blueprint_id"]) == String(active_inst.get("blueprint_id", "SLAB-001")):
				b_idx = i
				break
		var g_idx := GRADE_PRESETS.find(String(active_inst.get("grade_key", "BL-10")))
		opt_card.select(c_idx)
		opt_blueprint.select(b_idx)
		opt_grade.select(maxi(g_idx, 0))
		chk_pop1.button_pressed = bool(active_inst.get("is_pop1", false))
	else:
		# Default hero selection: AC96-002 Ember Dragon + Molten Gold Trim + BL-10 POP 1
		opt_card.select(1)
		opt_blueprint.select(1)
		opt_grade.select(0)
		chk_pop1.button_pressed = true
	_refresh_showcase()


func _make_pixel_style(bg: Color, border: Color, border_w: int = 2, pad: int = 12) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.border_width_left = border_w
	st.border_width_right = border_w
	st.border_width_top = border_w
	st.border_width_bottom = border_w
	st.corner_radius_top_left = 0
	st.corner_radius_top_right = 0
	st.corner_radius_bottom_left = 0
	st.corner_radius_bottom_right = 0
	st.content_margin_left = pad
	st.content_margin_right = pad
	st.content_margin_top = pad
	st.content_margin_bottom = pad
	return st


func _build_ui() -> void:
	# Royal sapphire PixelForge backdrop
	var bg := ColorRect.new()
	bg.color = Color("#182E5C")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root_margin := MarginContainer.new()
	root_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_margin.add_theme_constant_override("margin_left", 20)
	root_margin.add_theme_constant_override("margin_right", 20)
	root_margin.add_theme_constant_override("margin_top", 18)
	root_margin.add_theme_constant_override("margin_bottom", 18)
	add_child(root_margin)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 20)
	root_margin.add_child(hbox)

	# =========================================================================
	# LEFT: Museum Exhibition Showcase Card (3:4 Matte Warm Poster)
	# =========================================================================
	poster_panel = PanelContainer.new()
	poster_panel.custom_minimum_size = Vector2(520, 660)
	poster_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	poster_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	poster_panel.add_theme_stylebox_override("panel", _make_pixel_style(Color("#F0ECE2"), Color("#242834"), 3, 20))
	hbox.add_child(poster_panel)

	var poster_vbox := VBoxContainer.new()
	poster_vbox.add_theme_constant_override("separation", 8)
	poster_panel.add_child(poster_vbox)

	lbl_era_header = Label.new()
	lbl_era_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_era_header.add_theme_color_override("font_color", Color("#2B3140"))
	lbl_era_header.add_theme_font_size_override("font_size", 15)
	poster_vbox.add_child(lbl_era_header)

	lbl_card_title = Label.new()
	lbl_card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_card_title.add_theme_color_override("font_color", Color("#161A24"))
	lbl_card_title.add_theme_font_size_override("font_size", 22)
	poster_vbox.add_child(lbl_card_title)

	# Grade Badge + Subgrades + POP 1 Strip
	var badge_row := HBoxContainer.new()
	badge_row.alignment = BoxContainer.ALIGNMENT_CENTER
	badge_row.add_theme_constant_override("separation", 10)
	poster_vbox.add_child(badge_row)

	badge_panel = PanelContainer.new()
	badge_panel.add_theme_stylebox_override("panel", _make_pixel_style(Color("#15161D"), Color("#E6B84C"), 2, 6))
	badge_row.add_child(badge_panel)

	lbl_grade_badge = Label.new()
	lbl_grade_badge.add_theme_color_override("font_color", Color("#F8D46A"))
	lbl_grade_badge.add_theme_font_size_override("font_size", 15)
	badge_panel.add_child(lbl_grade_badge)

	var sub_panel := PanelContainer.new()
	sub_panel.add_theme_stylebox_override("panel", _make_pixel_style(Color("#FAF7F0"), Color("#3A3F4E"), 2, 6))
	badge_row.add_child(sub_panel)

	lbl_subgrades = Label.new()
	lbl_subgrades.add_theme_color_override("font_color", Color("#222632"))
	lbl_subgrades.add_theme_font_size_override("font_size", 13)
	sub_panel.add_child(lbl_subgrades)

	badge_pop = PanelContainer.new()
	badge_pop.add_theme_stylebox_override("panel", _make_pixel_style(Color("#E8BA46"), Color("#2A2212"), 2, 6))
	badge_row.add_child(badge_pop)

	lbl_pop = Label.new()
	lbl_pop.text = "POP 1"
	lbl_pop.add_theme_color_override("font_color", Color("#1A160B"))
	lbl_pop.add_theme_font_size_override("font_size", 13)
	badge_pop.add_child(lbl_pop)

	# Low-Res 180x240 Real-Time 3D Pixel Holo Viewport (Nearest-Neighbor Upscaled!)
	var vp_center := CenterContainer.new()
	vp_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	poster_vbox.add_child(vp_center)

	sv_container = SubViewportContainer.new()
	sv_container.custom_minimum_size = Vector2(360, 440)
	sv_container.stretch = true
	sv_container.stretch_shrink = 2 # 360x440 -> internal crisp 180x220 pixel render!
	sv_container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var outline_mat := ShaderMaterial.new()
	outline_mat.shader = OUTLINE_SHADER
	sv_container.material = outline_mat
	sv_container.gui_input.connect(_on_slab_gui_input)
	vp_center.add_child(sv_container)

	sub_viewport = SubViewport.new()
	sub_viewport.transparent_bg = true
	sub_viewport.msaa_3d = Viewport.MSAA_DISABLED
	sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv_container.add_child(sub_viewport)

	slab_rig = SLAB_RIG_SCENE.instantiate()
	sub_viewport.add_child(slab_rig)

	# Footer valuation & flavor
	lbl_valuation = Label.new()
	lbl_valuation.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_valuation.add_theme_color_override("font_color", Color("#A83820"))
	lbl_valuation.add_theme_font_size_override("font_size", 18)
	poster_vbox.add_child(lbl_valuation)

	lbl_flavor = Label.new()
	lbl_flavor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_flavor.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_flavor.add_theme_color_override("font_color", Color("#4D5260"))
	lbl_flavor.add_theme_font_size_override("font_size", 13)
	poster_vbox.add_child(lbl_flavor)

	# =========================================================================
	# RIGHT: Phase 1 Inspector & Restoration Control Panel
	# =========================================================================
	var right_panel := PanelContainer.new()
	right_panel.custom_minimum_size = Vector2(410, 660)
	right_panel.add_theme_stylebox_override("panel", _make_pixel_style(Color("#203D78"), Color("#0F1C3A"), 3, 16))
	hbox.add_child(right_panel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	right_panel.add_child(rv)

	var title := Label.new()
	title.text = "《像素卡砖铺》Phase 1 · 全息砖检验台"
	title.add_theme_color_override("font_color", Color("#F8D46A"))
	title.add_theme_font_size_override("font_size", 18)
	rv.add_child(title)

	var hint := Label.new()
	hint.text = "拖动左侧 3D 评级砖赏光，或切换 30 张卡与 12 款蓝图"
	hint.add_theme_color_override("font_color", Color("#B9CEEE"))
	hint.add_theme_font_size_override("font_size", 12)
	rv.add_child(hint)

	# Card selector
	rv.add_child(_section_label("1. 选择卡牌（30 张原创《秘境纪元》）"))
	opt_card = OptionButton.new()
	opt_card.item_selected.connect(func(_i): _refresh_showcase())
	rv.add_child(opt_card)

	# Blueprint selector
	rv.add_child(_section_label("2. 卡砖封装蓝图（12 款 / 实时共鸣检测）"))
	opt_blueprint = OptionButton.new()
	opt_blueprint.item_selected.connect(func(_i): _refresh_showcase())
	rv.add_child(opt_blueprint)

	# Grade & POP row
	rv.add_child(_section_label("3. 评级状态与 POP 1 孤品标"))
	var gp_row := HBoxContainer.new()
	gp_row.add_theme_constant_override("separation", 10)
	rv.add_child(gp_row)

	opt_grade = OptionButton.new()
	opt_grade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for g in GRADE_PRESETS:
		opt_grade.add_item(g)
	opt_grade.item_selected.connect(func(_i): _refresh_showcase())
	gp_row.add_child(opt_grade)

	chk_pop1 = CheckButton.new()
	chk_pop1.text = "POP 1"
	chk_pop1.toggled.connect(func(_v): _refresh_showcase())
	gp_row.add_child(chk_pop1)

	# Restoration condition sliders
	rv.add_child(_section_label("4. 物理品相与修复实时预览（拖动看折痕/灰渍消失）"))
	sld_grime = _add_slider_row(rv, "表面油雾灰渍 (Grime)", 0.0)
	sld_crease = _add_slider_row(rv, "斜向浅折痕 (Crease)", 0.0)
	sld_whitening = _add_slider_row(rv, "边缘露白 (Whitening)", 0.0)
	sld_polish = _add_slider_row(rv, "卡面抛光星芒 (Polish)", 0.95)

	# Action Buttons Row
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	rv.add_child(btn_row)

	var btn_damage := Button.new()
	btn_damage.text = "模拟战损老卡"
	btn_damage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_damage.add_theme_stylebox_override("normal", _make_pixel_style(Color("#5C2B32"), Color("#1A0D10"), 2, 8))
	btn_damage.pressed.connect(_on_simulate_damage)
	btn_row.add_child(btn_damage)

	var btn_restore := Button.new()
	btn_restore.text = "一键复原演示"
	btn_restore.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_restore.add_theme_stylebox_override("normal", _make_pixel_style(Color("#249184"), Color("#0C3430"), 2, 8))
	btn_restore.pressed.connect(_on_animate_restore)
	btn_row.add_child(btn_restore)

	# Auto-sway & Export PNG
	chk_auto_sway = CheckButton.new()
	chk_auto_sway.text = "自动呼吸摆动赏光（取消后可用鼠标自由拖拽）"
	chk_auto_sway.button_pressed = true
	chk_auto_sway.toggled.connect(func(v): slab_rig.enable_auto_sway(v))
	rv.add_child(chk_auto_sway)

	var btn_export := Button.new()
	btn_export.text = "导出博物馆展示卡 PNG"
	btn_export.add_theme_color_override("font_color", Color("#1C1506"))
	btn_export.add_theme_stylebox_override("normal", _make_pixel_style(Color("#F2C14E"), Color("#3D2B08"), 2, 10))
	btn_export.pressed.connect(_on_export_poster_png)
	rv.add_child(btn_export)

	var nav_row := HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 8)
	rv.add_child(nav_row)

	var btn_back_hub := Button.new()
	btn_back_hub.text = "← 返回店铺"
	btn_back_hub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_back_hub.add_theme_stylebox_override("normal", _make_pixel_style(Color("#203D78"), Color("#0D1830"), 2, 8))
	btn_back_hub.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main_hub.tscn"))
	nav_row.add_child(btn_back_hub)

	var btn_to_vault := Button.new()
	btn_to_vault.text = "去仓库"
	btn_to_vault.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_to_vault.add_theme_stylebox_override("normal", _make_pixel_style(Color("#249184"), Color("#0C3430"), 2, 8))
	btn_to_vault.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/vault_view.tscn"))
	nav_row.add_child(btn_to_vault)

	# Live math detail box
	var info_box := PanelContainer.new()
	info_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_box.add_theme_stylebox_override("panel", _make_pixel_style(Color("#152952"), Color("#0D1933"), 2, 10))
	rv.add_child(info_box)

	lbl_stats_detail = Label.new()
	lbl_stats_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_stats_detail.add_theme_color_override("font_color", Color("#DCE8FA"))
	lbl_stats_detail.add_theme_font_size_override("font_size", 12)
	info_box.add_child(lbl_stats_detail)

	lbl_toast = Label.new()
	lbl_toast.add_theme_color_override("font_color", Color("#8DF2C4"))
	lbl_toast.add_theme_font_size_override("font_size", 12)
	rv.add_child(lbl_toast)


func _section_label(txt: String) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_color_override("font_color", Color("#9CC2F8"))
	l.add_theme_font_size_override("font_size", 13)
	return l


func _add_slider_row(parent: VBoxContainer, caption: String, init_val: float) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)

	var l := Label.new()
	l.text = caption
	l.custom_minimum_size = Vector2(175, 0)
	l.add_theme_color_override("font_color", Color("#E4EEFA"))
	l.add_theme_font_size_override("font_size", 12)
	row.add_child(l)

	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.02
	s.value = init_val
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.value_changed.connect(func(_v): _apply_condition_sliders())
	row.add_child(s)
	return s


func _populate_options() -> void:
	opt_card.clear()
	for c in DataRegistry.cards:
		opt_card.add_item("%s | %s (%s · %s)" % [c["card_id"], c["name_cn"], c["rarity"], c["slab_form"]])

	opt_blueprint.clear()
	for b in DataRegistry.blueprints:
		opt_blueprint.add_item("%s | %s" % [b["blueprint_id"], b["name_cn"]])


func _refresh_showcase() -> void:
	if DataRegistry.cards.is_empty() or DataRegistry.blueprints.is_empty():
		return
	var card: Dictionary = DataRegistry.cards[maxi(opt_card.selected, 0)]
	var bp: Dictionary = DataRegistry.blueprints[maxi(opt_blueprint.selected, 0)]
	var grade_key := GRADE_PRESETS[maxi(opt_grade.selected, 0)]
	var pop_count := 1 if chk_pop1.button_pressed else 42

	slab_rig.configure_card(card, bp, grade_key, chk_pop1.button_pressed and (grade_key == "10.0" or grade_key == "BL-10"))
	_apply_condition_sliders()

	# Compute live valuation
	var val_res := Valuation.calculate_value(
		card,
		DataRegistry.rarities,
		DataRegistry.grade_multipliers,
		DataRegistry.pop_multipliers,
		grade_key,
		bp,
		pop_count
	)

	var era_text := "AETHER CHRONICLES · %d %s (%s)" % [int(card["year"]), String(card["set_code"]), String(card["edition"]).to_upper()]
	lbl_era_header.text = era_text
	lbl_card_title.text = "%s  /  %s" % [card["name_cn"], card["name_en"]]

	# Badge visual update
	match grade_key:
		"BL-10":
			badge_panel.add_theme_stylebox_override("panel", _make_pixel_style(Color("#12131A"), Color("#F5C84B"), 2, 6))
			lbl_grade_badge.add_theme_color_override("font_color", Color("#F8D772"))
			lbl_grade_badge.text = "PGS PRISTINE 10"
			lbl_subgrades.text = "CTR 10 | CRN 10 | EDG 10 | SRF 10"
		"10.0":
			badge_panel.add_theme_stylebox_override("panel", _make_pixel_style(Color("#D4A12A"), Color("#2E2208"), 2, 6))
			lbl_grade_badge.add_theme_color_override("font_color", Color("#191305"))
			lbl_grade_badge.text = "PGS GEM MINT 10"
			lbl_subgrades.text = "CTR 9.5 | CRN 10 | EDG 10 | SRF 10"
		"Altered":
			badge_panel.add_theme_stylebox_override("panel", _make_pixel_style(Color("#5A2226"), Color("#F06C6C"), 2, 6))
			lbl_grade_badge.add_theme_color_override("font_color", Color("#FFD5D5"))
			lbl_grade_badge.text = "PGS ALTERED"
			lbl_subgrades.text = "修毁/人工补边判伪 (0.30x)"
		_:
			badge_panel.add_theme_stylebox_override("panel", _make_pixel_style(Color("#A82C2E"), Color("#290E10"), 2, 6))
			lbl_grade_badge.add_theme_color_override("font_color", Color("#FFF4E6"))
			lbl_grade_badge.text = "PGS MINT %s" % grade_key
			lbl_subgrades.text = "CTR %s | CRN %s | EDG %s | SRF %s" % [grade_key, grade_key, grade_key, grade_key]

	badge_pop.visible = chk_pop1.button_pressed and (grade_key == "10.0" or grade_key == "BL-10")
	lbl_valuation.text = "实时估值：%s 金币" % Valuation.format_gold(int(val_res["final_value"]))
	lbl_flavor.text = "「%s」" % String(card.get("flavor_text", ""))

	var res_mult := float(val_res["resonance_mult"])
	var res_str := "触发共鸣 ×%.2f!" % res_mult if res_mult > 1.0 else "无共鸣 (×1.00)"
	lbl_stats_detail.text = (
		"卡号：%s  |  画师：%s\n" % [card["card_id"], card["artist"]] +
		"标准克重：%.2fg  |  砖型：%s  |  闪膜：%s\n" % [float(card["standard_weight_g"]), card["slab_form"], card["holo_type"]] +
		"裸卡 G7 基价：%s  |  评级系数：×%.2f  |  POP 系数：×%.2f\n" % [Valuation.format_gold(int(val_res["raw_g7_value"])), float(val_res["grade_mult"]), float(val_res["pop_mult"])] +
		"蓝图共鸣：%s（%s）" % [res_str, bp["name_cn"]]
	)


func _apply_condition_sliders() -> void:
	if slab_rig:
		slab_rig.set_condition(sld_grime.value, sld_crease.value, sld_whitening.value, sld_polish.value)


func _on_simulate_damage() -> void:
	sld_grime.value = 0.86
	sld_crease.value = 0.92
	sld_whitening.value = 0.85
	sld_polish.value = 0.15
	opt_grade.select(5) # 7.0
	_refresh_showcase()
	lbl_toast.text = "已加载战损品相（油雾 + 浅折痕 + 白边）"


func _on_animate_restore() -> void:
	var tw := create_tween().set_parallel(true)
	tw.tween_property(sld_grime, "value", 0.0, 0.75)
	tw.tween_property(sld_crease, "value", 0.0, 1.05)
	tw.tween_property(sld_whitening, "value", 0.0, 0.90)
	tw.tween_property(sld_polish, "value", 1.0, 1.15)
	tw.chain().tween_callback(func():
		opt_grade.select(0) # BL-10!
		_refresh_showcase()
		lbl_toast.text = "修复完成：触发 PRISTINE 10 黑金满十！"
	)


func _on_slab_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			is_dragging_slab = mb.pressed
			if is_dragging_slab:
				chk_auto_sway.set_pressed_no_signal(false)
	elif event is InputEventMouseMotion and (is_dragging_slab or not chk_auto_sway.button_pressed):
		var mm := event as InputEventMouseMotion
		var sz := sv_container.size
		if sz.x > 1.0 and sz.y > 1.0:
			var nx: float = (mm.position.x / sz.x) * 2.0 - 1.0
			var ny: float = (mm.position.y / sz.y) * 2.0 - 1.0
			slab_rig.set_interactive_tilt(Vector2(nx, ny))


func _on_export_poster_png() -> void:
	var card: Dictionary = DataRegistry.cards[maxi(opt_card.selected, 0)]
	var grade_key := GRADE_PRESETS[maxi(opt_grade.selected, 0)]
	DirAccess.make_dir_recursive_absolute("user://exports")
	var full_img := get_viewport().get_texture().get_image()
	var rect := Rect2i(poster_panel.get_global_rect())
	var cropped := full_img.get_region(rect)
	var out_path := "user://exports/slab_%s_%s.png" % [card["card_id"], grade_key.replace(".", "_")]
	var err := cropped.save_png(out_path)
	if err == OK:
		lbl_toast.text = "已导出博物馆展示卡：%s" % ProjectSettings.globalize_path(out_path)
	else:
		lbl_toast.text = "导出失败（错误码 %d）" % err
