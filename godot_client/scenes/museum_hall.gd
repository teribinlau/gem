extends Control
## Phase 4 Endgame Museum Exhibition Planner, Seasonal Festival Banner,
## Achievements Claim Panel (Bronze/Silver/Gold -> Stardust Tickets),
## and Zero-Forced-Ad Shop Guarantee / Ad-Free Pass toggle preview.

var hud_refs: Dictionary = {}
var lbl_festival: Label
var lbl_income: Label
var exhibit_list: VBoxContainer
var ach_list: VBoxContainer


func _ready() -> void:
	_build_ui()
	_refresh_all()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#182840")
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

	var fest_bar := PanelContainer.new()
	fest_bar.add_theme_stylebox_override("panel", UITheme.make_box(Color("#362B54"), UITheme.COL_GOLD, 2, 10))
	root.add_child(fest_bar)
	lbl_festival = UITheme.make_label("", UITheme.COL_GOLD, 15)
	fest_bar.add_child(lbl_festival)

	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 14)
	root.add_child(mid)

	# LEFT: 2F Museum Exhibition Hall
	var left_p := PanelContainer.new()
	left_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_p.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_PANEL_BLUE, UITheme.COL_BORDER_DARK, 3, 12))
	mid.add_child(left_p)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	left_p.add_child(lv)
	lv.add_child(UITheme.make_label("二楼博物馆展厅（最多 6 件展品 · 每日结算门票）", UITheme.COL_GOLD, 15))
	lbl_income = UITheme.make_label("", Color("#8DF2C4"), 13)
	lv.add_child(lbl_income)

	var esc := ScrollContainer.new()
	esc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(esc)
	exhibit_list = VBoxContainer.new()
	exhibit_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exhibit_list.add_theme_constant_override("separation", 6)
	esc.add_child(exhibit_list)

	# RIGHT: Achievements & Ad-Free Guarantee
	var right_p := PanelContainer.new()
	right_p.custom_minimum_size = Vector2(440, 0)
	right_p.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_PANEL_DARK, UITheme.COL_BORDER_DARK, 3, 12))
	mid.add_child(right_p)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right_p.add_child(rv)
	rv.add_child(UITheme.make_label("馆长成就殿堂（领星尘券与匠心点）", UITheme.COL_GOLD, 15))

	var asc := ScrollContainer.new()
	asc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(asc)
	ach_list = VBoxContainer.new()
	ach_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ach_list.add_theme_constant_override("separation", 6)
	asc.add_child(ach_list)

	var pass_box := PanelContainer.new()
	pass_box.add_theme_stylebox_override("panel", UITheme.make_box(Color("#234942"), UITheme.COL_GOLD, 2, 8))
	rv.add_child(pass_box)
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 8)
	pass_box.add_child(ph)
	var pl := UITheme.make_label("零强制广告承诺！预留「18元/月 免广告掌柜月卡」接口。", Color("#D8FFF0"), 11)
	pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ph.add_child(pl)
	var b_pass := UITheme.make_button("月卡预览开关", UITheme.COL_GOLD, UITheme.COL_TEXT_INK, UITheme.COL_GOLD_DARK, 4)
	b_pass.pressed.connect(func():
		GameState.no_ad_pass_active = not GameState.no_ad_pass_active
		GameState.save_to_disk()
		AudioSynth.play_click()
		_refresh_all()
	)
	ph.add_child(b_pass)

	UITheme.build_nav_bar(root, "museum", self)


func _refresh_all() -> void:
	var fest := GameState.get_active_festival()
	var pass_tag := "  [掌柜月卡：已启用体验]" if GameState.no_ad_pass_active else ""
	lbl_festival.text = "当前季节特展：%s — %s%s" % [String(fest["name_cn"]), String(fest["desc"]), pass_tag]

	var m_inc := MuseumFestival.calculate_exhibition_income(
		GameState.museum_exhibit_uids, GameState.inventory_cards, DataRegistry.cards_by_id, fest, GameState.shop_tier
	)
	lbl_income.text = "已布展：%d/6 | 展览评分：%d | 预计每日门票收入：+%s 金币" % [
		GameState.museum_exhibit_uids.size(),
		int(m_inc["exhibition_score"]),
		Valuation.format_gold(int(m_inc["daily_ticket_income"])),
	]

	var bonus_fac := String(fest.get("bonus_faction", ""))
	var bonus_era := int(fest.get("bonus_era", 0))
	for ch in exhibit_list.get_children():
		ch.queue_free()
	for inst in GameState.inventory_cards:
		var uid := String(inst["uid"])
		var shown: bool = uid in GameState.museum_exhibit_uids
		var cid := String(inst["card_id"])
		var c := DataRegistry.get_card(cid)
		var matches_fest := (bonus_fac != "" and String(c.get("faction", "")) == bonus_fac) or (bonus_era > 0 and int(c.get("era", 0)) == bonus_era)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		exhibit_list.add_child(row)
		var tr := TextureRect.new()
		tr.texture = UITheme.get_card_texture(cid, String(c.get("faction", "ember")))
		tr.custom_minimum_size = Vector2(30, 40)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		row.add_child(tr)
		var match_s := "  ★契合特展" if matches_fest else ""
		var l := UITheme.make_label("%s [%s · %s]%s" % [String(c.get("name_cn", "")), String(c.get("rarity", "")), String(inst["grade_key"]), match_s], Color("#FFE484") if matches_fest else UITheme.COL_TEXT_LIGHT, 12)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var b := UITheme.make_button("撤展" if shown else "布展", UITheme.COL_CRIMSON if shown else UITheme.COL_TEAL, UITheme.COL_TEXT_LIGHT, UITheme.COL_BORDER_DARK, 4)
		b.pressed.connect(func():
			GameState.toggle_museum_exhibit(uid)
			GameState.save_to_disk()
			AudioSynth.play_click()
			_refresh_all()
		)
		row.add_child(b)

	for ch in ach_list.get_children():
		ch.queue_free()
	var stats := GameState.get_achievement_stats()
	for ach in MuseumFestival.ACHIEVEMENTS:
		var aid := String(ach["id"])
		var done := MuseumFestival.check_achievement_progress(ach, stats)
		var claimed := GameState.claimed_achievements.has(aid)
		var row := HBoxContainer.new()
		ach_list.add_child(row)
		var l := UITheme.make_label("%s\n%s（奖 %d星尘 + %d匠心）" % [String(ach["title"]), String(ach["desc"]), int(ach["stardust"]), int(ach["craft_pts"])], UITheme.COL_TEXT_LIGHT, 11)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var btn_txt := "已领取" if claimed else ("领取!" if done else "未达成")
		var b := UITheme.make_button(btn_txt, Color("#3B554A") if claimed else (UITheme.COL_GOLD if done else Color("#404B63")), UITheme.COL_TEXT_INK if (done and not claimed) else UITheme.COL_TEXT_LIGHT, UITheme.COL_BORDER_DARK, 5)
		b.disabled = claimed or not done
		b.pressed.connect(func():
			if GameState.claim_achievement(aid):
				AudioSynth.play_bl10_fanfare()
				_refresh_all()
		)
		row.add_child(b)

	UITheme.refresh_top_hud(hud_refs)
