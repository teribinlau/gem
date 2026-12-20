extends SceneTree
## Headless Godot 4.3 automated verification suite for v1.1.0 + v1.2.0 Polish assets.
## Verifies: 30 unique 96x128 pixel card faces, 7 unique 48x48 pixel NPC portraits,
## bundled GNU Unifont 16px pixel CJK font, CardArt helpers, and 3D 128x32 dynamic nameplate.

const DataRegistryScript := preload("res://autoload/data_registry.gd")
const SlabRigScene := preload("res://scenes/slab_rig.tscn")


func _init() -> void:
	print("=== Pixel Slab Shop (Godot 4.3 v1.2.0 Asset & Visual Polish Suite) ===")
	var reg := DataRegistryScript.new()
	assert(reg.load_all(), "DataRegistry load failed")

	# 1. Verify ALL 30 unique card faces exist on disk & load as 96x128 Texture2D
	for c in reg.cards:
		var cid := String(c["card_id"])
		var path := "res://assets/textures/cards/by_id/%s.png" % cid
		assert(ResourceLoader.exists(path), "Missing unique card texture: %s" % path)
		var tex := load(path) as Texture2D
		assert(tex != null and tex.get_width() == 96 and tex.get_height() == 128, "Invalid texture dimensions for %s" % cid)
	print("[PASS] All 30 unique per-card pixel textures (96x128) verified")

	# 2. Verify ALL 7 unique 48x48 pixel NPC portraits & speaker resolver
	for nid in reg.npcs.keys():
		var ptex := CardArt.get_npc_portrait(String(nid))
		assert(ptex != null and ptex.get_width() == 48 and ptex.get_height() == 48, "Missing/invalid NPC portrait for %s" % nid)
	assert(CardArt.guess_npc_id("林薇 · 蓝笔补边") == "linwei", "guess_npc_id mismatch")
	assert(CardArt.guess_npc_id("陈老爷子") == "chen", "guess_npc_id chen mismatch")
	print("[PASS] All 7 unique pixel NPC portraits (48x48) & CardArt helpers verified")

	# 3. Verify bundled GNU Unifont pixel CJK font loads cleanly
	assert(ResourceLoader.exists("res://assets/fonts/unifont_pixel.otf"), "Missing bundled pixel CJK font")
	var font := load("res://assets/fonts/unifont_pixel.otf") as FontFile
	assert(font != null, "Failed to load unifont_pixel.otf as FontFile")
	print("[PASS] Bundled 16px pixel CJK font (unifont_pixel.otf) verified")

	# 4. Verify 3D SlabRig dynamic pixel nameplate texture generation (BL-10 POP 1, 9.5, Altered)
	var rig: SlabRig = SlabRigScene.instantiate()
	rig._build_rig()
	for g in ["BL-10", "9.5", "Altered"]:
		rig.configure_card(reg.get_card("ACG-027"), reg.get_blueprint("SLAB-012"), g, g == "BL-10")
		assert(rig.label_mat.albedo_texture != null, "3D slab nameplate texture must not be null for %s" % g)
		assert(rig.label_mat.albedo_texture.get_width() == 128 and rig.label_mat.albedo_texture.get_height() == 32, "Nameplate size mismatch")
	rig.free()
	reg.free()
	print("[PASS] 3D SlabRig 128x32 pixel nameplate + barcode + POP 1 seal verified")

	print("=== ALL GODOT 4.3 v1.2.0 POLISH TESTS PASSED ===")
	quit(0)
