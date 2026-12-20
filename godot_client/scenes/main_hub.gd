extends Control
## Main Shop Hub (v1.1.0 Polish).
## Upgrades:
## - Live-refreshing Market Ticker & Day 1-3 Story Event button on day advance
## - Skill Tree quick-spend panel (steady_hand / rhythm_flow / eagle_eye / auction_intel)
## - Shop Blueprint purchase section (SLAB-004..008) & Save/Reset Save controls
## - Passes special_tag from Junk Box so Zhou Ming's pencil-marked Ember Dragon triggers cleanly

var hud_refs: Dictionary = {}
var ticker_lbl: Label
var story_btn_slot: HBoxContainer
var visitors_grid: GridContainer
var shop_list: VBoxContainer
var lbl_toast: Label
var btn_mode_rhythm: Button
var btn_mode_slider: Button
var lbl_offset: Label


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
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	hud_refs = UITheme.build_top_hud(root)

	# Live Weekly Market Ticker Strip
	var ticker_bar := PanelContainer.new()
	ticker_bar.add_theme_stylebox_override("panel", UITheme.make_box(Color("#2B2444"), UITheme.COL_GOLD, 2, 6))
	root.add_child(ticker_bar)
	ticker_lbl = UITheme.make_label("", Color("#FFE699"), 12)
	ticker_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ticker_bar.add_child(ticker_lbl)

	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 14)
	root.add_child(mid)

	# LEFT PANEL: Daily Visitors Deck
	var left_panel := PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_PANEL_BLUE, UITheme.COL_BORDER_DARK, 3, 12))
	mid.add_child(left_panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	left_panel.add_child(lv)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 8)
	lv.add_child(header_row)
	header_row.add_child(UITheme.make_label("今日门前客牌", UITheme.COL_GOLD, 16))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(sp)
	story_btn_slot = HBoxContainer.new()
	header_row.add_child(story_btn_slot)
	var btn_next_day := UITheme.make_button("打烊 · 进入明天 →", UITheme.COL_GOLD, UITheme.COL_TEXT_INK, UITheme.COL_GOLD_DARK, 8)
	btn_next_day.pressed.connect(_on_next_day)
	header_row.add_child(btn_next_day)

	visitors_grid = GridContainer.new()
	visitors_grid.columns = 2
	visitors_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	visitors_grid.add_theme_constant_override("h_separation", 10)
	visitors_grid.add_theme_constant_override("v_separation", 10)
	lv.add_child(visitors_grid)

	lbl_toast = UITheme.make_label("提示：先试着接待「林薇」用紫外灯扫左下卡边抓补色，或点击「老吴」称重撕 1996 盲包。", Color("#8DF2C4"), 12)
	lv.add_child(lbl_toast)

	# RIGHT PANEL: Mode, Calibration, Tools, Blueprints, Furniture & Skill Tree
	var right_panel := PanelContainer.new()
	right_panel.custom_minimum_size = Vector2(355, 0)
	right_panel.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_PANEL_DARK, UITheme.COL_BORDER_DARK, 3, 10))
	mid.add_child(right_panel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 7)
	right_panel.add_child(rv)

	rv.add_child(UITheme.make_label("操作模式与蓝牙校准", UITheme.COL_GOLD, 13))
	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 6)
	rv.add_child(mode_row)
	btn_mode_rhythm = UITheme.make_button("节奏音游 (冲黑标)", UITheme.COL_TEAL, UITheme.COL_TEXT_LIGHT, UITheme.COL_GOLD, 5)
	btn_mode_rhythm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_mode_rhythm.pressed.connect(func():
		GameState.control_mode = "rhythm"
		AudioSynth.play_click()
		_refresh_mode_buttons()
		lbl_toast.text = "已切换至【节奏音游模式】：EX 评价可冲刺黑金满十。"
	)
	mode_row.add_child(btn_mode_rhythm)

	btn_mode_slider = UITheme.make_button("舒缓滑条 (零门槛)", UITheme.COL_PANEL_BLUE, UITheme.COL_TEXT_LIGHT, UITheme.COL_BORDER_DARK, 5)
	btn_mode_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_mode_slider.pressed.connect(func():
		GameState.control_mode = "slider"
		AudioSynth.play_click()
		_refresh_mode_buttons()
		lbl_toast.text = "已切换至【舒缓滑条模式】：轻松稳拿高分，手残友好。"
	)
	mode_row.add_child(btn_mode_slider)

	var off_row := HBoxContainer.new()
	rv.add_child(off_row)
	lbl_offset = UITheme.make_label("蓝牙节奏校准：0ms", UITheme.COL_TEXT_MUTED, 11)
	lbl_offset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	off_row.add_child(lbl_offset)
	var b_minus := UITheme.make_button("-10ms", UITheme.COL_PANEL_BLUE, UITheme.COL_TEXT_LIGHT, UITheme.COL_BORDER_DARK, 3)
	b_minus.pressed.connect(func(): GameState.audio_offset_ms -= 10; GameState.save_to_disk(); _refresh_mode_buttons())
	off_row.add_child(b_minus)
	var b_plus := UITheme.make_button("+10ms", UITheme.COL_PANEL_BLUE, UITheme.COL_TEXT_LIGHT, UITheme.COL_BORDER_DARK, 3)
	b_plus.pressed.connect(func(): GameState.audio_offset_ms += 10; GameState.save_to_disk(); _refresh_mode_buttons())
	off_row.add_child(b_plus)

	rv.add_child(UITheme.make_label("手艺树 / 鉴卡工具 / 蓝图 / 设备", UITheme.COL_GOLD, 13))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(scroll)

	shop_list = VBoxContainer.new()
	shop_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_list.add_theme_constant_override("separation", 6)
	scroll.add_child(shop_list)

	var foot_row := HBoxContainer.new()
	foot_row.add_theme_constant_override("separation", 6)
	rv.add_child(foot_row)
	var btn_tier := UITheme.make_button("升级店铺档位", Color("#7A46B8"), UITheme.COL_TEXT_LIGHT, UITheme.COL_GOLD, 7)
	btn_tier.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_tier.pressed.connect(_on_upgrade_tier)
	foot_row.add_child(btn_tier)

	var btn_reset := UITheme.make_button("重开新档", Color("#5A272D"), UITheme.COL_TEXT_LIGHT, UITheme.COL_BORDER_DARK, 7)
	btn_reset.pressed.connect(func():
		GameState.reset_save()
		AudioSynth.play_click()
		lbl_toast.text = "已重置存档，回到第 1 天开业！"
		_refresh_all()
	)
	foot_row.add_child(btn_reset)

	UITheme.build_nav_bar(root, "shop", self)


