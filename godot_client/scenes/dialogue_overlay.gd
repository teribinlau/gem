extends Control
## NPC Story Event Runner (v1.2.0) driven by data/dialogues_day1_3.json (Day 1-7, 10 events).
## Features pixel NPC portrait frame, typewriter reveal (click/Enter to skip),
## <=25-char UI tip badge, and choice reward chips.

const TYPEWRITER_CPS := 34.0

var event_data: Dictionary = {}
var line_idx: int = 0
var full_line_text: String = ""
var visible_chars_f: float = 0.0
var line_done: bool = false

var lbl_title: Label
var lbl_tip: Label
var portrait_rect: TextureRect
var portrait_frame: PanelContainer
var lbl_speaker: Label
var lbl_role: Label
var lbl_text: Label
var lbl_progress: Label
var choices_box: VBoxContainer
var btn_next: Button


func _ready() -> void:
	event_data = _find_event(GameState.active_story_event_id)
	if event_data.is_empty():
		event_data = GameState.get_next_unseen_story_event()
	if event_data.is_empty() and not DataRegistry.story_events.is_empty():
		event_data = DataRegistry.story_events[0]
	_build_ui()
	_refresh_line()


func _find_event(eid: String) -> Dictionary:
	for ev in DataRegistry.story_events:
		if String(ev.get("event_id", "")) == eid:
			return ev
	return {}


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#121B33")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(820, 470)
	card.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_CREAM, UITheme.COL_GOLD, 4, 22))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	lbl_title = UITheme.make_label("", UITheme.COL_TEXT_INK, 22)
	lbl_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(lbl_title)
	lbl_progress = UITheme.make_label("", Color("#5C6275"), 12)
	hdr.add_child(lbl_progress)

	var tip_panel := PanelContainer.new()
	tip_panel.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_TEAL, UITheme.COL_BORDER_DARK, 2, 6))
	vb.add_child(tip_panel)
	lbl_tip = UITheme.make_label("", Color("#FFFFFF"), 13)
	tip_panel.add_child(lbl_tip)

	var dlg_box := PanelContainer.new()
	dlg_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dlg_box.add_theme_stylebox_override("panel", UITheme.make_box(Color("#FFFBF0"), UITheme.COL_BORDER_DARK, 2, 16))
	vb.add_child(dlg_box)

	var dlg_row := HBoxContainer.new()
	dlg_row.add_theme_constant_override("separation", 16)
	dlg_box.add_child(dlg_row)

	portrait_frame = PanelContainer.new()
	portrait_frame.custom_minimum_size = Vector2(116, 116)
	portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	portrait_frame.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_PANEL_DARK, UITheme.COL_GOLD, 2, 6))
	dlg_row.add_child(portrait_frame)

	portrait_rect = TextureRect.new()
	portrait_rect.custom_minimum_size = Vector2(96, 96)
	portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait_frame.add_child(portrait_rect)

	var dv := VBoxContainer.new()
	dv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dv.add_theme_constant_override("separation", 8)
	dlg_row.add_child(dv)

	var spk_row := HBoxContainer.new()
	spk_row.add_theme_constant_override("separation", 8)
	dv.add_child(spk_row)
	lbl_speaker = UITheme.make_label("", Color("#A83820"), 17)
	spk_row.add_child(lbl_speaker)
	lbl_role = UITheme.make_label("", Color("#6A7084"), 12)
	spk_row.add_child(lbl_role)

	lbl_text = UITheme.make_label("", UITheme.COL_TEXT_INK, 16)
	lbl_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(lbl_text)

	btn_next = UITheme.make_button("继续 → (Space/Enter)", UITheme.COL_GOLD, UITheme.COL_TEXT_INK, UITheme.COL_GOLD_DARK, 10)
	btn_next.pressed.connect(_on_next_line)
	vb.add_child(btn_next)

	choices_box = VBoxContainer.new()
	choices_box.visible = false
	choices_box.add_theme_constant_override("separation", 8)
	vb.add_child(choices_box)


