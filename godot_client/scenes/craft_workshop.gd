extends Control
## Restoration Planning & Dual-Mode Craft Workshop (v1.1.0 Polish).
## Fixes & Upgrades:
## - Enforces GameState.unlocked_blueprints gate (no free unowned legacy blueprints!)
## - Applies GameState.audio_offset_ms directly into rhythm hit timing!
## - Drives note speed & procedural AudioSynth quarter-note BPM beats from blueprint's rhythm_bpm
## - Adds Master Refiner Bench safety net (spend gold to refine non-Altered card -> 10.0 / BL-10)
## - Adds hit flash Juice feedback + AudioSynth perfect/miss chimes

const SLAB_RIG_SCENE := preload("res://scenes/slab_rig.tscn")
const OUTLINE_SHADER := preload("res://shaders/pixel_outline_post.gdshader")

const RESTORE_METHODS := [
	["dust_deacidify", "无酸防静电除尘（零风险，清油雾灰渍）"],
	["humidity_press", "恒温微湿热压平（救折痕/翘曲/暗压痕）"],
	["edge_burnish", "微距边角压实（收白边/磕角，中风险）"],
	["acrylic_micro_polish", "超细闪膜抛光（淡划痕，注意控力度）"],
]

const TOTAL_STEPS := 6

var hud_refs: Dictionary = {}
var card_inst: Dictionary = {}
var card_data: Dictionary = {}
var slab_rig: SlabRig
var available_blueprints: Array[Dictionary] = []

var opt_card_pick: OptionButton
var opt_blueprint: OptionButton
var chk_lock_bp: CheckButton
var method_checks: Dictionary = {}
var lbl_preview: Label
var lbl_mode_tag: Label
var lbl_feedback: Label
var lbl_progress: Label
var btn_master_refine: Button

var plan_box: VBoxContainer
var game_box: VBoxContainer
var track_canvas: Control
var btn_hit_orange: Button
var btn_hit_cyan: Button
var btn_slider_lock: Button

# Minigame runtime state
var is_playing: bool = false
var step_index: int = 0
var step_scores: Array[float] = []
var overpressure_faults: int = 0
var combo: int = 0
var note_pos: float = 0.0
var note_speed: float = 0.62
var current_note_type: int = 0
var slider_pos: float = 0.0
var slider_dir: float = 1.0
var furniture_bonuses: Dictionary = {}
var beat_interval_s: float = 0.6
var beat_accum: float = 0.0
var beat_count: int = 0
var flash_timer: float = 0.0
var flash_color: Color = Color.WHITE


