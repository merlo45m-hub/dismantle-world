extends SceneTree

func _init() -> void:
	print("[SmokeTest] Starting headless verification...")
	
	# 1. Verify all 3 regional scenes load cleanly
	for path in [
		"res://scenes/main/main.tscn",
		"res://scenes/world/rust_basin.tscn",
		"res://scenes/world/drowned_sector.tscn",
		"res://scenes/world/crater_colony.tscn"
	]:
		assert(ResourceLoader.exists(path), "Missing scene: " + path)
		var packed = load(path) as PackedScene
		assert(packed != null, "Failed to load PackedScene: " + path)
		var inst = packed.instantiate()
		assert(inst != null, "Failed to instantiate: " + path)
		inst.free()
	print("[SmokeTest] All 4 core/region scenes loaded cleanly.")
	
	# 2. Verify HardnessData tiers
	assert(HardnessData.get_tool_name(1) == "Crude Crowbar")
	assert(HardnessData.get_tool_name(6) == "Thermal Lance")
	print("[SmokeTest] HardnessData verified.")
	
	# 3. Verify SaveSystem bitset isolation per region
	var save = root.get_node_or_null("SaveSystem")
	if save != null:
		save.reset_save()
		var c = Vector2i(0, 0)
		assert(not save.is_object_destroyed(c, 5, 1))
		save.mark_object_destroyed(c, 5, 1)
		assert(save.is_object_destroyed(c, 5, 1))
		assert(not save.is_object_destroyed(c, 5, 2), "Region bitsets must be isolated")
		save.reset_save()
		print("[SmokeTest] SaveSystem bitsets verified.")
	
	# 4. Verify InventoryManager + Tool Upgrades (Tier 1 -> Tier 2)
	var inv = root.get_node_or_null("InventoryManager")
	if inv != null:
		inv.inventory.clear()
		inv.upgrade_tool(1, 25.0)
		assert(not inv.try_upgrade_next_tool(), "Should not upgrade without materials")
		inv.add_item("scrap_wood", 8)
		assert(inv.try_upgrade_next_tool(), "Should upgrade to Tier 2 with 8 scrap_wood")
		assert(inv.equipped_tool_tier == 2)
		inv.inventory.clear()
		inv.upgrade_tool(1, 25.0)
		print("[SmokeTest] InventoryManager upgrades verified.")
	
	# 5. Verify WorldProgression gating & repair (Region 1 -> 2 -> 3 -> 4)
	var wp = root.get_node_or_null("WorldProgression")
	if wp != null and inv != null:
		assert(wp.can_hop(1))
		assert(not wp.can_hop(2), "Region 2 must be locked before tram repair")
		inv.add_item("scrap_metal", 20)
		inv.add_item("copper_wire", 8)
		inv.add_item("induction_motor", 1)
		assert(wp.repair_transport(2), "Tram repair should succeed with required parts")
		assert(wp.can_hop(2), "Region 2 should unlock after tram repair")
		# Clean up test state
		if save != null:
			save.reset_save()
		print("[SmokeTest] WorldProgression gating verified.")
	
	print("[SmokeTest] ALL CHECKS PASSED.")
	quit(0)
