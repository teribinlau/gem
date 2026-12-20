extends Control
## Interactive Multi-Tool Appraisal Counter & 「识破！」 Haggle Workbench (v1.1.0 Polish).
## Upgrades:
## - True spatial defect hotspot scanning! Sweep the lens over the actual flawed area
##   (expanded by Eagle Eye skill tree) to uncover clues, plus accessibility quick-assist toggle
## - Unique per-card pixel artwork (by_id/<card_id>.png)
## - Full AudioSynth feedback (clicks, discovery chimes, heavy 「识破！」 stamp SFX)

const LENS_SHADER := preload("res://shaders/lens_inspect.gdshader")

const TOOL_ORDER := [
	["loupe_40x", "40x 放大镜", 1],
	["raking_light", "斜角侧光灯", 2],
	["uv_365nm", "365nm 紫外灯", 3],
	["swatch_card", "初版比色卡", 4],
	["centering_ruler", "居中标尺", 5],
	["black_core_light", "黑芯透光台", 6],
	["scale_001g", "0.01g 电子秤", 0],
]

# Authentic spatial hotspot coordinates on the card UV (0..1, 0..1)
const DEFECT_HOTSPOTS := {
	"inked_edge": Vector2(0.10, 0.88),
	"edge_whitening": Vector2(0.08, 0.50),
	"silvering_edge": Vector2(0.92, 0.48),
	"corner_ding": Vector2(0.90, 0.08),
	"crease_shallow": Vector2(0.62, 0.42),
	"crease_spine": Vector2(0.50, 0.50),
	"dent_nail": Vector2(0.38, 0.58),
	"print_line": Vector2(0.62, 0.42),
	"micro_scratch": Vector2(0.50, 0.44),
	"surface_grime": Vector2(0.46, 0.52),
	"light_warp": Vector2(0.50, 0.50),
	"off_center": Vector2(0.14, 0.50),
	"reprint_spoof": Vector2(0.50, 0.14),
	"no_black_core": Vector2(0.54, 0.46),
	"blurry_rosette": Vector2(0.50, 0.40),
}

var hud_refs: Dictionary = {}
var offer: Dictionary = {}
var card_data: Dictionary = {}
var active_tool_id: String = "loupe_40x"
var detected_defects: Dictionary = {}
var measured_weight_g: float = 0.0
var scan_radius: float = 0.24

var card_rect: TextureRect
var lens_mat: ShaderMaterial
var lbl_seller_name: Label
var lbl_claim: Label
var lbl_price: Label
var lbl_patience: Label
var lbl_stamp: Label
var lbl_scale_readout: Label
var lbl_log: Label
var clue_box: VBoxContainer
var tool_buttons: Dictionary = {}
var btn_buy: Button
var btn_haggle: Button
var btn_reject: Button


