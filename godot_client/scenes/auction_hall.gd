extends Control
## Golden Hall Auction & Thursday Sealed-Case Public Tender.
## Fixes Pixel Gem Shop's "slow, tedious auction" complaint with:
## - 1x / 2x / 4x live auction clock speed
## - Proxy max-bid input + 1-click "跳至落槌 (Skip to Hammer)"
## - Player consignment tab to auction off high-grade slabs to wealthy AI bidders!

var hud_refs: Dictionary = {}
var lots: Array[Dictionary] = []
var current_lot_idx: int = 0
var speed_mult: float = 1.0
var tick_accum: float = 0.0
var is_running: bool = false
var rng := RandomNumberGenerator.new()

var lbl_lot_title: Label
var lbl_lot_state: Label
var lbl_bid: Label
var lbl_bidder: Label
var lbl_log: Label
var lot_preview_rect: TextureRect
var hammer_bar: ProgressBar
var settle_msgs: Dictionary = {}
var spn_max_bid: SpinBox
var btn_bid: Button
var btn_skip: Button
var btn_start: Button
var opt_consign: OptionButton
var speed_btns: Dictionary = {}


func _ready() -> void:
	rng.randomize()
	_generate_daily_lots()
	_build_ui()
	_populate_consign_list()
	_refresh_lot_ui()


