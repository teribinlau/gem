extends Control
## Dramatic 4-Subgrade Blind Reveal Grading Ceremony.
## Sequentially flips CTR -> CRN -> EDG -> SRF, slams the final grade badge
## (culminating in Black-Gold PRISTINE 10 + POP 1 stamp!), and lets the player
## keep in Vault, inspect in 3D Museum Showcase, or sell immediately.

const SLAB_RIG_SCENE := preload("res://scenes/slab_rig.tscn")
const OUTLINE_SHADER := preload("res://shaders/pixel_outline_post.gdshader")

var report: Dictionary = {}
var card_inst: Dictionary = {}
var card_data: Dictionary = {}
var slab_rig: SlabRig

var lbl_sub_boxes: Array[Label] = []
var lbl_final_grade: Label
var lbl_pop_badge: Label
var lbl_val: Label
var btn_row: HBoxContainer


func _ready() -> void:
	report = GameState.last_grading_report
	card_inst = GameState.get_card_instance(String(report.get("card_uid", GameState.active_card_uid)))
	card_data = DataRegistry.get_card(String(card_inst.get("card_id", "AC96-002")))
	_build_ui()
	_play_reveal_sequence()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#111728")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var root := VBoxContainer.new()
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)

	var title := UITheme.make_label("PGS 盲揭评级出证仪式 · %s（工坊评分 %s）" % [
		String(card_data.get("name_cn", "")),
		String(report.get("craft_rank", "S")),
	], UITheme.COL_GOLD, 20)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(title)

	# 3D Slab Preview
	var vc := CenterContainer.new()
	vc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(vc)

	var svc := SubViewportContainer.new()
	svc.custom_minimum_size = Vector2(300, 340)
	svc.stretch = true
	svc.stretch_shrink = 2
	svc.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var omat := ShaderMaterial.new()
	omat.shader = OUTLINE_SHADER
	svc.material = omat
	vc.add_child(svc)

	var sv := SubViewport.new()
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_DISABLED
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(sv)

	slab_rig = SLAB_RIG_SCENE.instantiate()
	sv.add_child(slab_rig)
	var bp := DataRegistry.get_blueprint(String(card_inst.get("blueprint_id", "SLAB-001")))
	slab_rig.configure_card(card_data, bp, String(report.get("grade_key", "9.0")), bool(report.get("is_pop1", false)))
	slab_rig.set_condition(0.0, 0.0, 0.0, 1.0)

	# 4 Subgrade Flip Cards
	var subs_row := HBoxContainer.new()
	subs_row.alignment = BoxContainer.ALIGNMENT_CENTER
	subs_row.add_theme_constant_override("separation", 14)
	root.add_child(subs_row)

	for k_label in ["居中 CTR", "四角 CRN", "四边 EDG", "卡面 SRF"]:
		var box := PanelContainer.new()
		box.custom_minimum_size = Vector2(126, 72)
		box.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_PANEL_BLUE, UITheme.COL_GOLD, 2, 8))
		subs_row.add_child(box)
		var l := UITheme.make_label("%s\n?" % k_label, UITheme.COL_TEXT_LIGHT, 16)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
		lbl_sub_boxes.append(l)

	# Final Grade & POP 1
	lbl_final_grade = UITheme.make_label("评定中...", UITheme.COL_GOLD, 32)
	lbl_final_grade.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(lbl_final_grade)

	lbl_pop_badge = UITheme.make_label("", Color("#7EFFC2"), 15)
	lbl_pop_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(lbl_pop_badge)

	lbl_val = UITheme.make_label("", Color("#FFE484"), 18)
	lbl_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(lbl_val)

	btn_row = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	btn_row.visible = false
	root.add_child(btn_row)

	var btn_vault := UITheme.make_button("存入仓库", UITheme.COL_TEAL, UITheme.COL_TEXT_LIGHT, UITheme.COL_BORDER_DARK, 10)
	btn_vault.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/vault_view.tscn"))
	btn_row.add_child(btn_vault)

	var btn_show := UITheme.make_button("导出博物馆展示卡", UITheme.COL_GOLD, UITheme.COL_TEXT_INK, UITheme.COL_GOLD_DARK, 10)
	btn_show.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/showcase_demo.tscn"))
	btn_row.add_child(btn_show)

	var sell_price := int(report.get("valuation", 0))
	var btn_sell := UITheme.make_button("立即售出 (+%s)" % Valuation.format_gold(sell_price), UITheme.COL_CRIMSON, UITheme.COL_TEXT_LIGHT, UITheme.COL_GOLD, 10)
	btn_sell.pressed.connect(func():
		if GameState.remove_card_instance(String(card_inst["uid"])):
			GameState.gold += sell_price
		get_tree().change_scene_to_file("res://scenes/main_hub.tscn")
	)
	btn_row.add_child(btn_sell)

	var btn_hub := UITheme.make_button("返回店铺", UITheme.COL_PANEL_BLUE, UITheme.COL_TEXT_LIGHT, UITheme.COL_BORDER_DARK, 10)
	btn_hub.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main_hub.tscn"))
	btn_row.add_child(btn_hub)


func _play_reveal_sequence() -> void:
	var subs: Dictionary = report.get("subgrades", { "CTR": 9.0, "CRN": 9.0, "EDG": 9.0, "SRF": 9.0 })
	var keys := ["CTR", "CRN", "EDG", "SRF"]
	var names := ["居中 CTR", "四角 CRN", "四边 EDG", "卡面 SRF"]

	var tw := create_tween()
	for i in range(4):
		var idx := i
		tw.tween_interval(0.32)
		tw.tween_callback(func():
			AudioSynth.play_reveal_flip(idx)
			var val := float(subs.get(keys[idx], 9.0))
			lbl_sub_boxes[idx].text = "%s\n%.1f" % [names[idx], val]
			if val >= 10.0:
				lbl_sub_boxes[idx].add_theme_color_override("font_color", Color("#FFE066"))
		)
	tw.tween_interval(0.45)
	tw.tween_callback(func():
		var g_key := String(report.get("grade_key", "9.0"))
		var is_bl := bool(report.get("is_black_label", false))
		var is_pop1 := bool(report.get("is_pop1", false))
		if is_bl:
			AudioSynth.play_bl10_fanfare()
			lbl_final_grade.text = "★ PGS PRISTINE 10 黑金满十！★"
			lbl_final_grade.add_theme_color_override("font_color", Color("#FFE066"))
		elif g_key == "10.0":
			AudioSynth.play_bl10_fanfare()
			lbl_final_grade.text = "PGS GEM MINT 10！"
		elif g_key == "Altered":
			AudioSynth.play_hit_miss()
			lbl_final_grade.text = "⚠ PGS ALTERED（修毁/补边判伪）"
			lbl_final_grade.add_theme_color_override("font_color", Color("#FF6B6B"))
		else:
			AudioSynth.play_hit_perfect()
			lbl_final_grade.text = "PGS MINT %s" % g_key

		lbl_pop_badge.text = ("🏆 POP 1 — 全球首张满十存世！估值 ×1.80！" if is_pop1 else "当前同分存世量：POP %d" % int(report.get("pop_count", 1)))
		lbl_val.text = "出证估值：%s 金币" % Valuation.format_gold(int(report.get("valuation", 0)))
		btn_row.visible = true
	)