func _ready() -> void:
	offer = GameState.get_visitor(GameState.active_visitor_id).duplicate(true)
	if offer.is_empty():
		get_tree().change_scene_to_file("res://scenes/main_hub.tscn")
		return
	card_data = DataRegistry.get_card(String(offer.get("card_id", "AC96-004")))
	var bonuses := GameState.get_furniture_bonuses()
	scan_radius = 0.24 + float(bonuses.get("eagle_eye_radius_bonus", 0.0))

	var std_w := float(card_data.get("standard_weight_g", 2.04))
	var defs: Array = offer.get("true_defects", [])
	measured_weight_g = std_w + (0.62 if ("wrong_weight_plastic" in defs) else 0.01)

	_build_ui()
	_configure_lens_flags()
	_select_tool("loupe_40x")
	_refresh_offer_ui()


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
	mid.add_theme_constant_override("separation", 14)
	root.add_child(mid)

	# LEFT: Customer Dialogue & 「识破！」 Stamp
	var left_p := PanelContainer.new()
	left_p.custom_minimum_size = Vector2(280, 0)
	left_p.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_PANEL_BLUE, UITheme.COL_BORDER_DARK, 3, 12))
	mid.add_child(left_p)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 10)
	left_p.add_child(lv)

	lbl_seller_name = UITheme.make_label("", UITheme.COL_GOLD, 16)
	lv.add_child(lbl_seller_name)

	var claim_box := PanelContainer.new()
	claim_box.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_CREAM, UITheme.COL_BORDER_DARK, 2, 10))
	lv.add_child(claim_box)
	lbl_claim = UITheme.make_label("", UITheme.COL_TEXT_INK, 13)
	lbl_claim.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	claim_box.add_child(lbl_claim)

	lbl_stamp = UITheme.make_label("", Color("#FF5A52"), 24)
	lbl_stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_stamp.visible = false
	lv.add_child(lbl_stamp)

	lbl_price = UITheme.make_label("", Color("#FFE484"), 18)
	lv.add_child(lbl_price)
	lbl_patience = UITheme.make_label("", UITheme.COL_TEXT_LIGHT, 13)
	lv.add_child(lbl_patience)

	lv.add_child(UITheme.make_label("已扫出破绽线索（点「指证」砍价）：", UITheme.COL_TEXT_MUTED, 12))
	clue_box = VBoxContainer.new()
	clue_box.add_theme_constant_override("separation", 6)
	clue_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(clue_box)

	# CENTER: Velvet Appraisal Mat + Interactive Hotspot Lens Card
	var center_p := PanelContainer.new()
	center_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_p.add_theme_stylebox_override("panel", UITheme.make_box(Color("#1A4338"), Color("#6C492A"), 5, 14))
	mid.add_child(center_p)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 8)
	center_p.add_child(cv)

	var card_title := UITheme.make_label("正在检验：%s（%d %s · 标准重 %.2fg）" % [
		String(card_data.get("name_cn", "")),
		int(card_data.get("year", 1996)),
		String(card_data.get("set_code", "")),
		float(card_data.get("standard_weight_g", 2.04)),
	], UITheme.COL_CREAM, 14)
	card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(card_title)

	var center_wrap := CenterContainer.new()
	center_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cv.add_child(center_wrap)

	card_rect = TextureRect.new()
	card_rect.custom_minimum_size = Vector2(288, 384)
	card_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	card_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	card_rect.texture = UITheme.get_card_texture(String(card_data.get("card_id", "AC96-004")), String(card_data.get("faction", "ember")))
	lens_mat = ShaderMaterial.new()
	lens_mat.shader = LENS_SHADER
	lens_mat.set_shader_parameter("lens_radius", clampf(scan_radius, 0.20, 0.36))
	card_rect.material = lens_mat
	card_rect.gui_input.connect(_on_card_lens_input)
	center_wrap.add_child(card_rect)

	lbl_log = UITheme.make_label("移动鼠标把镜片扫过卡面边缘、四角与中心，找出破绽热点！", Color("#AEEAD4"), 12)
	lbl_log.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cv.add_child(lbl_log)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 8)
	cv.add_child(act_row)

	btn_haggle = UITheme.make_button("继续压价 -12%", UITheme.COL_GOLD, UITheme.COL_TEXT_INK, UITheme.COL_GOLD_DARK, 8)
	btn_haggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_haggle.pressed.connect(_on_haggle)
	act_row.add_child(btn_haggle)

	btn_buy = UITheme.make_button("成交买入", UITheme.COL_TEAL, UITheme.COL_TEXT_LIGHT, UITheme.COL_BORDER_DARK, 8)
	btn_buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_buy.pressed.connect(_on_buy)
	act_row.add_child(btn_buy)

	btn_reject = UITheme.make_button("拆穿/请走", UITheme.COL_CRIMSON, UITheme.COL_TEXT_LIGHT, UITheme.COL_BORDER_DARK, 8)
	btn_reject.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_reject.pressed.connect(_on_reject)
	act_row.add_child(btn_reject)

	# RIGHT: Tool Bar & Scale Readout
	var right_p := PanelContainer.new()
	right_p.custom_minimum_size = Vector2(220, 0)
	right_p.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_PANEL_DARK, UITheme.COL_BORDER_DARK, 3, 10))
	mid.add_child(right_p)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 7)
	right_p.add_child(rv)
	rv.add_child(UITheme.make_label("鉴卡工具箱", UITheme.COL_GOLD, 15))

	for tspec in TOOL_ORDER:
		var tid := String(tspec[0])
		var tname := String(tspec[1])
		var owned: bool = tid in GameState.unlocked_tools
		var btn := UITheme.make_button(
			tname if owned else "%s (未购)" % tname,
			UITheme.COL_PANEL_BLUE if owned else Color("#3A4150"),
			UITheme.COL_TEXT_LIGHT,
			UITheme.COL_BORDER_DARK,
			6
		)
		btn.pressed.connect(func(): _on_tool_btn(tid))
		rv.add_child(btn)
		tool_buttons[tid] = btn

	var btn_assist := UITheme.make_button("辅助全卡快扫", Color("#345078"), UITheme.COL_CREAM, UITheme.COL_BORDER_DARK, 6)
	btn_assist.pressed.connect(func(): _scan_defects_with_tool(active_tool_id, Vector2(-1, -1), true))
	rv.add_child(btn_assist)

	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(sp)

	var scale_box := PanelContainer.new()
	scale_box.add_theme_stylebox_override("panel", UITheme.make_box(Color("#121A24"), Color("#4D6A8A"), 2, 8))
	rv.add_child(scale_box)
	lbl_scale_readout = UITheme.make_label("电子秤：待测", Color("#7EFFC2"), 12)
	scale_box.add_child(lbl_scale_readout)

	var btn_back := UITheme.make_button("← 返回店铺", UITheme.COL_PANEL_BLUE, UITheme.COL_TEXT_LIGHT, UITheme.COL_BORDER_DARK, 7)
	btn_back.pressed.connect(func(): AudioSynth.play_click(); get_tree().change_scene_to_file("res://scenes/main_hub.tscn"))
	rv.add_child(btn_back)


