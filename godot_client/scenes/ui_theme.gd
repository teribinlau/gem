class_name UITheme
extends RefCounted
## Shared PixelForge UI styling helpers (v1.1.0 Polish).
## Adds unified per-card unique pixel texture loader (by_id/<card_id>.png)
## and live unclaimed achievement red-dot badge on the bottom navigation bar.

const COL_BG_NAVY := Color("#162B54")
const COL_PANEL_BLUE := Color("#203D78")
const COL_PANEL_DARK := Color("#13254A")
const COL_BORDER_DARK := Color("#0D1830")
const COL_CREAM := Color("#F2ECE0")
const COL_CREAM_DARK := Color("#E2D8C4")
const COL_GOLD := Color("#F2C14E")
const COL_GOLD_DARK := Color("#4A3408")
const COL_TEAL := Color("#249184")
const COL_CRIMSON := Color("#C83E3B")
const COL_GREEN := Color("#3BB273")
const COL_TEXT_LIGHT := Color("#F0F5FC")
const COL_TEXT_MUTED := Color("#A8C2E8")
const COL_TEXT_INK := Color("#1E222E")

static func get_card_texture(card_id: String, faction: String = "ember") -> Texture2D:
	return CardArt.get_texture(card_id, faction)


static func make_box(bg: Color, border: Color, border_w: int = 2, pad: int = 10) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.border_width_left = border_w
	st.border_width_right = border_w
	st.border_width_top = border_w
	st.border_width_bottom = border_w
	st.corner_radius_top_left = 0
	st.corner_radius_top_right = 0
	st.corner_radius_bottom_left = 0
	st.corner_radius_bottom_right = 0
	st.shadow_color = Color(0.04, 0.06, 0.12, 0.55)
	st.shadow_size = 0
	st.shadow_offset = Vector2(3, 3)
	st.content_margin_left = pad
	st.content_margin_right = pad
	st.content_margin_top = pad
	st.content_margin_bottom = pad
	return st


static func make_button(text: String, bg: Color, text_col: Color, border: Color = COL_BORDER_DARK, pad: int = 8) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.add_theme_stylebox_override("normal", make_box(bg, border, 2, pad))
	btn.add_theme_stylebox_override("hover", make_box(bg.lightened(0.10), border, 2, pad))
	btn.add_theme_stylebox_override("pressed", make_box(bg.darkened(0.14), border, 2, pad))
	btn.add_theme_stylebox_override("disabled", make_box(Color("#475166"), Color("#252B38"), 2, pad))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_disabled_color", Color("#98A2B8"))
	return btn


static func make_label(text: String, color: Color = COL_TEXT_LIGHT, font_size: int = 14) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", font_size)
	return l


static func build_top_hud(parent: Node) -> Dictionary:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", make_box(COL_PANEL_DARK, COL_BORDER_DARK, 2, 8))
	parent.add_child(bar)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	bar.add_child(h)

	var lbl_day := make_label("", COL_GOLD, 14)
	var lbl_tier := make_label("", Color("#8AE2D8"), 14)
	var lbl_gold := make_label("", Color("#FFE484"), 15)
	var lbl_rep := make_label("", COL_TEXT_LIGHT, 13)
	var lbl_vault := make_label("", COL_TEXT_MUTED, 13)
	var lbl_event := make_label("", Color("#FFBE86"), 13)

	h.add_child(lbl_day)
	h.add_child(lbl_tier)
	h.add_child(lbl_gold)
	h.add_child(lbl_rep)
	h.add_child(lbl_vault)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(spacer)
	h.add_child(lbl_event)

	var refs := {
		"day": lbl_day,
		"tier": lbl_tier,
		"gold": lbl_gold,
		"rep": lbl_rep,
		"vault": lbl_vault,
		"event": lbl_event,
	}
	refresh_top_hud(refs)
	return refs


static func refresh_top_hud(refs: Dictionary) -> void:
	var tdata := DataRegistry.get_shop_tier(GameState.shop_tier)
	refs["day"].text = "第 %d 天 · %s" % [GameState.day, GameState.weekday_label()]
	refs["tier"].text = "%d档 %s" % [GameState.shop_tier, String(tdata.get("name_cn", ""))]
	refs["gold"].text = "金币：%s" % Valuation.format_gold(GameState.gold)
	refs["rep"].text = "声望：%d | 匠心：%d" % [GameState.reputation, GameState.craft_points]
	refs["vault"].text = "库存：%d | 星尘：%d" % [GameState.inventory_cards.size(), GameState.stardust_tickets]
	var unclaimed := GameState.get_unclaimed_achievement_count()
	refs["event"].text = ("🏆 有 %d 项成就可领！ | " % unclaimed if unclaimed > 0 else "") + GameState.weekday_event_hint()


static func build_nav_bar(parent: Node, active_tab: String, owner_node: Node) -> void:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", make_box(COL_PANEL_DARK, COL_BORDER_DARK, 2, 6))
	parent.add_child(bar)

	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	bar.add_child(h)

	var unclaimed := GameState.get_unclaimed_achievement_count()
	var mus_label := ("博物馆·成就(+%d)" % unclaimed) if unclaimed > 0 else "博物馆·成就"
	var tabs := [
		["shop", "店铺", "res://scenes/main_hub.tscn"],
		["craft", "工坊", "res://scenes/craft_workshop.tscn"],
		["vault", "仓库", "res://scenes/vault_view.tscn"],
		["auction", "拍卖厅", "res://scenes/auction_hall.tscn"],
		["gacha", "引航抽卡", "res://scenes/stardust_gacha.tscn"],
		["codex", "图鉴·镇民", "res://scenes/collection_wall.tscn"],
		["museum", mus_label, "res://scenes/museum_hall.tscn"],
		["showcase", "3D展卡", "res://scenes/showcase_demo.tscn"],
	]
	for t in tabs:
		var is_active := String(t[0]) == active_tab
		var is_notify := (String(t[0]) == "museum" and unclaimed > 0 and not is_active)
		var btn := make_button(
			String(t[1]),
			COL_TEAL if is_active else (Color("#7D3B2E") if is_notify else COL_PANEL_BLUE),
			COL_TEXT_LIGHT,
			COL_GOLD if (is_active or is_notify) else COL_BORDER_DARK,
			7
		)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var scene_path := String(t[2])
		btn.pressed.connect(func():
			if not is_active:
				AudioSynth.play_click()
				owner_node.get_tree().change_scene_to_file(scene_path)
		)
		h.add_child(btn)