func _generate_daily_lots() -> void:
	lots.clear()
	var start1 := maxi(roundi(float(GameState.get_card_valuation({ "card_id": "AC96-002", "grade_key": "9.0", "blueprint_id": "SLAB-002", "pop_count": 10 })) * 0.65), 2500)
	lots.append(AuctionEngine.create_lot("LOT-1", "经典 1996 初版《熔核烈焰龙》G9.0", "AC96-002", "9.0", start1, "vintage_slab", rng, false))

	lots.append(AuctionEngine.create_lot("LOT-2", "130pt 锻铜厚卡《熔岩铁砧守卫》G9.0", "AC03-015", "9.0", 48000, "sealed_case", rng, false))

	var grail_id := "ACG-027" if GameState.shop_tier < 5 else "ACG-028"
	var grail_c := DataRegistry.get_card(grail_id)
	lots.append(AuctionEngine.create_lot(
		"LOT-3",
		"压轴孤品：%s G9.5" % String(grail_c.get("name_cn", "错色苍焰龙")),
		grail_id,
		"9.5",
		120000 if grail_id == "ACG-027" else 350000,
		"grail",
		rng,
		false
	))


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#181C2E")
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

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	root.add_child(top_row)
	var subai_tex := CardArt.get_npc_portrait("subai")
	if subai_tex != null:
		var av := TextureRect.new()
		av.texture = subai_tex
		av.custom_minimum_size = Vector2(36, 36)
		av.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		av.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		av.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		top_row.add_child(av)
	top_row.add_child(UITheme.make_label("金色大厅拍卖会 · 周四公盘 / 周六孤品夜", UITheme.COL_GOLD, 18))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(sp)
	top_row.add_child(UITheme.make_label("倍速：", UITheme.COL_TEXT_MUTED, 13))
	for spd in [1.0, 2.0, 4.0]:
		var s_val := float(spd)
		var b := UITheme.make_button("%dx" % int(s_val), UITheme.COL_PANEL_BLUE, UITheme.COL_TEXT_LIGHT, UITheme.COL_BORDER_DARK, 6)
		b.pressed.connect(func():
			speed_mult = s_val
			_refresh_speed_btns()
		)
		top_row.add_child(b)
		speed_btns[int(s_val)] = b
	_refresh_speed_btns()

	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 14)
	root.add_child(mid)

	# LEFT: Main Auction Stage
	var stage := PanelContainer.new()
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.add_theme_stylebox_override("panel", UITheme.make_box(Color("#2B1F2E"), UITheme.COL_GOLD, 3, 18))
	mid.add_child(stage)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 10)
	stage.add_child(sv)

	var lot_tabs := HBoxContainer.new()
	lot_tabs.add_theme_constant_override("separation", 8)
	sv.add_child(lot_tabs)
	for i in range(lots.size()):
		var idx := i
		var tb := UITheme.make_button("拍品 %d" % (i + 1), UITheme.COL_PANEL_BLUE, UITheme.COL_TEXT_LIGHT, UITheme.COL_BORDER_DARK, 6)
		tb.pressed.connect(func():
			is_running = false
			current_lot_idx = idx
			_refresh_lot_ui()
		)
		lot_tabs.add_child(tb)

	var showcase_row := HBoxContainer.new()
	showcase_row.add_theme_constant_override("separation", 18)
	sv.add_child(showcase_row)

	var ped_frame := PanelContainer.new()
	ped_frame.custom_minimum_size = Vector2(140, 184)
	ped_frame.add_theme_stylebox_override("panel", UITheme.make_box(Color("#1A1424"), UITheme.COL_GOLD, 3, 8))
	showcase_row.add_child(ped_frame)

	lot_preview_rect = TextureRect.new()
	lot_preview_rect.custom_minimum_size = Vector2(120, 160)
	lot_preview_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lot_preview_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lot_preview_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ped_frame.add_child(lot_preview_rect)

	var info_vb := VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 8)
	showcase_row.add_child(info_vb)

	lbl_lot_title = UITheme.make_label("", UITheme.COL_CREAM, 19)
	lbl_lot_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_vb.add_child(lbl_lot_title)

	lbl_lot_state = UITheme.make_label("", Color("#8DF2C4"), 13)
	lbl_lot_state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_vb.add_child(lbl_lot_state)

	lbl_bid = UITheme.make_label("", UITheme.COL_GOLD, 30)
	info_vb.add_child(lbl_bid)

	lbl_bidder = UITheme.make_label("", UITheme.COL_TEXT_LIGHT, 14)
	info_vb.add_child(lbl_bidder)

	hammer_bar = ProgressBar.new()
	hammer_bar.min_value = 0.0
	hammer_bar.max_value = 3.0
	hammer_bar.value = 0.0
	hammer_bar.show_percentage = false
	hammer_bar.custom_minimum_size = Vector2(0, 12)
	info_vb.add_child(hammer_bar)

	lbl_log = UITheme.make_label("", Color("#FFE484"), 14)
	lbl_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sv.add_child(lbl_log)

	var ctrl_row := HBoxContainer.new()
	ctrl_row.add_theme_constant_override("separation", 10)
	sv.add_child(ctrl_row)

	btn_start = UITheme.make_button("开始叫价", UITheme.COL_TEAL, UITheme.COL_TEXT_LIGHT, UITheme.COL_BORDER_DARK, 10)
	btn_start.pressed.connect(func(): is_running = true; lbl_log.text = "拍卖师敲槌开拍！")
	ctrl_row.add_child(btn_start)

	btn_bid = UITheme.make_button("举牌加价！", UITheme.COL_GOLD, UITheme.COL_TEXT_INK, UITheme.COL_GOLD_DARK, 10)
	btn_bid.pressed.connect(_on_player_bid)
	ctrl_row.add_child(btn_bid)

	ctrl_row.add_child(UITheme.make_label("心理上限：", UITheme.COL_TEXT_MUTED, 12))
	spn_max_bid = SpinBox.new()
	spn_max_bid.min_value = 0
	spn_max_bid.max_value = 100000000
	spn_max_bid.step = 500
	spn_max_bid.value = 10000
	ctrl_row.add_child(spn_max_bid)

	btn_skip = UITheme.make_button("一键跳至落槌 →", UITheme.COL_CRIMSON, UITheme.COL_TEXT_LIGHT, UITheme.COL_GOLD, 10)
	btn_skip.pressed.connect(_on_skip_to_hammer)
	ctrl_row.add_child(btn_skip)

	# RIGHT: Player Consignment Panel
	var right_p := PanelContainer.new()
	right_p.custom_minimum_size = Vector2(310, 0)
	right_p.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_PANEL_DARK, UITheme.COL_BORDER_DARK, 3, 12))
	mid.add_child(right_p)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	right_p.add_child(rv)
	rv.add_child(UITheme.make_label("送拍自家高分评级砖", UITheme.COL_GOLD, 15))
	rv.add_child(UITheme.make_label("把仓库里的卡挂上拍卖台，让 AI 富豪竞价抢拍（最高可达市价 2.35 倍）！", UITheme.COL_TEXT_MUTED, 12))

	opt_consign = OptionButton.new()
	rv.add_child(opt_consign)

	var btn_consign := UITheme.make_button("立即挂拍此卡", UITheme.COL_GOLD, UITheme.COL_TEXT_INK, UITheme.COL_GOLD_DARK, 8)
	btn_consign.pressed.connect(_on_consign_selected)
	rv.add_child(btn_consign)

	UITheme.build_nav_bar(root, "auction", self)