func _ready() -> void:
	furniture_bonuses = GameState.get_furniture_bonuses()
	_build_ui()
	_populate_pickers()
	_refresh_selected_card()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = UITheme.COL_BG_NAVY
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	hud_refs = UITheme.build_top_hud(root)

	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 16)
	root.add_child(mid)

	# LEFT: Live 3D Pixel Holo Slab Preview
	var left_p := PanelContainer.new()
	left_p.custom_minimum_size = Vector2(390, 0)
	left_p.add_theme_stylebox_override("panel", UITheme.make_box(Color("#EAE3D4"), UITheme.COL_BORDER_DARK, 3, 14))
	mid.add_child(left_p)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	left_p.add_child(lv)
	lv.add_child(UITheme.make_label("修复实时预览（每命中一拍，瑕疵肉眼消退）", UITheme.COL_TEXT_INK, 13))

	var vc := CenterContainer.new()
	vc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(vc)

	var svc := SubViewportContainer.new()
	svc.custom_minimum_size = Vector2(300, 360)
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

	lbl_preview = UITheme.make_label("", Color("#3A342B"), 12)
	lbl_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lv.add_child(lbl_preview)

	# RIGHT: Plan & Active Dual-Mode Minigame
	var right_p := PanelContainer.new()
	right_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_p.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_PANEL_BLUE, UITheme.COL_BORDER_DARK, 3, 14))
	mid.add_child(right_p)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	right_p.add_child(rv)

	# --- PLAN PHASE ---
	plan_box = VBoxContainer.new()
	plan_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	plan_box.add_theme_constant_override("separation", 8)
	rv.add_child(plan_box)

	plan_box.add_child(UITheme.make_label("修复规划与已解锁蓝图（未解锁请去店铺/星尘引航获取）", UITheme.COL_GOLD, 15))
	opt_card_pick = OptionButton.new()
	opt_card_pick.item_selected.connect(func(_i): _refresh_selected_card())
	plan_box.add_child(opt_card_pick)

	plan_box.add_child(UITheme.make_label("选择已解锁封装蓝图：", UITheme.COL_TEXT_MUTED, 12))
	var bp_row := HBoxContainer.new()
	plan_box.add_child(bp_row)
	opt_blueprint = OptionButton.new()
	opt_blueprint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt_blueprint.item_selected.connect(func(_i): _update_plan_preview())
	bp_row.add_child(opt_blueprint)

	chk_lock_bp = CheckButton.new()
	chk_lock_bp.text = "锁定蓝图"
	chk_lock_bp.toggled.connect(func(v):
		if v and opt_blueprint.selected >= 0 and opt_blueprint.selected < available_blueprints.size():
			GameState.locked_blueprint_id = String(available_blueprints[opt_blueprint.selected]["blueprint_id"])
		else:
			GameState.locked_blueprint_id = ""
	)
	bp_row.add_child(chk_lock_bp)

	plan_box.add_child(UITheme.make_label("勾选修复工序：", UITheme.COL_TEXT_MUTED, 12))
	for m in RESTORE_METHODS:
		var chk := CheckBox.new()
		chk.text = String(m[1])
		chk.button_pressed = (String(m[0]) in ["dust_deacidify", "humidity_press"])
		chk.toggled.connect(func(_v): _update_plan_preview())
		plan_box.add_child(chk)
		method_checks[String(m[0])] = chk

	var mode_row := HBoxContainer.new()
	plan_box.add_child(mode_row)
	lbl_mode_tag = UITheme.make_label("", Color("#8DF2C4"), 12)
	lbl_mode_tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode_row.add_child(lbl_mode_tag)
	var btn_switch := UITheme.make_button("切换操作模式", UITheme.COL_PANEL_DARK, UITheme.COL_TEXT_LIGHT, UITheme.COL_GOLD, 6)
	btn_switch.pressed.connect(func():
		GameState.control_mode = "slider" if GameState.control_mode == "rhythm" else "rhythm"
		AudioSynth.play_click()
		_update_plan_preview()
	)
	mode_row.add_child(btn_switch)

	var cta_row := HBoxContainer.new()
	cta_row.add_theme_constant_override("separation", 8)
	plan_box.add_child(cta_row)

	var btn_start := UITheme.make_button("开始手作护理与封装 →", UITheme.COL_GOLD, UITheme.COL_TEXT_INK, UITheme.COL_GOLD_DARK, 10)
	btn_start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_start.pressed.connect(_start_craft_minigame)
	cta_row.add_child(btn_start)

	btn_master_refine = UITheme.make_button("大师精修台兜底", Color("#7A46B8"), UITheme.COL_TEXT_LIGHT, UITheme.COL_GOLD, 10)
	btn_master_refine.pressed.connect(_on_master_refine)
	cta_row.add_child(btn_master_refine)

	# --- ACTIVE MINIGAME PHASE ---
	game_box = VBoxContainer.new()
	game_box.visible = false
	game_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	game_box.add_theme_constant_override("separation", 12)
	rv.add_child(game_box)

	lbl_progress = UITheme.make_label("工序 1 / 6", UITheme.COL_GOLD, 18)
	lbl_progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_box.add_child(lbl_progress)

	track_canvas = Control.new()
	track_canvas.custom_minimum_size = Vector2(0, 120)
	track_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	track_canvas.draw.connect(_draw_minigame_track)
	game_box.add_child(track_canvas)

	lbl_feedback = UITheme.make_label("准备好了就出手！", Color("#FFE484"), 16)
	lbl_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_box.add_child(lbl_feedback)

	var key_row := HBoxContainer.new()
	key_row.add_theme_constant_override("separation", 14)
	game_box.add_child(key_row)

	btn_hit_orange = UITheme.make_button("橙键 [A] · 热压/压实", Color("#E06D2A"), Color("#FFFFFF"), UITheme.COL_GOLD, 14)
	btn_hit_orange.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_hit_orange.pressed.connect(func(): _on_rhythm_hit(0))
	key_row.add_child(btn_hit_orange)

	btn_hit_cyan = UITheme.make_button("青键 [L] · 擦拭/对齐", Color("#26A6A6"), Color("#FFFFFF"), UITheme.COL_GOLD, 14)
	btn_hit_cyan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_hit_cyan.pressed.connect(func(): _on_rhythm_hit(1))
	key_row.add_child(btn_hit_cyan)

	btn_slider_lock = UITheme.make_button("锁定当前校准位置 [SPACE / 点击]", UITheme.COL_GOLD, UITheme.COL_TEXT_INK, UITheme.COL_GOLD_DARK, 14)
	btn_slider_lock.pressed.connect(_on_slider_lock)
	game_box.add_child(btn_slider_lock)

	UITheme.build_nav_bar(root, "craft", self)


