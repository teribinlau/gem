extends Node
## Single source of truth loader for shared data/*.json tables (Godot 4.3).
## Mirrors taptap_lua_client/scripts/data_loader.lua 1:1.

const DATA_DIR := "res://data/"

var factions: Dictionary = {}
var rarities: Dictionary = {}
var cards: Array[Dictionary] = []
var cards_by_id: Dictionary = {}

var tools: Dictionary = {}
var defects: Array[Dictionary] = []
var defects_by_id: Dictionary = {}

var blueprints: Array[Dictionary] = []
var blueprints_by_id: Dictionary = {}

var grade_multipliers: Dictionary = {}
var pop_multipliers: Dictionary = {}
var shop_tiers: Array[Dictionary] = []
var sealed_packs: Array[Dictionary] = []
var workshop_upgrades: Array[Dictionary] = []
var market_ticker_events: Array[Dictionary] = []
var npcs: Dictionary = {}
var story_events: Array[Dictionary] = []

var is_loaded: bool = false


func _ready() -> void:
	load_all()


func load_all() -> bool:
	var cards_doc := _read_json(DATA_DIR + "cards_mvp30.json")
	var defects_doc := _read_json(DATA_DIR + "defects_catalog.json")
	var slabs_doc := _read_json(DATA_DIR + "slab_blueprints.json")
	var econ_doc := _read_json(DATA_DIR + "economy_tables.json")
	var dlg_doc := _read_json(DATA_DIR + "dialogues_day1_3.json")

	if cards_doc.is_empty() or defects_doc.is_empty() or slabs_doc.is_empty() or econ_doc.is_empty() or dlg_doc.is_empty():
		push_error("DataRegistry: Failed to load one or more core JSON files from %s" % DATA_DIR)
		is_loaded = false
		return false

	factions = cards_doc.get("factions", {})
	rarities = cards_doc.get("rarities", {})
	cards.clear()
	cards_by_id.clear()
	for entry in cards_doc.get("cards", []):
		var card_dict: Dictionary = entry
		cards.append(card_dict)
		cards_by_id[String(card_dict["card_id"])] = card_dict

	tools = defects_doc.get("tools", {})
	defects.clear()
	defects_by_id.clear()
	for entry in defects_doc.get("defects", []):
		var d: Dictionary = entry
		defects.append(d)
		defects_by_id[String(d["defect_id"])] = d

	blueprints.clear()
	blueprints_by_id.clear()
	for entry in slabs_doc.get("blueprints", []):
		var b: Dictionary = entry
		blueprints.append(b)
		blueprints_by_id[String(b["blueprint_id"])] = b

	grade_multipliers = econ_doc.get("grade_multipliers", {})
	pop_multipliers = econ_doc.get("pop_multipliers", {})
	shop_tiers.clear()
	for entry in econ_doc.get("shop_tiers", []):
		shop_tiers.append(entry)
	sealed_packs.clear()
	for entry in econ_doc.get("sealed_packs", []):
		sealed_packs.append(entry)
	workshop_upgrades.clear()
	for entry in econ_doc.get("workshop_upgrades", []):
		workshop_upgrades.append(entry)
	market_ticker_events.clear()
	for entry in econ_doc.get("market_ticker_events", []):
		market_ticker_events.append(entry)

	npcs = dlg_doc.get("npcs", {})
	story_events.clear()
	for entry in dlg_doc.get("events", []):
		story_events.append(entry)

	is_loaded = true
	return true


func get_card(card_id: String) -> Dictionary:
	return cards_by_id.get(card_id, {})


func get_defect(defect_id: String) -> Dictionary:
	return defects_by_id.get(defect_id, {})


func get_blueprint(blueprint_id: String) -> Dictionary:
	return blueprints_by_id.get(blueprint_id, {})


func get_rarity(rarity_code: String) -> Dictionary:
	return rarities.get(rarity_code, {})


func get_faction(faction_id: String) -> Dictionary:
	return factions.get(faction_id, {})


func get_shop_tier(tier_level: int) -> Dictionary:
	for t in shop_tiers:
		if int(t.get("tier", 0)) == tier_level:
			return t
	return {}


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("DataRegistry: Missing file %s" % path)
		return {}
	var raw := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("DataRegistry: Invalid JSON object in %s" % path)
		return {}
	return parsed
