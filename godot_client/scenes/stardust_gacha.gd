extends Control
## Stardust Blueprint Pool ("抽蓝图不抽数值").
## Fully transparent odds, 120-pull hard pity, and crystal-clear signature card
## acquisition hints (fixing Pixel Gem Shop's confusing signature-gem issue!).

var hud_refs: Dictionary = {}
var lbl_pity: Label
var lbl_result: Label
var pool_list: VBoxContainer
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	_build_ui()
	_refresh_ui()


func _legacy_pool() -> Array:
	var arr: Array = []
	for b in DataRegistry.blueprints:
		if String(b.get("tier", "")) == "legacy_gacha":
			arr.append(b)
	return arr


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#1B1938")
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
	main_p.add_theme_stylebox_override("panel", UITheme.make_box(Color("#272452"), UITheme.COL_GOLD, 3, 16))
	root.add_child(main_p)

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 10)
	main_p.add_child(mv)

	var title := UITheme.make_label("星尘引航 · 传世卡砖蓝图池（只抽外观，零数值逼氪）", UITheme.COL_GOLD, 18)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mv.add_child(title)

	lbl_pity = UITheme.make_label("", Color("#9CE8FF"), 14)
	lbl_pity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mv.add_child(lbl_pity)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	mv.add_child(btn_row)

	var b1 := UITheme.make_button("引航 1 次（1 星尘券）", UITheme.COL_GOLD, UITheme.COL_TEXT_INK, UITheme.COL_GOLD_DARK, 12)
	b1.pressed.connect(func(): _do_pull(1))
	btn_row.add_child(b1)

	var b5 := UITheme.make_button("连抽 5 次（5 星尘券）", UITheme.COL_TEAL, UITheme.COL_TEXT_LIGHT, UITheme.COL_GOLD, 12)
	b5.pressed.connect(func(): _do_pull(5))
	btn_row.add_child(b5)

	lbl_result = UITheme.make_label("单抽概率：传世蓝图 8% | 保底 120 抽必出未拥有蓝图！", UITheme.COL_CREAM, 14)
	lbl_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mv.add_child(lbl_result)

	mv.add_child(UITheme.make_label("卡池内容与「本命孤品卡」获取途径完全公示：", UITheme.COL_GOLD, 13))
	pool_list = VBoxContainer.new()
	pool_list.add_theme_constant_override("separation", 6)
	mv.add_child(pool_list)

	UITheme.build_nav_bar(root, "gacha", self)


func _do_pull(count: int) -> void:
	if GameState.stardust_tickets < count:
		lbl_result.text = "星尘券不足！可通过完成成就、店铺升档与剧情获取。"
		return
	GameState.stardust_tickets -= count
	var pool := _legacy_pool()
	var lines: PackedStringArray = []
	for _i in range(count):
		var res := GachaDisplay.roll_blueprint(pool, GameState.unlocked_blueprints, GameState.stardust_pity_count, rng)
		GameState.stardust_pity_count = int(res["new_pity"])
		if String(res["tier"]) == "legacy_gacha":
			var bid := String(res["blueprint_id"])
			if bool(res["is_new"]):
				GameState.unlocked_blueprints.append(bid)
				lines.append("★ NEW 传世蓝图：%s！" % String(res["name_cn"]))
			else:
				GameState.gold += int(res["refund_gold"])
				lines.append("重复蓝图 %s → 折算 +%d 金币" % [String(res["name_cn"]), int(res["refund_gold"])])
			AudioSynth.play_bl10_fanfare()
		else:
			GameState.gold += int(res["refund_gold"])
			lines.append("%s (+%d 金币)" % [String(res["name_cn"]), int(res["refund_gold"])])
	lbl_result.text = "\n".join(lines)
	_refresh_ui()


func _refresh_ui() -> void:
	lbl_pity.text = "持有星尘券：%d  |  当前保底进度：%d / %d" % [GameState.stardust_tickets, GameState.stardust_pity_count, GachaDisplay.PITY_LIMIT]
	for ch in pool_list.get_children():
		ch.queue_free()
	for b in _legacy_pool():
		var owned: bool = String(b["blueprint_id"]) in GameState.unlocked_blueprints
		var card_row := PanelContainer.new()
		card_row.add_theme_stylebox_override("panel", UITheme.make_box(Color("#36316B") if not owned else Color("#234B45"), UITheme.COL_GOLD if owned else UITheme.COL_BORDER_DARK, 2, 8))
		pool_list.add_child(card_row)
		var l := UITheme.make_label("%s  [%s] — %s" % [
			String(b["name_cn"]),
			"已解锁" if owned else "未拥有",
			String(b.get("signature_obtain_hint", "")),
		], UITheme.COL_TEXT_LIGHT, 12)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card_row.add_child(l)
	UITheme.refresh_top_hud(hud_refs)