func _refresh_all() -> void:
	UITheme.refresh_top_hud(hud_refs)
	ticker_lbl.text = "本周行情：" + MarketEngine.summarize_events(GameState.active_market_events)
	_refresh_story_button()
	_refresh_mode_buttons()
	_rebuild_visitors()
	_rebuild_shop()


func _refresh_story_button() -> void:
	for ch in story_btn_slot.get_children():
		ch.queue_free()
	var next_ev := GameState.get_next_unseen_story_event()
	if not next_ev.is_empty():
		var btn_story := UITheme.make_button("★ 剧情：%s" % String(next_ev["title"]), Color("#C45A47"), Color("#FFFFFF"), UITheme.COL_GOLD, 7)
		btn_story.pressed.connect(func():
			GameState.active_story_event_id = String(next_ev["event_id"])
			AudioSynth.play_click()
			get_tree().change_scene_to_file("res://scenes/dialogue_overlay.tscn")
		)
		story_btn_slot.add_child(btn_story)


func _refresh_mode_buttons() -> void:
	var is_r := GameState.control_mode == "rhythm"
	btn_mode_rhythm.add_theme_stylebox_override("normal", UITheme.make_box(UITheme.COL_TEAL if is_r else UITheme.COL_PANEL_BLUE, UITheme.COL_GOLD if is_r else UITheme.COL_BORDER_DARK, 2, 5))
	btn_mode_slider.add_theme_stylebox_override("normal", UITheme.make_box(UITheme.COL_PANEL_BLUE if is_r else UITheme.COL_TEAL, UITheme.COL_BORDER_DARK if is_r else UITheme.COL_GOLD, 2, 5))
	lbl_offset.text = "蓝牙节奏校准：%+dms" % GameState.audio_offset_ms


