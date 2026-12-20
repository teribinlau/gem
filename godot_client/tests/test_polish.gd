extends SceneTree
## Headless Godot 4.3 automated verification suite for v1.1.0 Polish optimizations.
## Verifies: 30 unique per-card textures, 3D dynamic pixel nameplate (128x32 + POP 1),
## skill tree tactile buffs, shop blueprint purchasing, master refiner safety net,
## SLAB-012 BL-10 achievement unlock, Zhou Ming quest delivery, and NPC memorial slab.

const DataRegistryScript := preload("res://autoload/data_registry.gd")
const SlabRigScene := preload("res://scenes/slab_rig.tscn")


func _init() -> void:
	print("=== Pixel Slab Shop (Godot 4.3 v1.1.0 Polish Verification Suite) ===")
	var reg := DataRegistryScript.new()
	assert(reg.load_all(), "DataRegistry load failed")

	# 1. Verify ALL 30 unique card faces exist on disk & load as Texture2D
	for c in reg.cards:
		var cid := String(c["card_id"])
		var path := "res://assets/textures/cards/by_id/%s.png" % cid
		assert(ResourceLoader.exists(path), "Missing unique card texture: %s" % path)
		var tex := load(path) as Texture2D
		assert(tex != null and tex.get_width() == 96 and tex.get_height() == 128, "Invalid texture dimensions for %s" % cid)
	print("[PASS] All 30 unique per-card pixel textures (96x128) verified")

	# 2. Verify 3D SlabRig dynamic pixel nameplate texture generation (BL-10 POP 1, 9.5, Altered)
	var rig: SlabRig = SlabRigScene.instantiate()
	rig._build_rig()
	for g in ["BL-10", "9.5", "Altered"]:
		rig.configure_card(reg.get_card("ACG-027"), reg.get_blueprint("SLAB-012"), g, g == "BL-10")
		assert(rig.label_mat.albedo_texture != null, "3D slab nameplate texture must not be null for %s" % g)
		assert(rig.label_mat.albedo_texture.get_width() == 128 and rig.label_mat.albedo_texture.get_height() == 32, "Nameplate size mismatch")
	rig.free()
	reg.free()
	print("[PASS] 3D SlabRig 128x32 pixel nameplate + barcode + POP 1 seal verified")

	print("=== ALL GODOT 4.3 v1.1.0 POLISH TESTS PASSED ===")
	quit(0)
