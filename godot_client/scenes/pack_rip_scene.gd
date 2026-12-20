extends Control
## Vintage Sealed Pack Weighing, UV Anti-Reseal Check & Foil Tear Reveal.
## 3 packs placed on mat: 1 guaranteed heavy pack, 1 light pack, 1 resealed trap.
## Players inspect with UV lamp & 0.01g scale, buy a pack, tear along the seal,
## and flip 5 cards with a dramatic final hit slot!

const LENS_SHADER := preload("res://shaders/lens_inspect.gdshader")
const TEX_PACK_96 := preload("res://assets/textures/packs/pack_gen96.png")
const TEX_PACK_99 := preload("res://assets/textures/packs/pack_wyr99.png")
const FACTION_TEXTURES := {
	"ember": preload("res://assets/textures/cards/card_ember_dragon.png"),
	"tide": preload("res://assets/textures/cards/card_tide_leviathan.png"),
	"verdant": preload("res://assets/textures/cards/card_verdant_treant.png"),
	"astral": preload("res://assets/textures/cards/card_astral_oracle.png"),
}

var hud_refs: Dictionary = {}
var pack_cfg: Dictionary = {}
var packs: Array[Dictionary] = []
var selected_idx: int = 0
var uv_mode: bool = false
var torn_stage: bool = false
var pulled_instances: Array[Dictionary] = []
var revealed_count: int = 0
var rng := RandomNumberGenerator.new()

var stage_box: VBoxContainer
var lbl_status: Label
var lbl_scale: Label
var pack_cards_row: HBoxContainer
var btn_uv: Button
var btn_weigh: Button
var btn_buy: Button
var btn_spot_reseal: Button
var rip_slider: HSlider
var reveal_grid: HBoxContainer
var tear_panel: VBoxContainer
var pick_panel: VBoxContainer


func _ready() -> void:
	rng.randomize()
	pack_cfg = GameState.active_pack_cfg
	if pack_cfg.is_empty():
		pack_cfg = DataRegistry.sealed_packs[0]
	_generate_three_packs()
	_build_ui()
	_refresh_packs_ui()