func _rebuild_visitors() -> void:
	for ch in visitors_grid.get_children():
		ch.queue_free()

	for v in GameState.daily_visitors:
		var done := bool(v.get("completed", false))
		var vtype := String(v.get("type", "seller_raw"))
		var card_bg := Color("#D8D0C0") if done else UITheme.COL_CREAM
		var border_col := Color("#556072") if done else UITheme.COL_BORDER_DARK

		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		panel.add_theme_stylebox_override("panel", UITheme.make_box(card_bg, border_col, 2, 9))
		visitors_grid.add_child(panel)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 5)
		panel.add_child(vb)

		var tag_text := ""
		var tag_col := UITheme.COL_PANEL_BLUE
		match vtype:
			"seller_raw":
				tag_text = "鉴宝收卡"
				tag_col = Color("#B83B32")
			"pack_merchant":
				tag_text = "盲包赌石"
				tag_col = Color("#7A3EB8")
			"collector_order":
				var m := AppraisalEngine.check_order_match(v, GameState.inventory_cards)
				tag_text = "订单 · %s" % String(m["label"])
				tag_col = Color.from_string(String(m["color_hex"]), Color("#3BB273"))
			"free_junk_box":
				tag_text = "支线线索!" if String(v.get("special_tag", "")) != "" else "每日免费"
				tag_col = Color("#C86422") if String(v.get("special_tag", "")) != "" else Color("#249184")

		var top_hb := HBoxContainer.new()
		top_hb.add_theme_constant_override("separation", 8)
		vb.add_child(top_hb)

		var title_s := String(v.get("title", ""))
		var npc_guess := CardArt.guess_npc_id(title_s + " " + String(v.get("subtitle", "")))
		var ptex := CardArt.get_npc_portrait(npc_guess) if npc_guess != "" else null
		if ptex != null:
			var av := TextureRect.new()
			av.texture = ptex
			av.custom_minimum_size = Vector2(40, 40)
			av.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			av.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			av.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			top_hb.add_child(av)

		var hdr_vb := VBoxContainer.new()
		hdr_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hdr_vb.add_theme_constant_override("separation", 3)
		top_hb.add_child(hdr_vb)

		var badge := PanelContainer.new()
		badge.add_theme_stylebox_override("panel", UITheme.make_box(tag_col, UITheme.COL_BORDER_DARK, 1, 3))
		badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		hdr_vb.add_child(badge)
		badge.add_child(UITheme.make_label(tag_text, Color("#FFFFFF"), 11))

		hdr_vb.add_child(UITheme.make_label(title_s, UITheme.COL_TEXT_INK, 14))
		var sub := UITheme.make_label(String(v.get("subtitle", "")), Color("#464C5C"), 11)
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(sub)

		var sp := Control.new()
		sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_child(sp)

		if done:
			vb.add_child(UITheme.make_label("✓ %s" % String(v.get("outcome", "已完成")), Color("#2E6D50"), 11))
		else:
			var btn_label := "迎客鉴宝 →"
			if vtype == "pack_merchant":
				btn_label = "称重挑包 →"
			elif vtype == "collector_order":
				var m := AppraisalEngine.check_order_match(v, GameState.inventory_cards)
				if String(m["status"]) == "ready":
					btn_label = "立即交付 +%s" % Valuation.format_gold(int(v["reward_gold"]))
				elif String(m["status"]) == "needs_repair":
					btn_label = "去工坊修评 →"
				else:
					btn_label = "查看要求 (+%s)" % Valuation.format_gold(int(v["reward_gold"]))
			elif vtype == "free_junk_box":
				btn_label = "免费翻找！"

			var btn := UITheme.make_button(btn_label, UITheme.COL_GOLD, UITheme.COL_TEXT_INK, UITheme.COL_GOLD_DARK, 5)
			var vid := String(v["visitor_id"])
			btn.pressed.connect(func(): _on_visitor_clicked(vid))
			vb.add_child(btn)


