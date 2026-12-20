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