func _refresh_speed_btns() -> void:
	for k in speed_btns.keys():
		var is_a := (int(k) == int(speed_mult))
		var b: Button = speed_btns[k]
		b.add_theme_stylebox_override("normal", UITheme.make_box(UITheme.COL_TEAL if is_a else UITheme.COL_PANEL_BLUE, UITheme.COL_GOLD if is_a else UITheme.COL_BORDER_DARK, 2, 6))


func _populate_consign_list() -> void:
	opt_consign.clear()
	var pre_idx := 0
	for i in range(GameState.inventory_cards.size()):
		var inst := GameState.inventory_cards[i]
		var c := DataRegistry.get_card(String(inst["card_id"]))
		opt_consign.add_item("%s | %s (%s)" % [inst["uid"], String(c.get("name_cn", "")), String(inst["grade_key"])])
		if String(inst["uid"]) == GameState.active_card_uid:
			pre_idx = i
	if opt_consign.item_count > 0:
		opt_consign.select(pre_idx)


func _process(delta: float) -> void:
	if not is_running or lots.is_empty():
		return
	var lot := lots[current_lot_idx]
	if String(lot["state"]) == "SOLD":
		is_running = false
		return
	tick_accum += delta * speed_mult
	if tick_accum >= 1.1:
		tick_accum = 0.0
		var prev_bid := int(lot["current_bid"])
		lot = AuctionEngine.advance_tick(lot)
		lots[current_lot_idx] = lot
		if int(lot["current_bid"]) > prev_bid:
			AudioSynth.play_beat_tick(false)
		if String(lot["state"]) == "SOLD":
			_settle_lot(lot)
		_refresh_lot_ui()


func _on_player_bid() -> void:
	var lot := lots[current_lot_idx]
	if bool(lot["is_player_consignment"]):
		lbl_log.text = "自家送拍品不能自己抬价哦，点击【开始叫价】或【一键跳至落槌】看成交！"
		return
	var next_bid := int(lot["current_bid"]) + int(lot["bid_step"])
	if GameState.gold < next_bid:
		lbl_log.text = "金币不足！加价需要 %s 金币。" % Valuation.format_gold(next_bid)
		return
	var res := AuctionEngine.place_player_bid(lot, next_bid)
	lots[current_lot_idx] = res["lot"]
	is_running = true
	AudioSynth.play_click()
	_refresh_lot_ui()


func _on_skip_to_hammer() -> void:
	var lot := lots[current_lot_idx]
	if String(lot["state"]) == "SOLD":
		return
	var cap_bid := mini(int(spn_max_bid.value), GameState.gold) if not bool(lot["is_player_consignment"]) else 0
	lot = AuctionEngine.auto_resolve_to_hammer(lot, cap_bid)
	lots[current_lot_idx] = lot
	is_running = false
	_settle_lot(lot)
	_refresh_lot_ui()