func _rebuild_shop() -> void:
	for ch in shop_list.get_children():
		ch.queue_free()

	# 1. Skill Tree (spend craft_points!)
	shop_list.add_child(UITheme.make_label("— 手艺树（可用匠心点：%d）—" % GameState.craft_points, Color("#FFE484"), 11))
	var skills := [
		["steady_hand", "稳手", "金线/绿区+6% 降修毁8%"],
		["rhythm_flow", "韵律", "Perfect+10ms 滑条减速5%"],
		["eagle_eye", "火眼", "镜片热点扫查半径扩大"],
		["auction_intel", "人脉", "拍卖厅透视AI心理价区间"],
	]
	for sk in skills:
		var sid := String(sk[0])
		var lv := int(GameState.skill_levels.get(sid, 0))
		var row := HBoxContainer.new()
		shop_list.add_child(row)
		var l := UITheme.make_label("%s Lv.%d/%d (%s)" % [String(sk[1]), lv, GameState.SKILL_MAX_LEVEL, String(sk[2])], Color("#C2F0E6"), 10)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var b := UITheme.make_button("满级" if lv >= GameState.SKILL_MAX_LEVEL else "+1 匠心", UITheme.COL_TEAL, Color("#FFFFFF"), UITheme.COL_BORDER_DARK, 3)
		b.disabled = GameState.craft_points <= 0 or lv >= GameState.SKILL_MAX_LEVEL
		b.pressed.connect(func():
			if GameState.upgrade_skill(sid):
				AudioSynth.play_hit_perfect()
				lbl_toast.text = "手艺树【%s】升至 Lv.%d！操作手感已实时增强。" % [String(sk[1]), lv + 1]
				_refresh_all()
		)
		row.add_child(b)

	# 2. Tools
	shop_list.add_child(UITheme.make_label("— 鉴卡工具 —", Color("#FFE484"), 11))
	for tid in ["uv_365nm", "scale_001g", "swatch_card", "centering_ruler", "black_core_light"]:
		var tid_s := String(tid)
		var t: Dictionary = DataRegistry.tools.get(tid_s, {})
		if t.is_empty():
			continue
		var owned: bool = tid_s in GameState.unlocked_tools
		var cost := int(t.get("cost", 0))
		var row := HBoxContainer.new()
		shop_list.add_child(row)
		var l := UITheme.make_label("%s\n%s" % [String(t["name_cn"]), String(t.get("focus", ""))], UITheme.COL_TEXT_LIGHT, 10)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var b := UITheme.make_button("已装备" if owned else Valuation.format_gold(cost), UITheme.COL_GREEN if owned else UITheme.COL_GOLD, Color("#151A24"), UITheme.COL_BORDER_DARK, 4)
		b.disabled = owned or (GameState.gold < cost)
		b.pressed.connect(func():
			if GameState.buy_tool(tid_s):
				AudioSynth.play_click()
				lbl_toast.text = "已购入鉴卡工具：%s！" % String(t["name_cn"])
				_refresh_all()
		)
		row.add_child(b)

	# 3. Shop-Purchasable Slab Blueprints (SLAB-004..008)
	shop_list.add_child(UITheme.make_label("— 商店卡砖蓝图 —", Color("#FFE484"), 11))
	for bp in DataRegistry.blueprints:
		if not bp.has("cost"):
			continue
		var bid := String(bp["blueprint_id"])
		var owned: bool = bid in GameState.unlocked_blueprints
		var cost := int(bp["cost"])
		var row := HBoxContainer.new()
		shop_list.add_child(row)
		var l := UITheme.make_label("%s (共鸣×%.2f)" % [String(bp["name_cn"]), float(bp["resonance_bonus"])], Color("#F5D78E"), 10)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var b := UITheme.make_button("已解锁" if owned else Valuation.format_gold(cost), UITheme.COL_GREEN if owned else UITheme.COL_GOLD, Color("#151A24"), UITheme.COL_BORDER_DARK, 4)
		b.disabled = owned or (GameState.gold < cost)
		b.pressed.connect(func():
			if GameState.buy_blueprint(bid):
				AudioSynth.play_hit_perfect()
				lbl_toast.text = "已购入卡砖蓝图【%s】，工坊立即可用！" % String(bp["name_cn"])
				_refresh_all()
		)
		row.add_child(b)

	# 4. Workshop Furniture Upgrades
	shop_list.add_child(UITheme.make_label("— 工坊手感设备 —", Color("#FFE484"), 11))
	for u in DataRegistry.workshop_upgrades:
		var iid := String(u["item_id"])
		var owned: bool = iid in GameState.owned_upgrades
		var cost := int(u["cost"])
		var row := HBoxContainer.new()
		shop_list.add_child(row)
		var l := UITheme.make_label("%s\n手感加成 / 降低修毁" % String(u["name_cn"]), Color("#9CC2F8"), 10)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var b := UITheme.make_button("已摆放" if owned else Valuation.format_gold(cost), UITheme.COL_TEAL if owned else UITheme.COL_GOLD, Color("#151A24"), UITheme.COL_BORDER_DARK, 4)
		b.disabled = owned or (GameState.gold < cost)
		b.pressed.connect(func():
			if GameState.buy_upgrade(iid):
				AudioSynth.play_hit_perfect()
				lbl_toast.text = "已摆放工坊设备：%s！判定区已肉眼变宽。" % String(u["name_cn"])
				_refresh_all()
		)
		row.add_child(b)