func _process(delta: float) -> void:
	if line_done or full_line_text.is_empty():
		return
	visible_chars_f += delta * TYPEWRITER_CPS
	var n := mini(int(visible_chars_f), full_line_text.length())
	lbl_text.visible_characters = n
	if n >= full_line_text.length():
		_finish_current_line()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k := event as InputEventKey
		if k.keycode == KEY_SPACE or k.keycode == KEY_ENTER:
			if not line_done:
				_finish_current_line()
			elif btn_next.visible:
				_on_next_line()


func _finish_current_line() -> void:
	line_done = true
	lbl_text.visible_characters = -1
	var lines: Array = event_data.get("lines", [])
	if line_idx >= lines.size() - 1:
		btn_next.visible = false
		_show_choices()


func _refresh_line() -> void:
	if event_data.is_empty():
		get_tree().change_scene_to_file("res://scenes/main_hub.tscn")
		return
	var day_n := int(event_data.get("day", 1))
	lbl_title.text = "第 %d 天剧情 · %s" % [day_n, String(event_data.get("title", ""))]
	lbl_tip.text = "操作提示：%s" % String(event_data.get("ui_tip", ""))

	var lines: Array = event_data.get("lines", [])
	lbl_progress.text = "%d / %d" % [mini(line_idx + 1, lines.size()), maxi(lines.size(), 1)]

	var npc_id := String(event_data.get("npc_id", ""))
	if line_idx < lines.size():
		var ln: Dictionary = lines[line_idx]
		var spk := String(ln.get("speaker", "旁白"))
		lbl_speaker.text = spk
		var spk_npc_id := CardArt.guess_npc_id(spk)
		var show_nid := spk_npc_id if spk_npc_id != "" else npc_id
		var npc_info: Dictionary = DataRegistry.npcs.get(show_nid, {})
		lbl_role.text = ("· %s" % String(npc_info.get("role", ""))) if spk != "旁白" and not npc_info.is_empty() else ""

		var ptex := CardArt.get_npc_portrait(show_nid)
		portrait_frame.visible = (ptex != null)
		portrait_rect.texture = ptex
		portrait_rect.modulate = Color(0.75, 0.78, 0.85, 0.85) if spk == "旁白" else Color(1, 1, 1, 1)

		full_line_text = String(ln.get("text", ""))
		lbl_text.text = full_line_text
		lbl_text.visible_characters = 0
		visible_chars_f = 0.0
		line_done = false
		btn_next.visible = true
		choices_box.visible = false


func _on_next_line() -> void:
	AudioSynth.play_click()
	if not line_done:
		_finish_current_line()
		return
	line_idx += 1
	_refresh_line()


func _format_choice_rewards(cd: Dictionary) -> String:
	var tags: PackedStringArray = []
	if int(cd.get("affinity", 0)) > 0:
		tags.append("好感+%d" % int(cd["affinity"]))
	if int(cd.get("rep", 0)) > 0:
		tags.append("声望+%d" % int(cd["rep"]))
	if int(cd.get("gold_delta", 0)) > 0:
		tags.append("金币+%d" % int(cd["gold_delta"]))
	if int(cd.get("stardust", 0)) > 0:
		tags.append("星尘券+%d" % int(cd["stardust"]))
	if String(cd.get("unlock_blueprint", "")) != "":
		tags.append("解锁蓝图 %s" % String(cd["unlock_blueprint"]))
	return "  [%s]" % " · ".join(tags) if not tags.is_empty() else ""


func _show_choices() -> void:
	choices_box.visible = true
	for ch in choices_box.get_children():
		ch.queue_free()
	for ch_dict in event_data.get("choices", []):
		var cd: Dictionary = ch_dict
		var label_txt := "%s%s" % [String(cd.get("label", "确认")), _format_choice_rewards(cd)]
		var btn := UITheme.make_button(label_txt, UITheme.COL_GOLD, UITheme.COL_TEXT_INK, UITheme.COL_GOLD_DARK, 10)
		btn.pressed.connect(func():
			AudioSynth.play_hit_perfect()
			GameState.apply_story_choice(event_data, cd)
			get_tree().change_scene_to_file("res://scenes/main_hub.tscn")
		)
		choices_box.add_child(btn)