func _generate_three_packs() -> void:
	packs.clear()
	# Guarantee 1 resealed trap, 1 true heavy pack, 1 true light pack (shuffled!)
	var heavy_p := PackWeigher.generate_sealed_pack(pack_cfg, rng, false)
	heavy_p["is_heavy"] = true
	heavy_p["measured_weight_g"] = roundf(PackWeigher.sample_gaussian(rng, float(pack_cfg["heavy_weight_mean_g"]), float(pack_cfg["weight_noise_std_g"])) * 100.0) / 100.0

	var light_p := PackWeigher.generate_sealed_pack(pack_cfg, rng, false)
	light_p["is_heavy"] = false
	light_p["measured_weight_g"] = roundf(PackWeigher.sample_gaussian(rng, float(pack_cfg["light_weight_mean_g"]), float(pack_cfg["weight_noise_std_g"])) * 100.0) / 100.0

	var resealed_p := PackWeigher.generate_sealed_pack(pack_cfg, rng, true)
	resealed_p["measured_weight_g"] = roundf(PackWeigher.sample_gaussian(rng, float(pack_cfg["heavy_weight_mean_g"]) - 0.04, 0.08) * 100.0) / 100.0

	var arr := [heavy_p, light_p, resealed_p]
	arr.shuffle()
	for i in range(arr.size()):
		var p: Dictionary = arr[i]
		p["label"] = ["A 包", "B 包", "C 包"][i]
		p["weighed"] = false
		p["uv_checked"] = false
		p["spotted_reseal"] = false
		packs.append(p)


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
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)

	hud_refs = UITheme.build_top_hud(root)

	var main_p := PanelContainer.new()
	main_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_p.add_theme_stylebox_override("panel", UITheme.make_box(Color("#1A4338"), Color("#6C492A"), 4, 16))
	root.add_child(main_p)

	stage_box = VBoxContainer.new()
	stage_box.add_theme_constant_override("separation", 12)
	main_p.add_child(stage_box)

	var title := UITheme.make_label("老吴的古董盲包摊 · %s（进价 %s）" % [
		String(pack_cfg["name_cn"]),
		Valuation.format_gold(int(pack_cfg["wholesale_price"])),
	], UITheme.COL_GOLD, 18)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage_box.add_child(title)

	# --- PICK & WEIGH STAGE ---
	pick_panel = VBoxContainer.new()
	pick_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pick_panel.add_theme_constant_override("separation", 12)
	stage_box.add_child(pick_panel)

	pack_cards_row = HBoxContainer.new()
	pack_cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	pack_cards_row.add_theme_constant_override("separation", 24)
	pack_cards_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pick_panel.add_child(pack_cards_row)

	var tools_row := HBoxContainer.new()
	tools_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tools_row.add_theme_constant_override("separation", 10)
	pick_panel.add_child(tools_row)

	btn_uv = UITheme.make_button("开启 365nm 紫外查重封", UITheme.COL_PANEL_BLUE, UITheme.COL_TEXT_LIGHT, UITheme.COL_BORDER_DARK, 8)
	btn_uv.pressed.connect(_on_toggle_uv)
	tools_row.add_child(btn_uv)

	btn_weigh = UITheme.make_button("放上 0.01g 电子秤", UITheme.COL_PANEL_BLUE, UITheme.COL_TEXT_LIGHT, UITheme.COL_BORDER_DARK, 8)
	btn_weigh.pressed.connect(_on_weigh_selected)
	tools_row.add_child(btn_weigh)

	btn_spot_reseal = UITheme.make_button("指证重封假包 (-20%折扣)", UITheme.COL_CRIMSON, UITheme.COL_TEXT_LIGHT, UITheme.COL_GOLD, 8)
	btn_spot_reseal.pressed.connect(_on_spot_reseal)
	btn_spot_reseal.visible = false
	tools_row.add_child(btn_spot_reseal)

	btn_buy = UITheme.make_button("买下所选卡包并亲手撕包！", UITheme.COL_GOLD, UITheme.COL_TEXT_INK, UITheme.COL_GOLD_DARK, 8)
	btn_buy.pressed.connect(_on_buy_pack)
	tools_row.add_child(btn_buy)

	lbl_scale = UITheme.make_label("电子秤读数：--.-- g（提示：轻包均值 %.2fg / 重包均值 %.2fg）" % [
		float(pack_cfg["light_weight_mean_g"]),
		float(pack_cfg["heavy_weight_mean_g"]),
	], Color("#7EFFC2"), 14)
	lbl_scale.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pick_panel.add_child(lbl_scale)

	# --- TEAR & REVEAL STAGE ---
	tear_panel = VBoxContainer.new()
	tear_panel.visible = false
	tear_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tear_panel.add_theme_constant_override("separation", 12)
	stage_box.add_child(tear_panel)

	var tear_tip := UITheme.make_label("向右拖动滑条，沿虚线撕开银箔封口！", UITheme.COL_GOLD, 16)
	tear_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tear_panel.add_child(tear_tip)

	rip_slider = HSlider.new()
	rip_slider.min_value = 0.0
	rip_slider.max_value = 100.0
	rip_slider.step = 2.0
	rip_slider.custom_minimum_size = Vector2(460, 28)
	rip_slider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rip_slider.value_changed.connect(_on_rip_slider_changed)
	tear_panel.add_child(rip_slider)

	reveal_grid = HBoxContainer.new()
	reveal_grid.alignment = BoxContainer.ALIGNMENT_CENTER
	reveal_grid.add_theme_constant_override("separation", 12)
	reveal_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tear_panel.add_child(reveal_grid)

	var after_row := HBoxContainer.new()
	after_row.alignment = BoxContainer.ALIGNMENT_CENTER
	after_row.add_theme_constant_override("separation", 12)
	tear_panel.add_child(after_row)

	var btn_craft_hit := UITheme.make_button("把最稀有出货送去工坊修评 →", UITheme.COL_GOLD, UITheme.COL_TEXT_INK, UITheme.COL_GOLD_DARK, 8)
	btn_craft_hit.pressed.connect(func():
		if not pulled_instances.is_empty():
			GameState.active_card_uid = String(pulled_instances[pulled_instances.size() - 1]["uid"])
			get_tree().change_scene_to_file("res://scenes/craft_workshop.tscn")
	)
	after_row.add_child(btn_craft_hit)

	var btn_back := UITheme.make_button("返回店铺", UITheme.COL_PANEL_BLUE, UITheme.COL_TEXT_LIGHT, UITheme.COL_BORDER_DARK, 8)
	btn_back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main_hub.tscn"))
	after_row.add_child(btn_back)

	lbl_status = UITheme.make_label("先点击 A / B / C 选中卡包，用紫光灯查封口胶痕、电子秤挑重包！", Color("#AEEAD4"), 13)
	lbl_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage_box.add_child(lbl_status)


