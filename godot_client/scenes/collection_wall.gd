extends Control
## Collection Codex ("仅看未收集") + Town NPC Dossier (Zhou Ming quest & Memorial Slabs)
## + Theme Display Wall Framing Studio (v1.1.0 Polish).

var hud_refs: Dictionary = {}
var left_tab: String = "codex" # "codex" | "npcs"
var show_uncollected_only: bool = false

var codex_grid: GridContainer
var npc_list: VBoxContainer
var codex_scroll: ScrollContainer
var npc_scroll: ScrollContainer
var wall_list: VBoxContainer
var lbl_wall_buff: Label
var lbl_codex_progress: Label
var btn_tab_codex: Button
var btn_tab_npcs: Button
var chk_uncol: CheckButton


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

	# LEFT: Codex OR NPC Dossier
	var left_p := PanelContainer.new()
	left_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_p.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_PANEL_BLUE, UITheme.COL_BORDER_DARK, 3, 12))
	mid.add_child(left_p)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	left_p.add_child(lv)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	lv.add_child(hdr)

	btn_tab_codex = UITheme.make_button("卡牌图鉴", UITheme.COL_TEAL, UITheme.COL_TEXT_LIGHT, UITheme.COL_GOLD, 6)
	btn_tab_codex.pressed.connect(func(): left_tab = "codex"; AudioSynth.play_click(); _refresh_all())
	hdr.add_child(btn_tab_codex)

	btn_tab_npcs = UITheme.make_button("镇民档案与支线", UITheme.COL_PANEL_DARK, UITheme.COL_TEXT_LIGHT, UITheme.COL_BORDER_DARK, 6)
	btn_tab_npcs.pressed.connect(func(): left_tab = "npcs"; AudioSynth.play_click(); _refresh_all())
	hdr.add_child(btn_tab_npcs)

	lbl_codex_progress = UITheme.make_label("", UITheme.COL_GOLD, 13)
	lbl_codex_progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(lbl_codex_progress)

	chk_uncol = CheckButton.new()
	chk_uncol.text = "仅看未收集"
	chk_uncol.toggled.connect(func(v): show_uncollected_only = v; _refresh_all())
	hdr.add_child(chk_uncol)

	codex_scroll = ScrollContainer.new()
	codex_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(codex_scroll)

	codex_grid = GridContainer.new()
	codex_grid.columns = 3
	codex_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	codex_grid.add_theme_constant_override("h_separation", 8)
	codex_grid.add_theme_constant_override("v_separation", 8)
	codex_scroll.add_child(codex_grid)

	npc_scroll = ScrollContainer.new()
	npc_scroll.visible = false
	npc_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(npc_scroll)

	npc_list = VBoxContainer.new()
	npc_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	npc_list.add_theme_constant_override("separation", 8)
	npc_scroll.add_child(npc_list)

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
	var is_codex := (left_tab == "codex")
	codex_scroll.visible = is_codex
	chk_uncol.visible = is_codex
	npc_scroll.visible = not is_codex
	btn_tab_codex.add_theme_stylebox_override("normal", UITheme.make_box(UITheme.COL_TEAL if is_codex else UITheme.COL_PANEL_DARK, UITheme.COL_GOLD if is_codex else UITheme.COL_BORDER_DARK, 2, 6))
	btn_tab_npcs.add_theme_stylebox_override("normal", UITheme.make_box(UITheme.COL_PANEL_DARK if is_codex else UITheme.COL_TEAL, UITheme.COL_BORDER_DARK if is_codex else UITheme.COL_GOLD, 2, 6))

	# 1. Codex grid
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
			2, 6
		))
		codex_grid.add_child(p)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		p.add_child(hb)
		if got:
			var tr := TextureRect.new()
			tr.texture = UITheme.get_card_texture(cid, String(c["faction"]))
			tr.custom_minimum_size = Vector2(36, 48)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			hb.add_child(tr)
		var l := UITheme.make_label(
			"%s\n%s [%s · E%d]" % [cid, String(c["name_cn"]) if got else "？？？", String(c["rarity"]), int(c["era"])],
			UITheme.COL_TEXT_INK if got else UITheme.COL_TEXT_MUTED,
			11
		)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hb.add_child(l)

	lbl_codex_progress.text = "图鉴 %d/%d | 假卡档案 %d/5" % [
		owned_n, DataRegistry.cards.size(), GameState.discovered_fakes.size()
	]

	# 2. Town NPC Dossier + Zhou Ming Quest + Memorial Autograph Slab
	for ch in npc_list.get_children():
		ch.queue_free()
	var zhou_uid := GameState.find_zhouming_pencil_card()
	for npc_id in DataRegistry.npcs.keys():
		var nid := String(npc_id)
		var npc: Dictionary = DataRegistry.npcs[nid]
		var aff := int(GameState.npc_affinity.get(nid, 0))
		var claimed := GameState.claimed_npc_gifts.has(nid)

		var card_p := PanelContainer.new()
		card_p.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_CREAM, UITheme.COL_BORDER_DARK, 2, 10))
		npc_list.add_child(card_p)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card_p.add_child(row)

		var ptex := CardArt.get_npc_portrait(nid)
		if ptex != null:
			var p_img := TextureRect.new()
			p_img.texture = ptex
			p_img.custom_minimum_size = Vector2(48, 48)
			p_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			p_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			p_img.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			row.add_child(p_img)

		var info := UITheme.make_label("%s · %s\n好感度：%d / 35%s" % [
			String(npc["name_cn"]),
			String(npc["role"]),
			aff,
			("  [已获纪念签绘砖]" if claimed else ("  [可领纪念签绘砖!]" if aff >= 35 else "")),
		], UITheme.COL_TEXT_INK, 12)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		if nid == "zhouming" and not GameState.zhouming_quest_done:
			if zhou_uid != "":
				var b_del := UITheme.make_button("交付铅笔字烈焰龙 (+1.2万)", Color("#C45A47"), Color("#FFFFFF"), UITheme.COL_GOLD, 6)
				b_del.pressed.connect(func():
					if GameState.deliver_zhouming_quest(zhou_uid):
						AudioSynth.play_bl10_fanfare()
						_refresh_all()
				)
				row.add_child(b_del)
			elif GameState.completed_story_events.has("day2_zhouming"):
				row.add_child(UITheme.make_label("寻卡中：留意旧货箱", Color("#8C4A22"), 11))

		if aff >= 35 and not claimed:
			var b_gift := UITheme.make_button("领纪念签绘砖", UITheme.COL_GOLD, UITheme.COL_TEXT_INK, UITheme.COL_GOLD_DARK, 6)
			b_gift.pressed.connect(func():
				if not GameState.claim_npc_memorial_card(nid).is_empty():
					AudioSynth.play_bl10_fanfare()
					_refresh_all()
			)
			row.add_child(b_gift)

	# 3. Display wall panel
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