func _configure_lens_flags() -> void:
	var defs: Array = offer.get("true_defects", [])
	lens_mat.set_shader_parameter("is_pack_mode", false)
	lens_mat.set_shader_parameter("has_grime", "surface_grime" in defs)
	lens_mat.set_shader_parameter("has_crease", "crease_shallow" in defs or "crease_spine" in defs)
	lens_mat.set_shader_parameter("has_whitening", "edge_whitening" in defs or "corner_ding" in defs)
	lens_mat.set_shader_parameter("has_inked", "inked_edge" in defs)
	lens_mat.set_shader_parameter("has_print_line", "print_line" in defs)
	lens_mat.set_shader_parameter("has_off_center", "off_center" in defs)
	lens_mat.set_shader_parameter("has_reprint_spoof", "reprint_spoof" in defs)
	lens_mat.set_shader_parameter("has_blurry_rosette", "blurry_rosette" in defs)
	lens_mat.set_shader_parameter("has_no_black_core", "no_black_core" in defs)


func _on_tool_btn(tid: String) -> void:
	if tid not in GameState.unlocked_tools:
		if GameState.buy_tool(tid):
			AudioSynth.play_hit_perfect()
			lbl_log.text = "已就地购入【%s】！移动镜片扫扫卡片。" % String(DataRegistry.tools[tid]["name_cn"])
			UITheme.refresh_top_hud(hud_refs)
			_select_tool(tid)
		else:
			var cost := int(DataRegistry.tools[tid]["cost"])
			lbl_log.text = "未购买该工具（需要 %s 金币）。" % Valuation.format_gold(cost)
		return
	AudioSynth.play_click()
	_select_tool(tid)