func _populate_pickers() -> void:
	opt_card_pick.clear()
	var sel_idx := 0
	for i in range(GameState.inventory_cards.size()):
		var inst := GameState.inventory_cards[i]
		var c := DataRegistry.get_card(String(inst["card_id"]))
		opt_card_pick.add_item("%s | %s (%s · %s)" % [inst["uid"], c.get("name_cn", ""), inst["grade_key"], "已封砖" if inst["is_slabbed"] else "裸卡"])
		if String(inst["uid"]) == GameState.active_card_uid:
			sel_idx = i
	if opt_card_pick.item_count > 0:
		opt_card_pick.select(sel_idx)

	# Strictly gate blueprint selector to GameState.unlocked_blueprints!
	opt_blueprint.clear()
	available_blueprints.clear()
	var bp_sel := 0
	for b in DataRegistry.blueprints:
		var bid := String(b["blueprint_id"])
		if bid in GameState.unlocked_blueprints:
			var idx := available_blueprints.size()
			available_blueprints.append(b)
			opt_blueprint.add_item("%s | %s (BPM %d)" % [bid, b["name_cn"], int(b.get("rhythm_bpm", 96))])
			if GameState.locked_blueprint_id != "" and bid == GameState.locked_blueprint_id:
				bp_sel = idx
				chk_lock_bp.set_pressed_no_signal(true)
	if opt_blueprint.item_count > 0:
		opt_blueprint.select(bp_sel)


func _selected_blueprint() -> Dictionary:
	if available_blueprints.is_empty():
		return DataRegistry.get_blueprint("SLAB-001")
	return available_blueprints[clampi(opt_blueprint.selected, 0, available_blueprints.size() - 1)]


func _refresh_selected_card() -> void:
	if GameState.inventory_cards.is_empty():
		lbl_preview.text = "仓库暂无卡牌，请先去店铺收卡或翻旧货箱！"
		btn_master_refine.disabled = true
		return
	var idx := clampi(opt_card_pick.selected, 0, GameState.inventory_cards.size() - 1)
	card_inst = GameState.inventory_cards[idx]
	GameState.active_card_uid = String(card_inst["uid"])
	card_data = DataRegistry.get_card(String(card_inst["card_id"]))
	_update_plan_preview()


func _chosen_methods() -> Array[String]:
	var arr: Array[String] = []
	for k in method_checks.keys():
		if (method_checks[k] as CheckBox).button_pressed:
			arr.append(String(k))
	return arr


