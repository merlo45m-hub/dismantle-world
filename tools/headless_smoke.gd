extends SceneTree

const BaseTurretScript = preload("res://scripts/combat/BaseTurret.gd")

func _init() -> void:
	var main_packed: PackedScene = load("res://scenes/main/main.tscn")
	if main_packed == null:
		push_error("SMOKE_FAIL: Could not load res://scenes/main/main.tscn")
		quit(1)
		return

	var main_node: Node = main_packed.instantiate()
	root.add_child(main_node)

	# Advance a few frames so _ready() and deferred world setup complete
	for _i in range(5):
		await process_frame

	var player: Node = root.find_child("Player", true, false)
	if player == null:
		var players := get_nodes_in_group("player")
		if players.size() > 0:
			player = players[0]

	if player == null:
		push_error("SMOKE_FAIL: Player node not found")
		quit(1)
		return

	var breakables := get_nodes_in_group("breakable")
	print("SMOKE_INFO: player=%s breakables=%d" % [player.name, breakables.size()])
	if breakables.size() == 0:
		push_error("SMOKE_FAIL: No breakable objects spawned in Rust Basin")
		quit(1)
		return

	# Test hitting a breakable object (deflect, weak-spot crit, and destruction)
	var target: Node = breakables[0]
	if target.has_method("hit"):
		var deflect_res: Dictionary = target.hit(10.0, 0, false)
		var crit_res: Dictionary = target.hit(9999.0, 6, true)
		await process_frame
		var pickups := get_nodes_in_group("loot_pickup")
		print("SMOKE_INFO: Breakable.hit deflect=%s destroyed=%s loot_pickups=%d" % [
			str(deflect_res.get("deflected", false)),
			str(crit_res.get("destroyed", false)),
			pickups.size()
		])

	# Verify InventoryManager & Tool Upgrade
	var inv: Node = root.get_node_or_null("InventoryManager")
	if inv != null and inv.has_method("add_item"):
		inv.add_item("scrap_metal", 25)
		if inv.has_method("get_next_upgrade"):
			var next_up: Dictionary = inv.get_next_upgrade()
			var cost: Dictionary = next_up.get("cost", {})
			for mat in cost:
				inv.add_item(str(mat), int(cost[mat]))
		if inv.has_method("try_upgrade_next_tool"):
			var upgraded = inv.try_upgrade_next_tool()
			print("SMOKE_INFO: try_upgrade_next_tool=%s tier=%s" % [str(upgraded), str(inv.equipped_tool_tier)])
			if inv.equipped_tool_tier < 2:
				push_error("SMOKE_FAIL: Tool upgrade to tier 2 failed")
				quit(1)
				return
		# Test negative inventory guard
		if inv.remove_item("scrap_metal", -5):
			push_error("SMOKE_FAIL: remove_item accepted negative amount")
			quit(1)
			return
		# Test crafting grenade & tripmine
		inv.add_item("scrap_metal", 20)
		inv.add_item("copper_wire", 5)
		inv.add_item("electronic_board", 5)
		var g_ok: bool = inv.try_craft_grenade()
		var m_ok: bool = inv.try_craft_tripmine()
		inv.add_item("scrap_wood", 10)
		var smelt_ok: bool = inv.try_smelt_wood_to_metal()
		inv.add_item("scrap_metal", 30)
		inv.add_item("copper_wire", 10)
		inv.add_item("electronic_board", 10)
		inv.add_item("steel_plate", 10)
		var rifle_ok: bool = inv.try_craft_rifle()
		var perk_ok: bool = inv.try_craft_next_perk()
		print("SMOKE_INFO: craft_grenade=%s craft_tripmine=%s smelt=%s rifle=%s perk=%s" % [str(g_ok), str(m_ok), str(smelt_ok), str(rifle_ok), str(perk_ok)])
		if not g_ok or not m_ok:
			push_error("SMOKE_FAIL: Crafting grenade or tripmine failed")
			quit(1)
			return

	# Verify ToolSystem
	var ts: Node = root.get_node_or_null("ToolSystem")
	if ts != null:
		var stats_before: Dictionary = ts.get_effective_stats()
		ts.add_mastery_xp(10)
		ts.degrade_tool(1.0)
		ts.repair_tool()
		var mod_ok: bool = ts.install_mod("crowbar", {"id": "flux_cap", "damage_bonus": 0.25})
		var stats_after: Dictionary = ts.get_effective_stats()
		print("SMOKE_INFO: ToolSystem stats_keys=%d install_mod=%s dmg=%.1f->%.1f" % [
			stats_before.size(), str(mod_ok), float(stats_before.get("damage", 0.0)), float(stats_after.get("damage", 0.0))
		])

	# Verify CraftingBench & EnemyUnit presence and combat
	var benches := get_nodes_in_group("crafting_bench")
	var enemies := get_nodes_in_group("enemy")
	print("SMOKE_INFO: benches=%d enemies=%d" % [benches.size(), enemies.size()])
	if benches.size() > 0 and benches[0].has_method("rest_and_save"):
		benches[0].rest_and_save()
		print("SMOKE_INFO: Tested CraftingBench.rest_and_save()")
	if enemies.size() > 0 and enemies[0].has_method("take_damage"):
		if enemies[0].has_method("apply_corrosion"):
			enemies[0].apply_corrosion(4.0)
		if enemies[0].has_method("apply_burn"):
			enemies[0].apply_burn(8.0, 2.0)
		if enemies[0].has_method("apply_shock"):
			enemies[0].apply_shock(0.9)
		enemies[0].take_damage(9999.0, Vector3.ZERO)
		print("SMOKE_INFO: Damaged enemy %s (corrosion+overload tested)" % enemies[0].name)

	if player.has_method("heal_full"):
		player.take_damage(10.0)
		player.heal_full()
		player.dodge()
		player.refund_stamina(12.0)
		player.activate_overcharge(2.0)
		var mag: Dictionary = player.pulse_magnet(true)
		var g_throw: bool = player.throw_grenade()
		var m_dep: bool = player.deploy_tripmine()
		var r_fire: bool = player.fire_rifle()
		var atk: Dictionary = player.attack()
		print("SMOKE_INFO: PlayerController combat mag=%s grenade=%s mine=%s rifle=%s atk=%s" % [str(mag.size()), str(g_throw), str(m_dep), str(r_fire), str(atk.size())])
		# 30-frame physics/VFX soak check + arena bounds clamp assertion
		player.global_position = Vector3(-999.0, 1.0, 0.0)
		for _f in range(30):
			await process_frame
		if player.global_position.x < -150.0:
			push_error("SMOKE_FAIL: PlayerController failed to clamp within arena_bounds (x=%.1f)" % player.global_position.x)
			quit(1)
			return
		print("SMOKE_INFO: 30-frame soak & arena_bounds clamp OK (x=%.1f)" % player.global_position.x)

	# Verify all core autoloads & SaveSystem
	var wp: Node = root.get_node_or_null("WorldProgression")
	var qs: Node = root.get_node_or_null("QuestSystem")
	var ns: Node = root.get_node_or_null("NeedsSystem")
	var inf_sys: Node = root.get_node_or_null("InfectionSystem")
	var cs: Node = root.get_node_or_null("CraftingSystem")
	var npc_sys: Node = root.get_node_or_null("NPCSystem")
	var fac_sys: Node = root.get_node_or_null("FactionSystem")
	var evt_sys: Node = root.get_node_or_null("EventSystem")
	var base_sys: Node = root.get_node_or_null("BaseSystem")
	var save_sys: Node = root.get_node_or_null("SaveSystem")
	var audio_sys: Node = root.get_node_or_null("AudioManager")
	if save_sys != null and save_sys.has_method("save_all"):
		save_sys.save_all()
	if audio_sys != null and audio_sys.has_method("play"):
		audio_sys.play("pickup", 0.0)
	print("SMOKE_INFO: core_systems wp=%s qs=%s ns=%s inf=%s cs=%s npc=%s fac=%s evt=%s base=%s save=%s" % [
		str(wp != null), str(qs != null), str(ns != null), str(inf_sys != null),
		str(cs != null), str(npc_sys != null), str(fac_sys != null), str(evt_sys != null),
		str(base_sys != null), str(save_sys != null)
	])

	if qs != null:
		qs.start_quest("act1_arrival")
		var q_res: Dictionary = qs.advance_objective("act1_arrival", "combat")
		print("SMOKE_INFO: QuestSystem act1_arrival step=%s" % str(q_res.get("step", 0)))
	if base_sys != null:
		var claimed: bool = base_sys.claim_territory("rust_camp", Vector3.ZERO)
		var placed: Dictionary = base_sys.place_structure("rust_camp", "auto_turret", Vector3(2.0, 0.0, 2.0))
		var summary: Dictionary = base_sys.get_base_summary("rust_camp")
		var turret: Node3D = BaseTurretScript.spawn(player.get_parent(), Vector3(2.0, 0.0, 2.0), false)
		var tesla: Node3D = BaseTurretScript.spawn(player.get_parent(), Vector3(-2.0, 0.0, 2.0), true)
		var gen_res: Dictionary = base_sys.place_structure("rust_camp", "generator", Vector3(4.0, 0.0, 0.0))
		print("SMOKE_INFO: BaseSystem claimed=%s turret=%s def=%.1f spawned=%s tesla=%s gen=%s" % [
			str(claimed), str(placed.get("success", false)),
			float(summary.get("defense_rating", 0.0)), str(turret != null),
			str(tesla != null), str(gen_res.get("success", false))
		])

	if wp != null and wp.has_method("evaluate_expedition_rating"):
		wp.cycle_weather()
		var rating: Dictionary = wp.evaluate_expedition_rating()
		wp.start_extraction_sequence(15.0)
		print("SMOKE_INFO: weather=%s expedition_rating=%s extraction_cd=%.1f" % [
			wp.active_weather, str(rating.get("rank", rating.get("grade", "OK"))), wp.extraction_countdown
		])

	var pois := get_nodes_in_group("poi")
	if pois.size() > 0 and pois[0].has_method("discover"):
		pois[0].discover()
		print("SMOKE_INFO: POI discovered=%s count=%d" % [str(pois[0].discovered), pois.size()])

	# Verify LinkTower & TransportHub progression
	var towers := get_nodes_in_group("link_tower")
	var hubs := get_nodes_in_group("transport_hub")
	print("SMOKE_INFO: towers=%d hubs=%d" % [towers.size(), hubs.size()])
	if towers.size() > 0 and towers[0].has_method("activate"):
		towers[0].activate()
		print("SMOKE_INFO: LinkTower activated=%s" % str(towers[0].is_active))
	if hubs.size() > 0:
		var reqs: Dictionary = hubs[0].get_requirements()
		for mat in reqs:
			if inv != null:
				inv.add_item(str(mat), int(reqs[mat]))
		var rep_ok: bool = hubs[0].try_repair()
		print("SMOKE_INFO: TransportHub repaired=%s is_repaired=%s" % [str(rep_ok), str(hubs[0].is_repaired())])

	# Verify ZombieHordeDirector
	var zhd: Node = root.get_node_or_null("ZombieHordeDirector")
	if zhd != null:
		zhd.trigger_horde_event(1, 1.0, 20.0)
		var h_status: Dictionary = zhd.get_horde_status(1)
		var h_esc: float = zhd.get_horde_escalation(1)
		print("SMOKE_INFO: ZombieHordeDirector active=%s zombies=%s esc=%.2f" % [str(h_status.get("horde_active", false)), str(h_status.get("active_count", 0)), h_esc])

	# Verify all other regions mount cleanly via WorldHopManager
	var whm: Node = root.get_node_or_null("WorldHopManager")
	if whm != null:
		if hubs.size() > 0 and hubs[0].is_repaired():
			var dest_region: int = hubs[0].target_region
			whm.request_hop(dest_region)
			await process_frame
			print("SMOKE_INFO: WorldHopManager.request_hop(%d) busy=%s" % [dest_region, str(whm.is_busy())])
		for reg_id in [1, 2, 3, 4]:
			whm._mount_region(reg_id, false)
			await process_frame
			var reg_breakables := get_nodes_in_group("breakable")
			var r_name: String = whm.current_region_node.name if is_instance_valid(whm.current_region_node) else "NONE"
			print("SMOKE_INFO: Region %d (%s) mounted, breakables=%d" % [reg_id, r_name, reg_breakables.size()])
			if reg_id == 4 and r_name != "Chicago":
				push_error("Region 4 failed to mount Chicago scene")
				quit(1)
				return

	var trader_npc: Node = root.get_node_or_null("NPCSystem")
	if trader_npc != null and inv != null:
		inv.add_item("scrap_metal", 10)
		var trade_res: Dictionary = trader_npc.trade_with_npc("mech_rex", "scrap_metal", 5, "electronic_board", 1)
		print("SMOKE_INFO: NPCSystem trade ok=%s cost=%s" % [str(trade_res.get("success", false)), str(trade_res.get("cost", 0))])
		if not bool(trade_res.get("success", false)):
			push_error("NPCSystem trade failed")
			quit(1)
			return

	var evs_sys: Node = root.get_node_or_null("EventSystem")
	if evs_sys != null:
		var drop_ev: Dictionary = evs_sys.trigger_supply_drop(4, Vector3(5.0, 0.0, -5.0))
		var drop_id: String = str(drop_ev.get("id", ""))
		var res_ev: Dictionary = evs_sys.resolve_event(drop_id, true)
		print("SMOKE_INFO: EventSystem drop=%s resolved=%s" % [drop_id, str(res_ev.get("success", false))])
		if not bool(res_ev.get("success", false)):
			push_error("EventSystem supply drop resolve failed")
			quit(1)
			return

	if base_sys != null:
		base_sys.place_structure("rust_camp", "solar_panel", Vector3(2.0, 0.0, -2.0))
		base_sys.place_structure("rust_camp", "water_purifier", Vector3(-2.0, 0.0, -2.0))
		base_sys.place_structure("rust_camp", "auto_smelter", Vector3(0.0, 0.0, -4.0))
		var prod: Dictionary = base_sys.tick_automation("rust_camp", 2.0)
		var col: Dictionary = base_sys.collect_storage("rust_camp")
		print("SMOKE_INFO: BaseSystem prod=%s col=%s" % [str(prod), str(col)])
		if int(col.get("clean_water", 0)) <= 0 or int(col.get("refined_metal", 0)) <= 0:
			push_error("BaseSystem automation produced missing resources")
			quit(1)
			return

	var save_rt: Node = root.get_node_or_null("SaveSystem")
	if save_rt != null:
		save_rt.select_slot(3)
		save_rt.save_to_disk()
		save_rt.load_from_disk()
		var sum3: Dictionary = save_rt.get_slot_summary(3)
		print("SMOKE_INFO: SaveSystem slot3 has_save=%s" % str(sum3.get("has_save", false)))
		if not bool(sum3.get("has_save", false)):
			push_error("SaveSystem slot 3 round-trip failed")
			quit(1)
			return
		save_rt.reset_save()
		save_rt.select_slot(1)

	var audio_rt: Node = root.get_node_or_null("AudioManager")
	if audio_rt != null:
		audio_rt.set_combat_intensity(0.75)
		audio_rt.play_cue("overload")
		audio_rt.set_combat_intensity(0.0)

	var ts_synergy: Node = root.get_node_or_null("ToolSystem")
	if ts_synergy != null:
		ts_synergy.install_mod("crowbar", {"id": "reach_ext", "reach_bonus": 0.4})
		var syn_stats: Dictionary = ts_synergy.get_effective_stats("crowbar")
		print("SMOKE_INFO: ToolSystem synergy_tier=%s reach=%.1f" % [str(syn_stats.get("synergy_tier", 0)), float(syn_stats.get("reach", 0.0))])
		if int(syn_stats.get("synergy_tier", 0)) < 1:
			push_error("ToolSystem 2-mod synergy failed")
			quit(1)
			return

	var qs_chain: Node = root.get_node_or_null("QuestSystem")
	if qs_chain != null:
		var adv: Dictionary = qs_chain.advance_active_main_quest("combat")
		print("SMOKE_INFO: QuestSystem advance_active_main_quest=%s" % str(adv.get("success", false)))

	if is_instance_valid(player):
		player._dodge_cooldown = 0.0
		player.current_stamina = player.max_stamina
		player.dodge()
		player.take_damage(12.0)
		var counter_armed: bool = player._counter_ready_timer > 0.0
		print("SMOKE_INFO: PerfectEvade counter_armed=%s" % str(counter_armed))
		if not counter_armed:
			push_error("Perfect Evade failed to arm counter window")
			quit(1)
			return

	var cs_batch: Node = root.get_node_or_null("CraftingSystem")
	if cs_batch != null and inv != null:
		inv.add_item("scrap_metal", 8)
		var b_res: Dictionary = cs_batch.craft_batch("iron_ingot", 2, inv, 1, 1)
		print("SMOKE_INFO: CraftingSystem craft_batch crafted=%s total=%s" % [str(b_res.get("crafted", 0)), str(b_res.get("total_amount", 0))])
		if int(b_res.get("crafted", 0)) != 2:
			push_error("CraftingSystem craft_batch failed")
			quit(1)
			return
		inv.add_item("scrap_metal", 4)
		var mp_script = preload("res://scripts/dismantle/MaterialProcessor.gd")
		var mp_res: Dictionary = mp_script.process_with_inventory(inv, "scrap_metal")
		print("SMOKE_INFO: MaterialProcessor ok=%s out=%s" % [str(mp_res.get("success", false)), str(mp_res.get("output_id", ""))])
		if not bool(mp_res.get("success", false)):
			push_error("MaterialProcessor.process failed")
			quit(1)
			return

	var inf_cure: Node = root.get_node_or_null("InfectionSystem")
	var needs_rt: Node = root.get_node_or_null("NeedsSystem")
	if inf_cure != null and needs_rt != null:
		needs_rt.drink(35.0)
		inf_cure.on_zombie_bite("zombie_bite_generic")
		var cured_ok: bool = inf_cure.use_cure_item("antibiotics")
		print("SMOKE_INFO: InfectionSystem cure_ok=%s level=%.1f" % [str(cured_ok), float(inf_cure.infection_level)])
		if not cured_ok:
			push_error("InfectionSystem.use_cure_item failed")
			quit(1)
			return

	# SaveSystem empty/legacy v8 migration guard + 60-frame soak
	if save_rt != null:
		save_rt._restore_system_states({})
	var siege_res: Dictionary = evs_sys.resolve_base_siege(1, 50.0) if evs_sys != null else {}
	var z_bonus: Dictionary = root.get_node_or_null("FactionSystem").get_zone_bonus(1) if root.get_node_or_null("FactionSystem") != null else {}
	print("SMOKE_INFO: BaseSiege=%s FactionZone=%s" % [str(siege_res.get("success", false)), str(z_bonus.get("controller", ""))])
	var sens_sys: Node = root.get_node_or_null("SensorySystem")
	if sens_sys != null:
		sens_sys.emit_sound(Vector3.ZERO, "gunshot", "player", 1.0)
		print("SMOKE_INFO: SensorySystem sounds=%d" % int(sens_sys.get_active_sound_count()))
	var loader_script = preload("res://scripts/core/CharacterModelLoader.gd")
	var probe_res: Dictionary = loader_script.try_attach_glb(player as Node3D, "res://assets/models/custom/nonexistent_probe.glb")
	loader_script.play_anim(null, ["idle"])
	var fallback_ok: bool = not bool(probe_res.get("loaded", true))
	var char_probe := Node3D.new()
	root.add_child(char_probe)
	var glb_res: Dictionary = loader_script.try_attach_glb(char_probe, "res://assets/models/custom/scavenger_character.glb")
	var glb_ok: bool = bool(glb_res.get("loaded", false)) and glb_res.get("skeleton") != null and glb_res.get("anim_player") != null
	if glb_ok:
		loader_script.play_anim(glb_res.get("anim_player") as AnimationPlayer, ["walk", "idle"])
	char_probe.queue_free()
	var splat_script = preload("res://scripts/world/GaussianSplat4D.gd")
	var splat_node: MultiMeshInstance3D = splat_script.new()
	root.add_child(splat_node)
	var splat_count: int = splat_node.populate_procedural_anomaly(64, 1.5)
	if splat_node.has_method("_process"):
		splat_node._process(0.1)
	var splat_ok: bool = splat_count == 64 and splat_node.multimesh != null and splat_node.multimesh.instance_count == 64
	splat_node.queue_free()
	print("SMOKE_INFO: CharacterModelLoader fallback_ok=%s glb_ok=%s GaussianSplat4D=%s" % [str(fallback_ok), str(glb_ok), str(splat_ok)])
	if not fallback_ok or not glb_ok or not splat_ok:
		push_error("CharacterModelLoader or GaussianSplat4D check failed")
		quit(1)
		return
	for _soak in range(60):
		await process_frame

	FloatingText.clear_pool()
	DebrisBurst.clear_pool()
	DebrisChunk.clear_all()
	preload("res://scripts/core/Palette.gd").clear_caches()
	preload("res://scripts/world/WorldShaderLibrary.gd").clear_cache()
	preload("res://scripts/combat/EnemyUnit.gd").clear_caches()
	var am_rt: Node = root.get_node_or_null("AudioManager")
	if am_rt != null and am_rt.has_method("clear_caches"):
		am_rt.clear_caches()
	main_node.queue_free()
	await process_frame
	await process_frame
	print("SMOKE_PASS")
	quit(0)
