extends Control
## Vault with Day-1 Industrial CardFilterBar (addresses Pixel Gem Shop's UI complaint!).
## Supports filtering by status (all / raw / slabbed / bl10 / grail),
## faction, and sorting by value / grade / newest acquisition.

const FACTION_TEXTURES := {
	"ember": preload("res://assets/textures/cards/card_ember_dragon.png"),
	"tide": preload("res://assets/textures/cards/card_tide_leviathan.png"),
	"verdant": preload("res://assets/textures/cards/card_verdant_treant.png"),
	"astral": preload("res://assets/textures/cards/card_astral_oracle.png"),
}

var hud_refs: Dictionary = {}
var opt_status: OptionButton
var opt_faction: OptionButton
var opt_sort: OptionButton
var cards_grid: GridContainer
var lbl_summary: Label


func _ready() -> void:
	_build_ui()
	_refresh_grid()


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

	# Day-1 CardFilterBar
	var fbar := PanelContainer.new()
	fbar.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_PANEL_DARK, UITheme.COL_BORDER_DARK, 2, 8))
	root.add_child(fbar)

	var fh := HBoxContainer.new()
	fh.add_theme_constant_override("separation", 12)
	fbar.add_child(fh)

	fh.add_child(UITheme.make_label("筛选状态：", UITheme.COL_TEXT_MUTED, 12))
	opt_status = OptionButton.new()
	for s in ["全部", "未封砖裸卡", "已封评级砖", "黑金 BL-10", "传世孤品"]:
		opt_status.add_item(s)
	opt_status.item_selected.connect(func(_i): _refresh_grid())
	fh.add_child(opt_status)

	fh.add_child(UITheme.make_label("阵营：", UITheme.COL_TEXT_MUTED, 12))
	opt_faction = OptionButton.new()
	for f in ["全部阵营", "炎狱龙裔", "潮汐秘术", "翡翠森灵", "虚空圣器"]:
		opt_faction.add_item(f)
	opt_faction.item_selected.connect(func(_i): _refresh_grid())
	fh.add_child(opt_faction)

	fh.add_child(UITheme.make_label("排序：", UITheme.COL_TEXT_MUTED, 12))
	opt_sort = OptionButton.new()
	for so in ["估价从高到低", "评分从高到低", "最新入手"]:
		opt_sort.add_item(so)
	opt_sort.item_selected.connect(func(_i): _refresh_grid())
	fh.add_child(opt_sort)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fh.add_child(sp)
	lbl_summary = UITheme.make_label("", UITheme.COL_GOLD, 13)
	fh.add_child(lbl_summary)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)

	cards_grid = GridContainer.new()
	cards_grid.columns = 4
	cards_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_grid.add_theme_constant_override("h_separation", 12)
	cards_grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(cards_grid)

	UITheme.build_nav_bar(root, "vault", self)


func _refresh_grid() -> void:
	for ch in cards_grid.get_children():
		ch.queue_free()

	const STATUS_KEYS := ["all", "raw", "slabbed", "bl10", "grail"]
	const FACTION_KEYS := ["all", "ember", "tide", "verdant", "astral"]
	const SORT_KEYS := ["value_desc", "grade_desc", "newest"]

	var items := GameState.filter_inventory(
		STATUS_KEYS[clampi(opt_status.selected, 0, 4)],
		FACTION_KEYS[clampi(opt_faction.selected, 0, 4)],
		SORT_KEYS[clampi(opt_sort.selected, 0, 2)]
	)
	var total_val := 0
	for inst in items:
		total_val += GameState.get_card_valuation(inst)
		var card := DataRegistry.get_card(String(inst["card_id"]))
		var val := GameState.get_card_valuation(inst)
		var g_key := String(inst["grade_key"])
		var is_bl := (g_key == "BL-10")

		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(238, 250)
		p.add_theme_stylebox_override("panel", UITheme.make_box(
			Color("#1B1D26") if is_bl else UITheme.COL_CREAM,
			UITheme.COL_GOLD if is_bl else UITheme.COL_BORDER_DARK,
			3 if is_bl else 2,
			8
		))
		cards_grid.add_child(p)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		p.add_child(vb)

		var tr := TextureRect.new()
		tr.texture = UITheme.get_card_texture(String(inst["card_id"]), String(card["faction"]))
		tr.custom_minimum_size = Vector2(84, 112)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vb.add_child(tr)

		var raw_tag := String(inst.get("special_tag", ""))
		var sp_tag := " ★铅笔「明」" if raw_tag == "zhouming_pencil_ming" else (" ★签绘" if raw_tag.begins_with("npc_memorial_") else "")
		var title := UITheme.make_label("%s [%s]%s" % [String(card["name_cn"]), String(card["rarity"]), sp_tag], UITheme.COL_GOLD if is_bl else UITheme.COL_TEXT_INK, 12)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(title)

		var status_s := ("已封 %s" % g_key) if bool(inst["is_slabbed"]) else ("裸卡 ~%s" % g_key)
		if bool(inst.get("is_pop1", false)):
			status_s += " · POP 1"
		var l_st := UITheme.make_label("%s | 估 %s" % [status_s, Valuation.format_gold(val)], Color("#8DF2C4") if is_bl else Color("#8C3A24"), 11)
		l_st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(l_st)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		vb.add_child(row)

		var uid_cap := String(inst["uid"])
		var b_craft := UITheme.make_button("修评", UITheme.COL_TEAL, UITheme.COL_TEXT_LIGHT, UITheme.COL_BORDER_DARK, 3)
		b_craft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_craft.pressed.connect(func():
			GameState.active_card_uid = uid_cap
			get_tree().change_scene_to_file("res://scenes/craft_workshop.tscn")
		)
		row.add_child(b_craft)

		var b_show := UITheme.make_button("展卡", UITheme.COL_PANEL_BLUE, UITheme.COL_TEXT_LIGHT, UITheme.COL_BORDER_DARK, 3)
		b_show.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_show.pressed.connect(func():
			GameState.active_card_uid = uid_cap
			get_tree().change_scene_to_file("res://scenes/showcase_demo.tscn")
		)
		row.add_child(b_show)

		var b_auc := UITheme.make_button("送拍", Color("#7A3EB8"), UITheme.COL_TEXT_LIGHT, UITheme.COL_BORDER_DARK, 3)
		b_auc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_auc.pressed.connect(func():
			GameState.active_card_uid = uid_cap
			get_tree().change_scene_to_file("res://scenes/auction_hall.tscn")
		)
		row.add_child(b_auc)

		var b_sell := UITheme.make_button("出售", UITheme.COL_GOLD, UITheme.COL_TEXT_INK, UITheme.COL_GOLD_DARK, 3)
		b_sell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_sell.pressed.connect(func():
			if GameState.remove_card_instance(uid_cap):
				GameState.gold += val
				GameState.save_to_disk()
				AudioSynth.play_click()
				UITheme.refresh_top_hud(hud_refs)
				_refresh_grid()
		)
		row.add_child(b_sell)

	lbl_summary.text = "共 %d 张 | 总估价 %s 金币 | 假卡档案 %d/5" % [
		items.size(),
		Valuation.format_gold(total_val),
		GameState.discovered_fakes.size(),
	]
	UITheme.refresh_top_hud(hud_refs)