func _select_tool(tid: String) -> void:
	active_tool_id = tid
	var mode_num := 0
	for tspec in TOOL_ORDER:
		var k := String(tspec[0])
		var owned: bool = k in GameState.unlocked_tools
		var btn: Button = tool_buttons[k]
		btn.text = String(tspec[1]) if owned else "%s (买 %s)" % [String(tspec[1]), Valuation.format_gold(int(DataRegistry.tools[k]["cost"]))]
		btn.add_theme_stylebox_override("normal", UITheme.make_box(
			UITheme.COL_TEAL if k == tid else (UITheme.COL_PANEL_BLUE if owned else Color("#3A4150")),
			UITheme.COL_GOLD if k == tid else UITheme.COL_BORDER_DARK,
			2, 6
		))
		if k == tid:
			mode_num = int(tspec[2])
	lens_mat.set_shader_parameter("tool_mode", mode_num)

	if tid == "scale_001g":
		var std_w := float(card_data.get("standard_weight_g", 2.04))
		var diff := absf(measured_weight_g - std_w)
		lbl_scale_readout.text = "电子秤：%.2fg\n标准：%.2fg %s" % [measured_weight_g, std_w, "(异常!)" if diff > 0.25 else "(正常)"]
		_scan_defects_with_tool(tid, Vector2(0.5, 0.5), true)
	else:
		lbl_log.text = "已切换【%s】，请移动鼠标扫过卡面四周与中心查找破绽！" % String(DataRegistry.tools[tid]["name_cn"])


func _on_card_lens_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		var sz := card_rect.size
		if sz.x > 1.0 and sz.y > 1.0:
			var uv := Vector2(clampf(mm.position.x / sz.x, 0.0, 1.0), clampf(mm.position.y / sz.y, 0.0, 1.0))
			lens_mat.set_shader_parameter("lens_pos", uv)
			_scan_defects_with_tool(active_tool_id, uv, false)


func _scan_defects_with_tool(tid: String, lens_uv: Vector2, force_all: bool) -> void:
	var newly_found := false
	var near_hint := false
	for did in offer.get("true_defects", []):
		var did_s := String(did)
		if detected_defects.has(did_s):
			continue
		var res := AppraisalEngine.check_tool_detects(tid, did_s, DataRegistry.defects_by_id)
		if not bool(res["detected"]):
			continue
		var hs: Vector2 = DEFECT_HOTSPOTS.get(did_s, Vector2(0.5, 0.5))
		var d_dist := lens_uv.distance_to(hs) if not force_all else 0.0
		if force_all or d_dist <= scan_radius:
			detected_defects[did_s] = true
			newly_found = true
			AudioSynth.play_hit_perfect()
			lbl_log.text = "★ 扫出破绽：【%s】！%s" % [String(res["defect_name"]), String(res["tip"])]
		elif d_dist <= scan_radius * 1.75:
			near_hint = true

	if newly_found:
		_rebuild_clue_buttons()
	elif near_hint:
		lbl_log.text = "【%s】附近似乎有微弱异常，再把镜片靠过去一点……" % String(DataRegistry.tools[tid]["name_cn"])
	elif force_all and detected_defects.is_empty():
		lbl_log.text = "【%s】未检出破绽，换其他工具试试。" % String(DataRegistry.tools[tid]["name_cn"])


func _rebuild_clue_buttons() -> void:
	for ch in clue_box.get_children():
		ch.queue_free()
	var spotted: Array = offer.get("spotted_defects", [])
	for did in detected_defects.keys():
		var d := DataRegistry.get_defect(String(did))
		var already := String(did) in spotted
		var btn := UITheme.make_button(
			"✓ 已指证：%s" % String(d["name_cn"]) if already else "指证：%s (-%d%%)" % [String(d["name_cn"]), roundi(float(d["spot_haggle_discount"]) * 100.0)],
			Color("#355B4A") if already else UITheme.COL_CRIMSON,
			UITheme.COL_TEXT_LIGHT,
			UITheme.COL_GOLD if not already else UITheme.COL_BORDER_DARK,
			6
		)
		btn.disabled = already
		var cap_did := String(did)
		btn.pressed.connect(func(): _on_spot(cap_did))
		clue_box.add_child(btn)


