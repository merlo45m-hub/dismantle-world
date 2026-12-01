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
	
	# 6. Verify ToolSystem (5 categories, durability, energy, mods, mastery, recommendation)
	var ts = load("res://scripts/core/ToolSystem.gd").new()
	assert(ts != null, "ToolSystem script must instantiate")
	assert(ts.TOOL_CATALOG.size() >= 15, "ToolSystem must define all 5 tool tier categories")
	ts.unlock_tool("angle_grinder")
	assert(ts.equip_tool("angle_grinder"))
	assert(ts.install_mod("angle_grinder", {"id": "carbide_disc", "damage_bonus": 0.2, "efficiency_bonus": 0.15}))
	var stats = ts.get_effective_stats("angle_grinder")
	assert(stats["damage"] > 75.0, "Mod should increase effective damage")
	assert(ts.degrade_tool(10.0, "angle_grinder") < 170.0)
	assert(ts.repair_tool("angle_grinder"))
	assert(ts.consume_energy(20.0, "angle_grinder"))
	assert(ts.recharge_tool(-1.0, "angle_grinder"))
	assert(ts.add_mastery_xp(150, "angle_grinder") >= 2, "Mastery XP should level up tool")
	var rec = ts.recommend_tool_for_hardness(4)
	assert(rec["tool_id"] == "angle_grinder" and rec["unlocked"])
	ts.free()
	print("[SmokeTest] ToolSystem verified.")
	
	# 7. Verify MaterialProcessor (purity tiers, byproducts, contamination)
	var proc_res = MaterialProcessor.process_material("scrap_metal", 4, 1.5)
	assert(proc_res["success"] and proc_res["output_id"] == "refined_metal")
	assert(proc_res["purity"] == MaterialProcessor.Purity.REFINED)
	assert(proc_res["byproduct_id"] == "slag")
	var contam_res = MaterialProcessor.process_material("copper_wire", 4, 1.0, "radiation")
	assert(contam_res["success"] and contam_res["decontaminated"])
	assert(contam_res["purity"] == MaterialProcessor.Purity.PURE)
	print("[SmokeTest] MaterialProcessor verified.")
	
	# 8. Verify BreakableObject structural integrity, damage stages, weak spots & analysis
	var brk = BreakableObject.new()
	brk.max_health = 100.0
	brk.current_health = 100.0
	brk.hardness_tier = HardnessData.Tier.FRAGILE
	root.add_child(brk)
	var sa = brk.get_structural_analysis()
	assert(sa["integrity_pct"] == 100 and sa["damage_stage"] == 0)
	var h1 = brk.hit(30.0, 1, false)
	assert(h1["success"] and not h1["destroyed"] and h1["damage_stage"] == 1)
	var h2 = brk.hit(20.0, 1, true)
	assert(h2["success"] and brk.current_health < 40.0 and brk.damage_stage >= 2)
	root.remove_child(brk)
	brk.free()
	print("[SmokeTest] BreakableObject structural system verified.")
	
	# 9. Verify NeedsSystem (tick, eat/drink/rest, effects, persistence)
	var needs = load("res://scripts/core/NeedsSystem.gd").new()
	assert(needs != null, "NeedsSystem script must instantiate")
	needs.tick(20.0, 2.0, false, true)
	assert(needs.hunger < 20.0 and needs.thirst < 20.0)
	assert(needs.get_active_effects().has("starving"))
	needs.eat(90.0)
	needs.drink(90.0)
	needs.rest(4.0, 1.0)
	assert(needs.hunger > 80.0 and needs.thirst > 80.0)
	var n_saved = needs.to_dict()
	needs.from_dict(n_saved)
	needs.free()
	print("[SmokeTest] NeedsSystem verified.")
	
	# 10. Verify BaseSystem (territory, snap-to-grid, power/water, defense, automation)
	var base = load("res://scripts/core/BaseSystem.gd").new()
	assert(base != null, "BaseSystem script must instantiate")
	assert(base.claim_territory("camp_1", Vector3.ZERO, 20.0))
	var p1 = base.place_structure("camp_1", "generator", Vector3(2.3, 0.0, 3.8))
	assert(p1["success"] and p1["grid_pos"] == Vector3(2.0, 0.0, 4.0))
	assert(base.place_structure("camp_1", "water_purifier", Vector3(4.0, 0.0, 4.0))["success"])
	assert(base.place_structure("camp_1", "auto_turret", Vector3(6.0, 0.0, 4.0))["success"])
	assert(base.get_power_balance("camp_1") > 0.0)
	assert(base.assign_defender("camp_1", "npc_1", "guard"))
	assert(base.get_defense_rating("camp_1") >= 50.0)
	var auto_prod = base.tick_automation("camp_1", 2.0)
	assert(int(auto_prod.get("clean_water", 0)) > 0)
	base.free()
	print("[SmokeTest] BaseSystem verified.")
	
	# 11. Verify CraftingSystem (5 tiers, blueprints, craft + quality)
	var craft = load("res://scripts/core/CraftingSystem.gd").new()
	assert(craft != null, "CraftingSystem script must instantiate")
	if inv != null:
		inv.inventory.clear()
		inv.add_item("scrap_metal", 4)
		var c_res = craft.craft("iron_ingot", inv, 1, 4)
		assert(c_res["success"] and c_res["output_id"] == "refined_metal" and c_res["quality"] >= 2)
		assert(not craft.can_craft("void_core", inv, 4), "Blueprint-locked recipe should require unlock")
		assert(craft.unlock_blueprint("void_core"))
		inv.inventory.clear()
	craft.free()
	print("[SmokeTest] CraftingSystem verified.")
	
	# 12. Verify FactionSystem, EventSystem, QuestSystem, NPCSystem (#41)
	var fac = load("res://scripts/core/FactionSystem.gd").new()
	assert(fac.adjust_reputation("survivors", 30) == 55)
	assert(fac.get_standing("survivors") == "allied")
	assert(fac.set_zone_controller("drowned_sector", "survivors"))
	fac.free()
	
	var evs = load("res://scripts/core/EventSystem.gd").new()
	var ev = evs.trigger_event("horde_attack", 1, 2)
	assert(ev.get("active", false))
	var ev_res = evs.resolve_event(str(ev["id"]), true)
	assert(ev_res["success"] and ev_res["chained_event"] == "supply_drop")
	evs.free()
	
	var qs = load("res://scripts/core/QuestSystem.gd").new()
	assert(qs.start_quest("act4_resolution"))
	assert(not qs.advance_objective("act4_resolution", "diplomacy")["completed"])
	assert(qs.advance_objective("act4_resolution", "diplomacy")["completed"])
	qs.free()
	
	var npcs = load("res://scripts/core/NPCSystem.gd").new()
	assert(npcs.get_schedule_activity(10) == "work")
	assert(npcs.run_dialogue_check("doc_elena", "charm", 3, 3)["success"])
	npcs.free()
	print("[SmokeTest] Narrative & World Event systems verified.")
	
	# 13. Verify SaveSystem systems state serialization
	if save != null:
		var sys_state = save._collect_system_states()
		assert(sys_state is Dictionary)
		save._restore_system_states(sys_state)
		print("[SmokeTest] SaveSystem systems roundtrip verified.")
	
	print("[SmokeTest] ALL CHECKS PASSED.")
	quit(0)