func _update_plan_preview() -> void:
	if card_data.is_empty():
		return
	var bp := _selected_blueprint()
	slab_rig.configure_card(card_data, bp, String(card_inst.get("grade_key", "8.0")), bool(card_inst.get("is_pop1", false)))

	var defs: Array = card_inst.get("defects", [])
	slab_rig.set_condition(
		0.82 if ("surface_grime" in defs) else 0.05,
		0.88 if ("crease_shallow" in defs or "crease_spine" in defs) else 0.0,
		0.80 if ("edge_whitening" in defs or "corner_ding" in defs) else 0.0,
		0.35
	)

	var methods := _chosen_methods()
	var risk := GradingEngine.calculate_altered_risk(defs, methods, DataRegistry.defects_by_id, float(furniture_bonuses["altered_reduction_pct"]))
	var res_m := Valuation.get_resonance_multiplier(card_data, bp)
	var def_names: PackedStringArray = []
	for did in defs:
		var d := DataRegistry.get_defect(String(did))
		def_names.append(String(d.get("name_cn", did)))

	lbl_preview.text = (
		"当前破绽：%s\n" % (", ".join(def_names) if not def_names.is_empty() else "无明显瑕疵（满十胚子！）") +
		"美学共鸣：×%.2f  |  预估修毁 Altered 风险：%.1f%%（设备+稳手已减免 %.0f%%）\n" % [
			res_m, risk * 100.0, float(furniture_bonuses["altered_reduction_pct"])
		] +
		"已解锁蓝图：%d / %d（更多请去店铺购买或星尘引航抽取）" % [available_blueprints.size(), DataRegistry.blueprints.size()]
	)
	if GameState.control_mode == "rhythm":
		lbl_mode_tag.text = "【节奏音游】BPM %d · 校准 %+dms · 金线 +%.0f%%" % [
			int(bp.get("rhythm_bpm", 96)), GameState.audio_offset_ms, float(furniture_bonuses["rhythm_gold_line_pct"])
		]
	else:
		lbl_mode_tag.text = "【舒缓滑条】零压力稳拿高分 · 绿区 +%.0f%%" % float(furniture_bonuses["slider_zone_pct"])

	var fee := GameState.get_master_refine_cost(card_inst)
	var cur_g := String(card_inst.get("grade_key", "7.0"))
	btn_master_refine.text = "大师精修 (%s→%s)" % [Valuation.format_gold(fee), "BL-10" if cur_g == "10.0" else "10.0"]
	btn_master_refine.disabled = (cur_g == "Altered" or cur_g == "BL-10" or GameState.gold < fee)


func _on_master_refine() -> void:
	var res := GameState.master_refine_card(String(card_inst["uid"]))
	if bool(res.get("ok", false)):
		AudioSynth.play_bl10_fanfare()
		var upd: Dictionary = res["card"]
		GameState.last_grading_report = {
			"card_uid": String(upd["uid"]),
			"craft_rank": "大师精修",
			"quality_score": 1.05,
			"grade_key": String(upd["grade_key"]),
			"is_black_label": String(upd["grade_key"]) == "BL-10",
			"subgrades": upd["subgrades"],
			"pop_count": int(upd["pop_count"]),
			"is_pop1": bool(upd["is_pop1"]),
			"valuation": GameState.get_card_valuation(upd),
		}
		get_tree().change_scene_to_file("res://scenes/grading_reveal.tscn")
	else:
		AudioSynth.play_hit_miss()
		lbl_preview.text = "无法精修（可能金币不足、已达满十或为 Altered 判伪卡）。"


func _start_craft_minigame() -> void:
	if card_data.is_empty():
		return
	var bp := _selected_blueprint()
	var bpm := float(bp.get("rhythm_bpm", 96))
	beat_interval_s = 60.0 / maxf(bpm, 60.0)
	note_speed = clampf(bpm / 155.0, 0.52, 0.86)
	beat_accum = 0.0
	beat_count = 0

	plan_box.visible = false
	game_box.visible = true
	is_playing = true
	step_index = 0
	step_scores.clear()
	overpressure_faults = 0
	combo = 0
	note_pos = 0.0
	current_note_type = 0
	slider_pos = 0.05
	slider_dir = 1.0
	flash_timer = 0.0

	var is_r := GameState.control_mode == "rhythm"
	btn_hit_orange.visible = is_r
	btn_hit_cyan.visible = is_r
	btn_slider_lock.visible = not is_r
	lbl_feedback.text = "听鼓点！音符到金线按 [A 橙 / L 青]（BPM %d）" % int(bpm) if is_r else "游标滑入绿区时按 [Space / 点击]！"
	lbl_progress.text = "工序 1 / %d" % TOTAL_STEPS