func _refresh_packs_ui() -> void:
	for ch in pack_cards_row.get_children():
		ch.queue_free()

	var tex: Texture2D = TEX_PACK_99 if String(pack_cfg["pack_id"]).find("WYR99") >= 0 else TEX_PACK_96
	for i in range(packs.size()):
		var p := packs[i]
		var is_sel := (i == selected_idx)
		var card_box := PanelContainer.new()
		card_box.add_theme_stylebox_override("panel", UITheme.make_box(
			Color("#27594B") if is_sel else Color("#16382E"),
			UITheme.COL_GOLD if is_sel else UITheme.COL_BORDER_DARK,
			3 if is_sel else 2,
			12
		))
		pack_cards_row.add_child(card_box)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 6)
		card_box.add_child(vb)

		var lbl_name := UITheme.make_label(String(p["label"]), UITheme.COL_GOLD if is_sel else UITheme.COL_CREAM, 15)
		lbl_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(lbl_name)

		var tr := TextureRect.new()
		tr.texture = tex
		tr.custom_minimum_size = Vector2(140, 217)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var mat := ShaderMaterial.new()
		mat.shader = LENS_SHADER
		mat.set_shader_parameter("is_pack_mode", true)
		mat.set_shader_parameter("tool_mode", 3 if (uv_mode and is_sel) else 0)
		mat.set_shader_parameter("lens_pos", Vector2(0.5, 0.14))
		mat.set_shader_parameter("lens_radius", 0.36)
		mat.set_shader_parameter("has_resealed_glue", bool(p["is_resealed"]))
		tr.material = mat
		vb.add_child(tr)

		var info := "已称：%.2fg" % float(p["measured_weight_g"]) if bool(p["weighed"]) else "未称重"
		if bool(p["spotted_reseal"]):
			info = "已识破：重封假包！"
		elif bool(p["uv_checked"]) and bool(p["is_resealed"]):
			info += " | UV 荧光胶迹!"
		elif bool(p["uv_checked"]):
			info += " | 封口干净"
		var l_info := UITheme.make_label(info, Color("#FFE484") if bool(p["uv_checked"]) and bool(p["is_resealed"]) else UITheme.COL_TEXT_LIGHT, 12)
		l_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(l_info)

		var btn_sel := UITheme.make_button("选中" if not is_sel else "当前选中", UITheme.COL_TEAL if is_sel else UITheme.COL_PANEL_BLUE, UITheme.COL_TEXT_LIGHT, UITheme.COL_BORDER_DARK, 5)
		var idx_cap := i
		btn_sel.pressed.connect(func():
			selected_idx = idx_cap
			_refresh_packs_ui()
		)
		vb.add_child(btn_sel)

	var sel := packs[selected_idx]
	btn_spot_reseal.visible = bool(sel["uv_checked"]) and bool(sel["is_resealed"]) and not bool(sel["spotted_reseal"])
	btn_buy.text = "买下 %s（%s）并撕包！" % [String(sel["label"]), Valuation.format_gold(_current_pack_price())]
	btn_buy.disabled = GameState.gold < _current_pack_price()


