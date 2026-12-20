class_name CardArt
extends RefCounted
## Autoload-free loader for bespoke per-card pixel artwork (by_id/<card_id>.png).

const FALLBACK_FACTION_TEX := {
	"ember": preload("res://assets/textures/cards/card_ember_dragon.png"),
	"tide": preload("res://assets/textures/cards/card_tide_leviathan.png"),
	"verdant": preload("res://assets/textures/cards/card_verdant_treant.png"),
	"astral": preload("res://assets/textures/cards/card_astral_oracle.png"),
}


static func get_texture(card_id: String, faction: String = "ember") -> Texture2D:
	var unique_path := "res://assets/textures/cards/by_id/%s.png" % card_id
	if ResourceLoader.exists(unique_path):
		var tex := load(unique_path) as Texture2D
		if tex != null:
			return tex
	return FALLBACK_FACTION_TEX.get(faction, FALLBACK_FACTION_TEX["ember"])


static func get_npc_portrait(npc_id: String) -> Texture2D:
	var p := "res://assets/textures/npcs/npc_%s.png" % npc_id
	if ResourceLoader.exists(p):
		var tex := load(p) as Texture2D
		if tex != null:
			return tex
	return null


static func guess_npc_id(text: String) -> String:
	const MAP := {
		"小栗": "xiaoli",
		"林薇": "linwei",
		"周明": "zhouming",
		"老吴": "laowu",
		"陈老爷子": "chen",
		"阿凯": "akai",
		"苏白": "subai",
	}
	for k in MAP.keys():
		if text.find(String(k)) != -1:
			return String(MAP[k])
	return ""