func _settle_lot(lot: Dictionary) -> void:
	AudioSynth.play_hammer_sold()
	var lid := String(lot["lot_id"])
	var price := int(lot["current_bid"])
	var msg := ""
	if bool(lot["is_player_consignment"]):
		GameState.gold += price
		GameState.reputation += 15
		msg = "🎉 送拍落槌！%s 以 %s 金币拍下你的藏品，已全额入账！" % [String(lot["highest_bidder"]), Valuation.format_gold(price)]
	elif bool(lot["is_player_high"]):
		if GameState.gold >= price:
			GameState.gold -= price
			var defs := ["surface_grime"] if String(lot["grade_key"]) != "9.5" else []
			var inst := GameState.add_card_instance(String(lot["card_id"]), defs, "金色大厅拍得")
			var upd := inst.duplicate(true)
			upd["is_slabbed"] = true
			upd["grade_key"] = String(lot["grade_key"])
			GameState.update_card_instance(upd)
			GameState.reputation += 30
			msg = "🎉 拍得成功！以 %s 金币拿下《%s》，已存入仓库！" % [Valuation.format_gold(price), String(lot["title"])]
		else:
			msg = "余额不足未能交割。"
	else:
		msg = "拍品被【%s】以 %s 拍走。" % [String(lot["highest_bidder"]), Valuation.format_gold(price)]
	settle_msgs[lid] = msg
	lbl_log.text = msg
	GameState.save_to_disk()
	UITheme.refresh_top_hud(hud_refs)


func _on_consign_selected() -> void:
	if GameState.inventory_cards.is_empty():
		lbl_log.text = "仓库暂无卡牌可送拍。"
		return
	var idx := clampi(opt_consign.selected, 0, GameState.inventory_cards.size() - 1)
	var inst := GameState.inventory_cards[idx]
	var c := DataRegistry.get_card(String(inst["card_id"]))
	var start_p := maxi(roundi(float(GameState.get_card_valuation(inst)) * 0.85), 200)
	var new_lot := AuctionEngine.create_lot(
		"CONSIGN-%d" % lots.size(),
		"【送拍】%s (%s)" % [String(c.get("name_cn", "")), String(inst["grade_key"])],
		String(inst["card_id"]),
		String(inst["grade_key"]),
		start_p,
		"consignment",
		rng,
		true
	)
	GameState.remove_card_instance(String(inst["uid"]))
	lots.append(new_lot)
	current_lot_idx = lots.size() - 1
	is_running = true
	AudioSynth.play_click()
	_populate_consign_list()
	_refresh_lot_ui()


func _refresh_lot_ui() -> void:
	if lots.is_empty():
		return
	var lot := lots[current_lot_idx]
	var cid := String(lot.get("card_id", "AC96-002"))
	var c_info := DataRegistry.get_card(cid)
	if lot_preview_rect != null:
		lot_preview_rect.texture = CardArt.get_texture(cid, String(c_info.get("faction", "ember")))
	lbl_lot_title.text = String(lot["title"])
	var intel_lv := int(GameState.skill_levels.get("auction_intel", 0))
	var intel_str := ""
	if intel_lv >= 1:
		var ceil_p := int(lot["ai_ceiling"])
		var fuzz := maxi(roundi(float(ceil_p) * (0.25 - float(mini(intel_lv, 5)) * 0.04)), 100)
		intel_str = "  |  [人脉情报] AI封顶约 %s~%s" % [Valuation.format_gold(maxi(ceil_p - fuzz, 100)), Valuation.format_gold(ceil_p + fuzz)]
	var st_s := String(lot["state"])
	if hammer_bar != null:
		match st_s:
			"BIDDING": hammer_bar.value = 0.5
			"GOING_ONCE": hammer_bar.value = 1.5
			"GOING_TWICE": hammer_bar.value = 2.4
			"SOLD": hammer_bar.value = 3.0
			_: hammer_bar.value = 0.0
	lbl_lot_state.text = "状态：%s  |  加价阶梯：%s%s" % [st_s, Valuation.format_gold(int(lot["bid_step"])), intel_str]
	lbl_bid.text = "%s 金币" % Valuation.format_gold(int(lot["current_bid"]))
	lbl_bidder.text = "当前最高出价：%s" % String(lot["highest_bidder"])
	var lid := String(lot["lot_id"])
	lbl_log.text = String(settle_msgs[lid]) if settle_msgs.has(lid) else String(lot["last_log"])
	var sold := st_s == "SOLD"
	btn_start.disabled = sold
	btn_bid.disabled = sold or bool(lot["is_player_consignment"])
	btn_skip.disabled = sold
	UITheme.refresh_top_hud(hud_refs)