func _current_pack_price() -> int:
	var base := int(pack_cfg["wholesale_price"])
	for p in packs:
		if bool(p["spotted_reseal"]):
			return roundi(float(base) * 0.80)
	return base


func _on_toggle_uv() -> void:
	if "uv_365nm" not in GameState.unlocked_tools:
		if not GameState.buy_tool("uv_365nm"):
			lbl_status.text = "需要购买【365nm 紫外灯】（450 金币）才能查封口胶痕！"
			return
		UITheme.refresh_top_hud(hud_refs)
	uv_mode = true
	var sel := packs[selected_idx]
	sel["uv_checked"] = true
	packs[selected_idx] = sel
	if bool(sel["is_resealed"]):
		lbl_status.text = "⚠️ 警报！【%s】顶部封口在紫光灯下发出刺眼荧光胶迹——热风枪重封假包！" % String(sel["label"])
	else:
		lbl_status.text = "【%s】封口无荧光胶迹，确认原厂封装。" % String(sel["label"])
	_refresh_packs_ui()


func _on_weigh_selected() -> void:
	if "scale_001g" not in GameState.unlocked_tools:
		if not GameState.buy_tool("scale_001g"):
			lbl_status.text = "需要购买【0.01g 精密电子秤】（800 金币）才能精确称重！"
			return
		UITheme.refresh_top_hud(hud_refs)
	var sel := packs[selected_idx]
	sel["weighed"] = true
	packs[selected_idx] = sel
	var w := float(sel["measured_weight_g"])
	var threshold := (float(pack_cfg["light_weight_mean_g"]) + float(pack_cfg["heavy_weight_mean_g"])) * 0.5
	lbl_scale.text = "%s 电子秤读数：%.2fg  （%s）" % [
		String(sel["label"]), w, "偏重！疑似含全息闪卡！" if w >= threshold else "偏轻，可能为空包"
	]
	lbl_status.text = "注意：重封假包也可能故意塞重卡骗秤，务必先照紫光灯！"
	_refresh_packs_ui()


func _on_spot_reseal() -> void:
	var sel := packs[selected_idx]
	sel["spotted_reseal"] = true
	packs[selected_idx] = sel
	GameState.discovered_fakes["resealed_pack_origin"] = true
	GameState.reputation += 20
	GameState.save_to_disk()
	AudioSynth.play_spot_stamp()
	lbl_status.text = "【识破重封！】老吴尴尬收回 %s，其余两包立享 8 折（%s）并获声望 +20！" % [
		String(sel["label"]), Valuation.format_gold(_current_pack_price())
	]
	UITheme.refresh_top_hud(hud_refs)
	_refresh_packs_ui()