func _on_spot(defect_id: String) -> void:
	var res := AppraisalEngine.evaluate_spot(offer, defect_id, DataRegistry.defects_by_id)
	offer = res["offer"]
	if bool(res["ok"]):
		AudioSynth.play_spot_stamp()
		lbl_stamp.text = "【%s】" % String(res["stamp_text"])
		lbl_stamp.visible = true
		lbl_stamp.scale = Vector2(1.45, 1.45)
		create_tween().tween_property(lbl_stamp, "scale", Vector2.ONE, 0.18)
		lbl_log.text = "指证成功！报价立降 %d%% → %s 金币！" % [int(res["discount_pct"]), Valuation.format_gold(int(res["new_price"]))]
		if bool(res["is_fake"]) or bool(res["is_tampered"]):
			GameState.discovered_fakes[defect_id] = true
			GameState.save_to_disk()
	else:
		AudioSynth.play_hit_miss()
		lbl_log.text = String(res["tip"])
	_refresh_offer_ui()
	_rebuild_clue_buttons()


func _on_haggle() -> void:
	var res := AppraisalEngine.push_haggle(offer, 0.12)
	offer = res["offer"]
	if bool(res["ok"]):
		AudioSynth.play_click()
		lbl_log.text = "砍价成功！卖家松口至 %s 金币。" % Valuation.format_gold(int(res["new_price"]))
	elif String(res["reason"]) == "no_patience":
		AudioSynth.play_hit_miss()
		lbl_log.text = "卖家没耐心了，快决定买不买吧。"
	else:
		AudioSynth.play_click()
		lbl_log.text = "卖家底线很硬，只愿让步到 %s 金币。" % Valuation.format_gold(int(res["new_price"]))
	_refresh_offer_ui()


func _on_buy() -> void:
	var price := int(offer["current_price"])
	if GameState.gold < price:
		lbl_log.text = "金币不足！需要 %s 金币。" % Valuation.format_gold(price)
		return
	AudioSynth.play_click()
	GameState.gold -= price
	var inst := GameState.add_card_instance(String(offer["card_id"]), offer["true_defects"], String(offer["title"]))
	offer["completed"] = true
	offer["outcome"] = "已购入 (-%s)" % Valuation.format_gold(price)
	GameState.update_visitor(offer)
	GameState.active_card_uid = String(inst["uid"])
	GameState.save_to_disk()
	get_tree().change_scene_to_file("res://scenes/craft_workshop.tscn")


func _on_reject() -> void:
	var is_fake := bool(offer.get("known_fake", false)) or bool(offer.get("known_tampered", false))
	if is_fake:
		AudioSynth.play_bl10_fanfare()
		GameState.reputation += 25
		offer["outcome"] = "识破假货 (+25声望)"
	else:
		AudioSynth.play_click()
		offer["outcome"] = "已婉拒"
	offer["completed"] = true
	GameState.update_visitor(offer)
	GameState.save_to_disk()
	get_tree().change_scene_to_file("res://scenes/main_hub.tscn")


func _refresh_offer_ui() -> void:
	lbl_seller_name.text = String(offer.get("title", ""))
	lbl_claim.text = "「%s」" % String(offer.get("claim_text", ""))
	lbl_price.text = "当前报价：%s 金币" % Valuation.format_gold(int(offer.get("current_price", 0)))
	var pat := int(offer.get("patience", 0))
	lbl_patience.text = "卖家耐心：%s%s (%d/5)" % ["■".repeat(pat), "□".repeat(maxi(5 - pat, 0)), pat]
	btn_buy.disabled = GameState.gold < int(offer.get("current_price", 0))
	btn_haggle.disabled = pat <= 0
	UITheme.refresh_top_hud(hud_refs)