func _process(delta: float) -> void:
	if not is_playing:
		return
	if flash_timer > 0.0:
		flash_timer = maxf(flash_timer - delta, 0.0)

	if GameState.control_mode == "rhythm":
		beat_accum += delta
		if beat_accum >= beat_interval_s:
			beat_accum -= beat_interval_s
			beat_count += 1
			AudioSynth.play_beat_tick((beat_count % 4) == 1)
		note_pos += delta * note_speed
		if note_pos >= 1.05:
			_record_step(0.15, "MISS", true)
	else:
		var slow := 1.0 - clampf(float(furniture_bonuses["slider_slow_pct"]) / 100.0, 0.0, 0.48)
		slider_pos += delta * 1.15 * slow * slider_dir
		if slider_pos >= 1.0:
			slider_pos = 1.0
			slider_dir = -1.0
		elif slider_pos <= 0.0:
			slider_pos = 0.0
			slider_dir = 1.0
	track_canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not is_playing or not (event is InputEventKey):
		return
	var ke := event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	if GameState.control_mode == "rhythm":
		if ke.keycode == KEY_A or ke.keycode == KEY_Z:
			_on_rhythm_hit(0)
		elif ke.keycode == KEY_L or ke.keycode == KEY_X:
			_on_rhythm_hit(1)
	elif ke.keycode == KEY_SPACE:
		_on_slider_lock()


func _on_rhythm_hit(key_type: int) -> void:
	if not is_playing:
		return
	var target_pos := 0.72
	# Apply player's Bluetooth audio calibration offset directly to timing window!
	var delta_ms := ((note_pos - target_pos) / maxf(note_speed, 0.1)) * 1000.0 + float(GameState.audio_offset_ms)
	var line_bonus := 1.0 + float(furniture_bonuses["rhythm_gold_line_pct"]) / 100.0
	var perf_ms := (55.0 + float(furniture_bonuses["perfect_ms_bonus"])) * line_bonus
	var good_ms := 145.0 * line_bonus
	var j := CraftSession.judge_note_hit(delta_ms, perf_ms, good_ms)
	if key_type != current_note_type:
		j = { "grade": "WRONG KEY", "score": 0.25, "is_fault": true }
	_record_step(float(j["score"]), String(j["grade"]), bool(j["is_fault"]))


func _on_slider_lock() -> void:
	if not is_playing:
		return
	var half_w := 0.14 * (1.0 + float(furniture_bonuses["slider_zone_pct"]) / 100.0)
	var j := CraftSession.judge_slider_stop(slider_pos, 0.50, half_w)
	_record_step(float(j["score"]), String(j["grade"]), bool(j["is_fault"]))


func _record_step(score: float, label: String, is_fault: bool) -> void:
	step_scores.append(score)
	if is_fault:
		overpressure_faults += 1
		combo = 0
		flash_color = Color("#FF4A4A")
		AudioSynth.play_hit_miss()
	else:
		combo += 1
		flash_color = Color("#FFE066") if score >= 0.90 else Color("#5CE6B4")
		AudioSynth.play_hit_perfect()
	flash_timer = 0.16
	step_index += 1
	var prog := float(step_index) / float(TOTAL_STEPS)
	slab_rig.set_condition(0.8 * (1.0 - prog), 0.85 * (1.0 - prog), 0.75 * (1.0 - prog), 0.35 + 0.65 * prog)
	lbl_feedback.text = "%s！（连击 %d）" % [label, combo]

	if step_index >= TOTAL_STEPS:
		_finish_craft()
	else:
		lbl_progress.text = "工序 %d / %d" % [step_index + 1, TOTAL_STEPS]
		note_pos = 0.0
		current_note_type = step_index % 2