func _on_buy_pack() -> void:
	var price := _current_pack_price()
	if GameState.gold < price:
		lbl_status.text = "金币不足！"
		return
	AudioSynth.play_click()
	var sel := packs[selected_idx]
	GameState.gold -= price
	var v := GameState.get_visitor(GameState.active_visitor_id)
	if not v.is_empty():
		v["completed"] = true
		v["outcome"] = "购买 %s (-%s)" % [String(sel["label"]), Valuation.format_gold(price)]
		GameState.update_visitor(v)

	# Roll 5 cards: 4 bulk + 1 hit slot!
	pulled_instances.clear()
	var set_code := "WYR99" if String(pack_cfg["pack_id"]).find("WYR99") >= 0 else "GEN96"
	var bulk_pool: Array = []
	for c in DataRegistry.cards:
		if String(c["set_code"]) == set_code and String(c["rarity"]) in ["C", "R", "RH"]:
			bulk_pool.append(c)
	if bulk_pool.is_empty():
		bulk_pool = DataRegistry.cards.slice(0, 6)

	for _i in range(4):
		var bc: Dictionary = bulk_pool[rng.randi_range(0, bulk_pool.size() - 1)]
		var defs := ["surface_grime"] if rng.randf() < 0.5 else []
		pulled_instances.append(GameState.add_card_instance(String(bc["card_id"]), defs, "盲包开出"))

	# Hit Slot #5
	var hit_rar := PackWeigher.roll_hit_rarity(pack_cfg, bool(sel["is_heavy"]), bool(sel["is_resealed"]), rng)
	var hit_card: Dictionary = {}
	if hit_rar == "GRAIL_MISPRINT":
		hit_card = DataRegistry.get_card("ACG-027")
	else:
		var hpool: Array = []
		for c in DataRegistry.cards:
			if String(c["set_code"]) == set_code and String(c["rarity"]) == hit_rar:
				hpool.append(c)
		if hpool.is_empty():
			for c in DataRegistry.cards:
				if String(c["rarity"]) == "H":
					hpool.append(c)
		hit_card = hpool[rng.randi_range(0, hpool.size() - 1)]
	var h_defs := ["crease_shallow"] if (rng.randf() < 0.55 and bool(sel["is_heavy"])) else ["surface_grime"]
	pulled_instances.append(GameState.add_card_instance(String(hit_card["card_id"]), h_defs, "盲包爆闪"))
	GameState.save_to_disk()

	pick_panel.visible = false
	tear_panel.visible = true
	torn_stage = true
	UITheme.refresh_top_hud(hud_refs)
	lbl_status.text = "封口已就位——把滑条拖到最右撕开包装！"


func _on_rip_slider_changed(val: float) -> void:
	if torn_stage and val >= 95.0 and revealed_count == 0:
		rip_slider.editable = false
		AudioSynth.play_tear_zip()
		_reveal_pulled_cards()


func _reveal_pulled_cards() -> void:
	revealed_count = pulled_instances.size()
	for ch in reveal_grid.get_children():
		ch.queue_free()

	for i in range(pulled_instances.size()):
		var inst := pulled_instances[i]
		var card := DataRegistry.get_card(String(inst["card_id"]))
		var is_hit := (i == pulled_instances.size() - 1)
		var slot := PanelContainer.new()
		slot.add_theme_stylebox_override("panel", UITheme.make_box(
			Color("#3F2A14") if is_hit else UITheme.COL_CREAM,
			UITheme.COL_GOLD if is_hit else UITheme.COL_BORDER_DARK,
			3 if is_hit else 2,
			8
		))
		reveal_grid.add_child(slot)

		var vb := VBoxContainer.new()
		slot.add_child(vb)
		var tr := TextureRect.new()
		tr.texture = UITheme.get_card_texture(String(inst["card_id"]), String(card["faction"]))
		tr.custom_minimum_size = Vector2(104, 138)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		vb.add_child(tr)

		var cname := UITheme.make_label("%s\n[%s]" % [String(card["name_cn"]), String(card["rarity"])], UITheme.COL_GOLD if is_hit else UITheme.COL_TEXT_INK, 11)
		cname.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(cname)

		slot.scale = Vector2(0.75, 0.75)
		var tw := create_tween()
		tw.tween_interval(float(i) * 0.16)
		tw.tween_property(slot, "scale", Vector2.ONE, 0.22)

	var last_c := DataRegistry.get_card(String(pulled_instances[pulled_instances.size() - 1]["card_id"]))
	lbl_status.text = "🎉 开盒出货！压轴第 5 张：《%s》（%s）！可直接送去工坊修评冲高分！" % [String(last_c["name_cn"]), String(last_c["rarity"])]
