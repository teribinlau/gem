extends Control
## NPC Story Event Runner driven directly by data/dialogues_day1_3.json.
## Shows crisp dialogue lines, <=25-char UI tip badge, and choice rewards
## (NPC affinity, reputation, gold, stardust tickets, blueprint unlocks).

var event_data: Dictionary = {}
var line_idx: int = 0

var lbl_title: Label
var lbl_tip: Label
var lbl_speaker: Label
var lbl_text: Label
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
	card.custom_minimum_size = Vector2(760, 420)
	card.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_CREAM, UITheme.COL_GOLD, 4, 24))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	lbl_title = UITheme.make_label("", UITheme.COL_TEXT_INK, 22)
	vb.add_child(lbl_title)

	var tip_panel := PanelContainer.new()
	tip_panel.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_TEAL, UITheme.COL_BORDER_DARK, 2, 6))
	vb.add_child(tip_panel)
	lbl_tip = UITheme.make_label("", Color("#FFFFFF"), 13)
	tip_panel.add_child(lbl_tip)

	var dlg_box := PanelContainer.new()
	dlg_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dlg_box.add_theme_stylebox_override("panel", UITheme.make_box(Color("#FFFBF0"), UITheme.COL_BORDER_DARK, 2, 16))
	vb.add_child(dlg_box)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	dlg_box.add_child(dv)

	lbl_speaker = UITheme.make_label("", Color("#A83820"), 16)
	dv.add_child(lbl_speaker)
	lbl_text = UITheme.make_label("", UITheme.COL_TEXT_INK, 16)
	lbl_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(lbl_text)

	btn_next = UITheme.make_button("继续 →", UITheme.COL_GOLD, UITheme.COL_TEXT_INK, UITheme.COL_GOLD_DARK, 10)
	btn_next.pressed.connect(_on_next_line)
	vb.add_child(btn_next)

	choices_box = VBoxContainer.new()
	choices_box.visible = false
	choices_box.add_theme_constant_override("separation", 8)
	vb.add_child(choices_box)


func _refresh_line() -> void:
	if event_data.is_empty():
		get_tree().change_scene_to_file("res://scenes/main_hub.tscn")
		return
	lbl_title.text = "剧情事件 · %s" % String(event_data.get("title", ""))
	lbl_tip.text = "操作提示：%s" % String(event_data.get("ui_tip", ""))
	var lines: Array = event_data.get("lines", [])
	if line_idx < lines.size():
		var ln: Dictionary = lines[line_idx]
		lbl_speaker.text = String(ln.get("speaker", "旁白"))
		lbl_text.text = String(ln.get("text", ""))
		btn_next.visible = true
		choices_box.visible = false
	if line_idx >= lines.size() - 1:
		btn_next.visible = false
		_show_choices()


func _on_next_line() -> void:
	AudioSynth.play_click()
	line_idx += 1
	_refresh_line()


func _show_choices() -> void:
	choices_box.visible = true
	for ch in choices_box.get_children():
		ch.queue_free()
	for ch_dict in event_data.get("choices", []):
		var cd: Dictionary = ch_dict
		var btn := UITheme.make_button(String(cd.get("label", "确认")), UITheme.COL_GOLD, UITheme.COL_TEXT_INK, UITheme.COL_GOLD_DARK, 10)
		btn.pressed.connect(func():
			AudioSynth.play_click()
			GameState.apply_story_choice(event_data, cd)
			get_tree().change_scene_to_file("res://scenes/main_hub.tscn")
		)
		choices_box.add_child(btn)