func _finish_craft() -> void:
	is_playing = false
	var craft_res := CraftSession.build_craft_result(step_scores, overpressure_faults, GameState.control_mode)
	var bp := _selected_blueprint()
	var roll := randf()
	var grade_res := GradingEngine.apply_restoration_and_grade(
		card_inst.get("defects", []),
		_chosen_methods(),
		DataRegistry.defects_by_id,
		float(craft_res["quality_score"]),
		GameState.control_mode,
		float(furniture_bonuses["altered_reduction_pct"]),
		overpressure_faults,
		roll
	)

	var g_key := String(grade_res["grade_key"])
	var pop_c := GameState.register_pop(String(card_inst["card_id"]), g_key)

	var upd := card_inst.duplicate(true)
	upd["subgrades"] = grade_res["subgrades"]
	upd["grade_key"] = g_key
	upd["is_slabbed"] = true
	upd["blueprint_id"] = String(bp["blueprint_id"])
	upd["pop_count"] = pop_c
	upd["is_pop1"] = (pop_c == 1 and (g_key == "10.0" or g_key == "BL-10"))
	if g_key != "Altered":
		upd["defects"] = []
	GameState.update_card_instance(upd)
	GameState.active_card_uid = String(upd["uid"])
	GameState.reputation += 35 if g_key == "BL-10" else (15 if g_key == "10.0" else 5)
	GameState.save_to_disk()
	GameState.last_grading_report = {
		"card_uid": String(upd["uid"]),
		"craft_rank": String(craft_res["rank_label"]),
		"quality_score": float(craft_res["quality_score"]),
		"grade_key": g_key,
		"is_black_label": bool(grade_res["is_black_label"]),
		"subgrades": grade_res["subgrades"],
		"pop_count": pop_c,
		"is_pop1": bool(upd["is_pop1"]),
		"valuation": GameState.get_card_valuation(upd),
	}
	get_tree().change_scene_to_file("res://scenes/grading_reveal.tscn")


func _draw_minigame_track() -> void:
	var w := track_canvas.size.x
	var h := track_canvas.size.y
	track_canvas.draw_rect(Rect2(0, 0, w, h), Color("#10203E"), true)
	if flash_timer > 0.0:
		var fc := flash_color
		fc.a = clampf(flash_timer * 2.5, 0.0, 0.38)
		track_canvas.draw_rect(Rect2(2, 2, w - 4, h - 4), fc, true)
	track_canvas.draw_rect(Rect2(0, 0, w, h), UITheme.COL_GOLD, false, 2.0)

	if GameState.control_mode == "rhythm":
		var line_x := w * 0.72
		var zone_w := w * 0.08 * (1.0 + float(furniture_bonuses["rhythm_gold_line_pct"]) / 100.0)
		track_canvas.draw_rect(Rect2(line_x - zone_w * 0.5, 8, zone_w, h - 16), Color(0.96, 0.78, 0.28, 0.28), true)
		track_canvas.draw_line(Vector2(line_x, 6), Vector2(line_x, h - 6), UITheme.COL_GOLD, 4.0)

		var note_x := w * note_pos
		var ncol := Color("#FF8838") if current_note_type == 0 else Color("#3CE8E0")
		track_canvas.draw_rect(Rect2(note_x - 18, h * 0.5 - 28, 36, 56), ncol, true)
		track_canvas.draw_rect(Rect2(note_x - 18, h * 0.5 - 28, 36, 56), Color("#FFFFFF"), false, 3.0)
	else:
		var half_w := 0.14 * (1.0 + float(furniture_bonuses["slider_zone_pct"]) / 100.0)
		track_canvas.draw_rect(Rect2(w * (0.50 - half_w), 16, w * half_w * 2.0, h - 32), Color(0.24, 0.74, 0.48, 0.45), true)
		track_canvas.draw_rect(Rect2(w * (0.50 - half_w * 0.45), 16, w * half_w * 0.9, h - 32), Color(0.45, 0.98, 0.65, 0.55), true)
		var cx := w * slider_pos
		track_canvas.draw_rect(Rect2(cx - 6, 8, 12, h - 16), UITheme.COL_GOLD, true)