func _on_visitor_clicked(vid: String) -> void:
	var v := GameState.get_visitor(vid)
	if v.is_empty():
		return
	AudioSynth.play_click()
	GameState.active_visitor_id = vid
	var vtype := String(v["type"])
	match vtype:
		"seller_raw":
			get_tree().change_scene_to_file("res://scenes/appraisal_counter.tscn")
		"pack_merchant":
			var p_id := String(v.get("pack_id", "PACK-GEN96"))
			for sp in DataRegistry.sealed_packs:
				if String(sp["pack_id"]) == p_id:
					GameState.active_pack_cfg = sp
					break
			get_tree().change_scene_to_file("res://scenes/pack_rip_scene.tscn")
		"collector_order":
			var m := AppraisalEngine.check_order_match(v, GameState.inventory_cards)
			if String(m["status"]) == "ready":
				if GameState.complete_order(v, String(m["card_uid"])):
					AudioSynth.play_bl10_fanfare()
					lbl_toast.text = "订单交付成功！入账 %s 金币（含展墙小费），声望 +%d。" % [Valuation.format_gold(int(v["reward_gold"])), int(v["rep_reward"])]
					_refresh_all()
			elif String(m["status"]) == "needs_repair":
				GameState.active_card_uid = String(m["card_uid"])
				get_tree().change_scene_to_file("res://scenes/craft_workshop.tscn")
			else:
				var c := DataRegistry.get_card(String(v["card_id"]))
				lbl_toast.text = "仓库暂无【%s】，可在盲包或收卡中留意！" % String(c.get("name_cn", ""))
		"free_junk_box":
			var cid := String(v["card_id"])
			var sp_tag := String(v.get("special_tag", ""))
			var inst := GameState.add_card_instance(cid, v["true_defects"], "旧货箱", sp_tag)
			var card := DataRegistry.get_card(cid)
			var upd := v.duplicate(true)
			upd["completed"] = true
			upd["outcome"] = "翻出 %s" % String(card.get("name_cn", cid))
			GameState.update_visitor(upd)
			GameState.active_card_uid = String(inst["uid"])
			if sp_tag == "zhouming_pencil_ming":
				AudioSynth.play_bl10_fanfare()
				lbl_toast.text = "★ 奇迹！在旧货箱翻到周明找了二十年的【铅笔字「明」熔核烈焰龙】！快去「图鉴·镇民」交付！"
			else:
				lbl_toast.text = "在旧货箱翻到一张《%s》！已放入仓库。" % String(card.get("name_cn", cid))
			_refresh_all()


func _on_upgrade_tier() -> void:
	var nxt := DataRegistry.get_shop_tier(GameState.shop_tier + 1)
	if nxt.is_empty():
		lbl_toast.text = "已达最高档位：秘境殿堂博物馆！"
		return
	if GameState.try_upgrade_shop_tier():
		AudioSynth.play_bl10_fanfare()
		lbl_toast.text = "升档成功！欢迎来到【%d档 · %s】，获赠星尘券 +2、匠心点 +1！" % [GameState.shop_tier, String(nxt["name_cn"])]
		_refresh_all()
	else:
		lbl_toast.text = "升档需 %s 金币与 %d 声望（当前 %s / %d）。" % [
			Valuation.format_gold(int(nxt["upgrade_cost"])),
			int(nxt["rep_required"]),
			Valuation.format_gold(GameState.gold),
			GameState.reputation,
		]


func _on_next_day() -> void:
	GameState.advance_day()
	AudioSynth.play_click()
	lbl_toast.text = "第 %d 天 · %s | %s" % [GameState.day, GameState.weekday_label(), GameState.last_daily_summary]
	_refresh_all()
