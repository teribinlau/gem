extends Control
## 6-Category Collection Codex (with "仅看未收集" filter!) + Display Wall Framing Studio.
## Players curate slabs onto their shop Display Wall for tip & visitor synergy buffs.

var hud_refs: Dictionary = {}
var show_uncollected_only: bool = false
var codex_grid: GridContainer
var wall_list: VBoxContainer
var lbl_wall_buff: Label
var lbl_codex_progress: Label


func _ready() -> void:
	_build_ui()
	_refresh_all()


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

	# LEFT: Collection Codex with Uncollected Filter
	var left_p := PanelContainer.new()
	left_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_p.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_PANEL_BLUE, UITheme.COL_BORDER_DARK, 3, 12))
	mid.add_child(left_p)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	left_p.add_child(lv)

	var hdr := HBoxContainer.new()
	lv.add_child(hdr)
	lbl_codex_progress = UITheme.make_label("", UITheme.COL_GOLD, 16)
	lbl_codex_progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(lbl_codex_progress)

	var chk_uncol := CheckButton.new()
	chk_uncol.text = "仅看未收集"
	chk_uncol.toggled.connect(func(v): show_uncollected_only = v; _refresh_all())
	hdr.add_child(chk_uncol)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(sc)

	codex_grid = GridContainer.new()
	codex_grid.columns = 3
	codex_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	codex_grid.add_theme_constant_override("h_separation", 8)
	codex_grid.add_theme_constant_override("v_separation", 8)
	sc.add_child(codex_grid)

	# RIGHT: Theme Display Wall Framing Studio
	var right_p := PanelContainer.new()
	right_p.custom_minimum_size = Vector2(330, 0)
	right_p.add_theme_stylebox_override("panel", UITheme.make_box(Color("#2D251C"), UITheme.COL_GOLD, 3, 12))
	mid.add_child(right_p)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right_p.add_child(rv)

	rv.add_child(UITheme.make_label("店铺主题装裱展墙", UITheme.COL_GOLD, 16))
	lbl_wall_buff = UITheme.make_label("", Color("#8DF2C4"), 12)
	lbl_wall_buff.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(lbl_wall_buff)

	var wsc := ScrollContainer.new()
	wsc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(wsc)

	wall_list = VBoxContainer.new()
	wall_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wall_list.add_theme_constant_override("separation", 6)
	wsc.add_child(wall_list)

	UITheme.build_nav_bar(root, "codex", self)


func _refresh_all() -> void:
	for ch in codex_grid.get_children():
		ch.queue_free()

	var owned_n := 0
	for c in DataRegistry.cards:
		var cid := String(c["card_id"])
		var got := GameState.discovered_cards.has(cid)
		if got:
			owned_n += 1
		if show_uncollected_only and got:
			continue
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UITheme.make_box(
			UITheme.COL_CREAM if got else Color("#1D2A46"),
			UITheme.COL_GOLD if got else Color("#3D4A66"),
			2, 8
		))
		codex_grid.add_child(p)
		var l := UITheme.make_label(
			"%s\n%s [%s · E%d]" % [cid, String(c["name_cn"]) if got else "？？？", String(c["rarity"]), int(c["era"])],
			UITheme.COL_TEXT_INK if got else UITheme.COL_TEXT_MUTED,
			11
		)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		p.add_child(l)

	lbl_codex_progress.text = "《秘境纪元》图鉴：%d / %d  |  假卡档案：%d / 5" % [
		owned_n, DataRegistry.cards.size(), GameState.discovered_fakes.size()
	]

	# Display wall panel
	for ch in wall_list.get_children():
		ch.queue_free()
	var tdata := DataRegistry.get_shop_tier(GameState.shop_tier)
	var limit := int(tdata.get("display_wall_slots", 3))
	var wb := GameState.get_display_wall_bonuses()
	lbl_wall_buff.text = "槽位：%d/%d | 订单小费加成：+%d%% | 同阵营共鸣：%s" % [
		int(wb["slab_count"]), limit, int(wb["tip_bonus_pct"]),
		("已激活（%s）" % String(wb["synergy_faction"])) if bool(wb["synergy_active"]) else "需3张同阵营"
	]

	for inst in GameState.inventory_cards:
		var uid := String(inst["uid"])
		var mounted: bool = uid in GameState.display_wall_uids
		var c := DataRegistry.get_card(String(inst["card_id"]))
		var row := HBoxContainer.new()
		wall_list.add_child(row)
		var l := UITheme.make_label("%s (%s)" % [String(c.get("name_cn", "")), String(inst["grade_key"])], UITheme.COL_CREAM, 12)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var b := UITheme.make_button("取下" if mounted else "挂墙", UITheme.COL_CRIMSON if mounted else UITheme.COL_GOLD, UITheme.COL_TEXT_LIGHT if mounted else UITheme.COL_TEXT_INK, UITheme.COL_BORDER_DARK, 4)
		b.pressed.connect(func():
			GameState.toggle_display_wall_card(uid)
			AudioSynth.play_click()
			_refresh_all()
		)
		row.add_child(b)
	UITheme.refresh_top_hud(hud_refs)
