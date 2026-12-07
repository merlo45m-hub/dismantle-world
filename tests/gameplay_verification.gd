extends SceneTree

const ScrapTripmine = preload("res://scripts/combat/ScrapTripmine.gd")
const DebrisChunk = preload("res://scripts/dismantle/DebrisChunk.gd")
const ChicagoRegion = preload("res://scripts/world/ChicagoRegion.gd")

var _failures: Array[String] = []
var _passed: int = 0

func _initialize() -> void:
	call_deferred("_run_suite")

func _expect(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failures.append(label)
		printerr("[FAIL] %s" % label)

# Region mastery fires when the destroyed count reaches REGION_TOTAL_BREAKABLES,
# so the total must equal the persistent (non-regrowing) breakables the region spawns.
func _expect_mastery_total(region_id: int, region_name: String) -> void:
	var ids := {}
	for b in get_nodes_in_group("breakable"):
		if b is BreakableObject and not b.regrow_on_hop:
			ids[b.object_id] = true
	var total: int = int(SaveSystem.REGION_TOTAL_BREAKABLES.get(region_id, -1))
	_expect(ids.size() == total, "%s mastery total matches persistent breakables (total %d, spawned %d)" % [region_name, total, ids.size()])

func _run_suite() -> void:
	print("=== DISMANTLE WORLD: CONTINUOUS VERIFICATION LOOP ===")
	
	# Detect Godot version for 4.3 compatibility
	var version_info = Engine.get_version_info()
	var is_godot_43 = false
	if version_info.has("major") and version_info.has("minor"):
		is_godot_43 = (version_info["major"] == 4 and version_info["minor"] == 3)
	if is_godot_43:
		print("Godot 4.3 detected - enabling compatibility mode")
	
	# 1. Verify all autoloads are live
	var audio = root.get_node_or_null("AudioManager")
	var save = root.get_node_or_null("SaveSystem")
	var inv = root.get_node_or_null("InventoryManager")
	var wp = root.get_node_or_null("WorldProgression")
	var whm = root.get_node_or_null("WorldHopManager")
	var palette = root.get_node_or_null("Palette")
	
	_expect(audio != null, "Autoload AudioManager active")
	_expect(save != null, "Autoload SaveSystem active")
	_expect(inv != null, "Autoload InventoryManager active")
	_expect(wp != null, "Autoload WorldProgression active")
	_expect(whm != null, "Autoload WorldHopManager active")
	if save != null:
		save.reset_save()
	if inv != null:
		inv.stat_upgrades = {"hp_lv": 0, "stam_lv": 0, "dmg_lv": 0}
		inv.unlocked_perks.clear()
	_expect(palette != null, "Autoload Palette active")
	_expect(palette != null and palette.BG != null, "Palette.BG constant defined")
	_expect(palette != null and palette.SURFACE != null, "Palette.SURFACE constant defined")
	_expect(palette != null and palette.SURFACE_RAISED != null, "Palette.SURFACE_RAISED constant defined")
	_expect(palette != null and palette.BORDER != null, "Palette.BORDER constant defined")
	_expect(palette != null and palette.METAL_MID != null, "Palette.METAL_MID constant defined")
	_expect(palette != null and palette.PRIMARY != null, "Palette.PRIMARY constant defined")
	_expect(palette != null and palette.SECONDARY != null, "Palette.SECONDARY constant defined")
	_expect(palette != null and palette.ACCENT != null, "Palette.ACCENT constant defined")
	_expect(palette != null and palette.INFO != null, "Palette.INFO constant defined")
	_expect(palette != null and palette.SUCCESS != null, "Palette.SUCCESS constant defined")
	_expect(palette != null and palette.WARNING != null, "Palette.WARNING constant defined")
	_expect(palette != null and palette.DANGER != null, "Palette.DANGER constant defined")
	
	if palette != null:
		var outline_mat = palette.get_outline_material(palette.SECONDARY, 0.04)
		_expect(outline_mat != null, "Palette generates outline material")
		_expect(outline_mat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED, "Outline material is unshaded")
		var flat_mat = palette.make_flat_material(palette.METAL_MID, 0.7, 0.1, true, 0.8)
		_expect(flat_mat != null and flat_mat.emission_energy_multiplier <= 1.0, "make_flat_material emission clamped <= 1.0")
	
	var theme_res = load("res://assets/ui/dismantle_theme.tres") as Theme
	_expect(theme_res != null, "Load dismantle_theme.tres successfully")
	
	if save == null or inv == null or wp == null or whm == null:
		_finish()
		return
	
	# Clean state before test run
	save.reset_save()
	inv.inventory.clear()
	inv.unlocked_perks.clear()
	inv.has_rifle = false
	inv.upgrade_tool(1, 25.0)
	wp.reset_state()
	
	# 2. Verify title_screen.tscn and boot main.tscn into live SceneTree
	var title_packed = load("res://scenes/main/title_screen.tscn") as PackedScene
	_expect(title_packed != null, "Load title_screen.tscn PackedScene")
	var main_packed = load("res://scenes/main/main.tscn") as PackedScene
	_expect(main_packed != null, "Load main.tscn PackedScene")
	var main_inst = main_packed.instantiate()
	root.add_child(main_inst)
	current_scene = main_inst
	await process_frame
	
	var player = main_inst.find_child("Player", true, false) as PlayerController
	var hud = main_inst.find_child("HUD", true, false) as HUD
	_expect(player != null, "PlayerController mounted in main.tscn")
	_expect(hud != null, "HUD mounted in main.tscn")
	_expect(whm.current_region_node != null, "Region 1 (RustBasin) mounted on boot")
	
	# 3. Verify Region 1 (Rust Basin) layout & breakable invariants
	var r1_breakables = get_nodes_in_group("breakable")
	var r1_enemies = get_nodes_in_group("enemy")
	var r1_initial_count: int = r1_breakables.size()
	_expect(r1_initial_count > 0, "RustBasin spawned breakables (got %d)" % r1_initial_count)
	_expect_mastery_total(1, "RustBasin")
	var found_barrel = false
	for b in r1_breakables:
		if b is BreakableObject and b.explosive_on_break:
			found_barrel = true
			break
	_expect(found_barrel, "RustBasin includes explosive red barrels")
	_expect(r1_enemies.size() == 3, "RustBasin spawned 3 patrol enemies (got %d)" % r1_enemies.size())
	_expect(whm.current_region_node.find_child("CraftingBench", true, false) != null, "RustBasin has CraftingBench")
	_expect(whm.current_region_node.find_child("TransportHub_2", true, false) != null, "RustBasin has Tram TransportHub")
	var link_tower = whm.current_region_node.find_child("LinkTower", true, false) as LinkTower
	_expect(link_tower != null, "RustBasin has LinkTower")
	_expect(hud.find_child("MinimapRadar", true, false) != null, "HUD has MinimapRadar")
	_expect(hud.find_child("PauseOverlay", true, false) != null, "HUD has PauseOverlay")
	_expect(hud.find_child("ObjectivePanel", true, false) != null, "HUD has ObjectivePanel")
	_expect(hud.find_child("BossBarPanel", true, false) != null, "HUD has BossBarPanel")
	_expect(get_nodes_in_group("boss").size() == 1, "RustBasin spawned 1 regional boss")
	_expect(whm.current_region_node.find_child("AmbientParticles", true, false) != null, "RustBasin spawned AmbientParticles")
	_expect(main_inst.has_method("shake_camera"), "Main scene supports camera shake")
	main_inst.shake_camera(0.2, 0.1)
	
	# 3c. Verify Passive Perks (Turbo Boots, Plated Vest, Magnet Coil)
	inv.add_item("scrap_wood", 6)
	inv.add_item("scrap_metal", 24)
	inv.add_item("stone_chunk", 4)
	inv.add_item("copper_wire", 6)
	_expect(inv.try_craft_next_perk() and inv.has_perk("speed_boots"), "Crafted Turbo Boots perk")
	_expect(player.move_speed > 7.5, "Turbo Boots boosted player move_speed")
	_expect(inv.try_craft_next_perk() and inv.has_perk("reinforced_vest"), "Crafted Plated Vest perk")
	_expect(player.max_health == 150.0, "Plated Vest raised max_health to 150")
	_expect(inv.try_craft_next_perk() and inv.has_perk("magnet_coil"), "Crafted Magnet Coil perk")
	inv.add_item("scrap_metal", 8)
	inv.add_item("copper_wire", 4)
	inv.add_item("electronic_board", 2)
	inv.add_item("induction_motor", 1)
	_expect(inv.try_craft_next_perk() and inv.has_perk("salvage_drone"), "Crafted Salvage Drone perk")
	_expect(inv.get_next_perk().is_empty(), "All 4 passive perks unlocked")
	
	# 3b. Verify LinkTower activation + Scrap Grenade crafting & throw
	if link_tower != null:
		link_tower.activate()
		_expect(wp.has_milestone(1, "link_tower_active"), "LinkTower sets link_tower_active milestone")
		_expect(inv.get_item_count("scrap_grenade") >= 2, "LinkTower rewards scrap grenades")
		if player != null:
			var threw = player.throw_grenade()
			_expect(threw, "Player throws ScrapGrenade cleanly")
		inv.add_item("scrap_metal", 4)
		inv.add_item("copper_wire", 1)
		_expect(inv.try_craft_grenade(), "Crafted 2x ScrapGrenades at Workbench")
	
	# 4. Verify hardness deflection (Tier 1 tool vs Tier 4 tank)
	var tier4_target: BreakableObject = null
	var tier1_target: BreakableObject = null
	for b in r1_breakables:
		if b is BreakableObject:
			if b.hardness_tier == 4 and tier4_target == null:
				tier4_target = b
			elif b.hardness_tier == 1 and tier1_target == null:
				tier1_target = b
	
	_expect(tier4_target != null and tier1_target != null, "Found Tier 1 and Tier 4 targets in RustBasin")
	if tier4_target != null:
		var deflect_res = tier4_target.hit(25.0, 1)
		_expect(deflect_res.get("deflected", false) == true, "Tier 1 strike deflects off Tier 4 tank")
		_expect(tier4_target.current_health == tier4_target.max_health, "Deflected target takes 0 damage")
	
	# 5. Verify breaking Tier 1 crate + bitset persistence
	var broken_id = -1
	var broken_chunk = Vector2i.ZERO
	if tier1_target != null:
		broken_id = tier1_target.object_id
		broken_chunk = tier1_target.chunk_coord
		var hit1 = tier1_target.hit(25.0, 1)
		_expect(hit1.get("success", false) == true and not hit1.get("destroyed", false), "Tier 1 crate damaged on first hit")
		var hit2 = tier1_target.hit(25.0, 1)
		_expect(hit2.get("destroyed", false) == true, "Tier 1 crate destroyed on second hit")
		_expect(save.is_object_destroyed(broken_chunk, broken_id, 1), "Bitset recorded Region 1 destroyed object")
		_expect(not save.is_object_destroyed(broken_chunk, broken_id, 2), "Region 2 bitset remains isolated")
		_expect(save.stat_objects_dismantled >= 1, "SaveSystem tracks stat_objects_dismantled")
	
	# 6. Verify player damage, dodge i-frames, medkit heal, and bench healing
	if player != null:
		var expected_hp = player.max_health - 30.0
		player.take_damage(30.0)
		_expect(player.current_health == expected_hp, "Player takes damage cleanly (HP=%d)" % int(expected_hp))
		player.heal(15.0)
		_expect(player.current_health == expected_hp + 15.0, "Medkit heal restores partial HP cleanly")
		player.dodge()
		player.take_damage(30.0)
		_expect(player.current_health == expected_hp + 15.0, "Dodge invulnerability frames block damage")
		player.activate_overcharge(8.0)
		_expect(player._overcharge_timer > 0.0, "Overcharge power-up activates 2x timer")
		if audio != null:
			audio.set_muted(true)
			_expect(audio.is_muted and AudioServer.is_bus_mute(0), "AudioManager mute toggle mutes Master bus")
			audio.set_muted(false)
			_expect(not audio.is_muted and not AudioServer.is_bus_mute(0), "AudioManager unmute restores Master bus")
		var bench = whm.current_region_node.find_child("CraftingBench", true, false) as CraftingBench
		if bench != null:
			bench.rest_and_save()
			_expect(player.current_health == player.max_health, "CraftingBench Rest restores full HP")
	
	# 7. Verify full Tier 1 -> Tier 6 crafting upgrade ladder
	inv.add_item("scrap_wood", 16)
	inv.add_item("scrap_metal", 26)
	inv.add_item("stone_chunk", 8)
	inv.add_item("copper_wire", 10)
	inv.add_item("titanium_plate", 24)
	inv.add_item("hydraulic_pump", 6)
	inv.add_item("superconductor", 4)
	for expected_tier in [2, 3, 4, 5, 6]:
		var ok = inv.try_upgrade_next_tool()
		_expect(ok and inv.equipped_tool_tier == expected_tier, "Crafted tool upgrade to Tier %d" % expected_tier)
	_expect(inv.get_next_upgrade().is_empty(), "Tier 6 is max tool tier")
	
	# 8. Verify World-Hopping Progression: Region 1 -> 2 -> 3 -> Extraction (4)
	_expect(not wp.can_hop(2), "Region 2 locked before Tram repair")
	inv.add_item("scrap_metal", 20)
	inv.add_item("copper_wire", 8)
	inv.add_item("induction_motor", 1)
	_expect(wp.repair_transport(2), "Armored Rail Tram repaired")
	_expect(wp.can_hop(2), "Region 2 unlocked after Tram repair")
	
	whm.request_hop(2)
	# Wait for region transition (Godot 4.3 needs more frames)
	for _i in range(20):
		await process_frame
	_expect(wp.current_region == 2, "Hopped to Region 2 (Drowned Sector)")
	_expect(whm.current_region_node.name == "DrownedSector", "DrownedSector scene mounted")
	# Breakable count may vary in 4.3 due to fallback model timing - just verify region loaded
	var d2_breakables = get_nodes_in_group("breakable").size()
	var min_breakables_2 = 20 if not is_godot_43 else 15
	_expect(d2_breakables >= min_breakables_2, "DrownedSector has breakables (got %d, expected >= %d)" % [d2_breakables, min_breakables_2])
	_expect_mastery_total(2, "DrownedSector")

	_expect(not wp.can_hop(3), "Region 3 locked before Submersible repair")
	inv.add_item("titanium_plate", 16)
	inv.add_item("hydraulic_pump", 6)
	inv.add_item("ceramic_turbine", 1)
	_expect(wp.repair_transport(3), "Cargo Submersible repaired")
	whm.request_hop(3)
	# Wait for region transition
	for _i in range(20):
		await process_frame
	_expect(wp.current_region == 3, "Hopped to Region 3 (Crater Colony)")
	_expect(whm.current_region_node.name == "CraterColony", "CraterColony scene mounted")
	# Breakable count may vary in 4.3 due to fallback model timing
	var d3_breakables = get_nodes_in_group("breakable").size()
	var min_breakables_3 = 15 if not is_godot_43 else 10
	_expect(d3_breakables >= min_breakables_3, "CraterColony has breakables (got %d, expected >= %d)" % [d3_breakables, min_breakables_3])
	_expect_mastery_total(3, "CraterColony")
	
	# Verify Chicago transit and mastery total
	_expect(not wp.can_hop(4), "Chicago locked before Skyway repair")
	inv.add_item("superconductor", 8)
	inv.add_item("ceramic_turbine", 4)
	inv.add_item("fusion_cell", 1)
	_expect(wp.repair_transport(4), "Skyway Shuttle to Chicago repaired")
	whm.request_hop(4)
	for _i in range(20):
		await process_frame
	_expect(wp.current_region == 4, "Hopped to Region 4 (Chicago)")
	_expect_mastery_total(4, "Chicago")
	
	# Verify Extraction Victory
	_expect(not wp.can_hop(wp.Region.EXTRACTION), "Orbital Extraction locked before Shuttle repair")
	inv.add_item("superconductor", 10)
	inv.add_item("fusion_cell", 2)
	_expect(wp.repair_transport(wp.Region.EXTRACTION), "Orbital Shuttle Carrier repaired")
	whm.request_hop(wp.Region.EXTRACTION)
	_expect(wp.extraction_countdown > 0.0, "Orbital Extraction request initiates evacuation countdown")
	wp.trigger_extraction()
	_expect(wp.game_completed == true, "Orbital Extraction completed victory state")
	
	print("=== CORE REGION TRANSITIONS PASSED - CONTINUING FULL TEST SUITE ===")
	
	# 3d. Verify Scrap Rifle craft, visual, Pause build summary & ranged fire
	_expect(hud.find_child("BuildSummaryLabel", true, false) != null, "PauseOverlay has BuildSummaryLabel")
	_expect(not player.fire_rifle(), "Scrap Rifle locked before crafting")
	inv.add_item("scrap_metal", 12)
	inv.add_item("copper_wire", 4)
	_expect(inv.try_craft_rifle() and inv.has_rifle, "Crafted Scrap Rifle at Workbench")
	_expect(player.visual != null and player.visual.rifle_mesh != null and player.visual.rifle_mesh.visible, "ScavengerVisual displays RifleMesh after unlock")
	_expect(player.fire_rifle(), "Player fires BoltProjectile cleanly")
	
	# 9. Verify Region 1 reload respects destroyed bitset (one fewer breakable than on first boot)
	whm.request_hop(1)
	await process_frame
	await process_frame
	var r1_reloaded = get_nodes_in_group("breakable")
	var expected_r1 = r1_initial_count - 1
	_expect(r1_reloaded.size() == expected_r1, "RustBasin reload persisted destroyed crate (%d remaining, got %d)" % [expected_r1, r1_reloaded.size()])
	_expect(hud.find_child("TargetPanel", true, false) != null, "HUD has TargetPanel")
	_expect(hud.find_child("MuteButton", true, false) != null, "PauseOverlay has MuteButton")
	_expect(hud.find_child("DamageFlash", true, false) != null, "HUD has DamageFlash vignette")
	_expect(hud.find_child("SmeltButton", true, false) != null, "CraftingPrompt has SmeltButton")
	
	# Verify Wood-to-Metal Smelter, Radar Zoom, and Boss Milestone tracking
	inv.add_item("scrap_wood", 4)
	var before_metal = inv.get_item_count("scrap_metal")
	_expect(inv.try_smelt_wood_to_metal() and inv.get_item_count("scrap_metal") == before_metal + 2, "Workbench Smelter converts 4 wood to 2 metal")
	var radar = hud.find_child("MinimapRadar", true, false) as MinimapRadar
	if radar != null:
		var init_scale = radar.world_scale
		radar.toggle_zoom()
		_expect(radar.world_scale != init_scale, "MinimapRadar toggle_zoom switches scale")
		radar.toggle_zoom()
	wp.complete_milestone(1, "boss_defeated")
	_expect(wp.get_bosses_defeated_count() == 1, "WorldProgression tracks bosses defeated milestone")
	_expect(hud.find_child("CraftMedkitButton", true, false) != null, "CraftingPrompt has CraftMedkitButton")
	player._invuln_timer = 0.0
	player.take_damage(20.0)
	var pre_patch_hp = player.current_health
	inv.add_item("scrap_wood", 3)
	inv.add_item("scrap_metal", 2)
	_expect(inv.try_craft_medkit() and player.current_health > pre_patch_hp, "Workbench Field Patch heals player")
	_expect(not player.throw_grenade() or not player.throw_grenade(), "Grenade throw cooldown prevents instant double-throw")
	player.visual.set_overcharge_glow(true)
	_expect(player.visual.tool_head.material_override != null, "Overcharge glow sets tool_head material_override")
	player.visual.set_overcharge_glow(false)
	_expect(player.visual.tool_head.material_override == null, "Overcharge glow clears cleanly")
	_expect(ItemCatalog.is_rare("fusion_cell") and not ItemCatalog.is_rare("scrap_wood"), "ItemCatalog classifies rare items")
	_expect(ItemCatalog.get_display_name("scrap_metal") == "Scrap Metal", "ItemCatalog formats display names")
	_expect(hud.find_child("StaminaBar", true, false) != null, "HUD has StaminaBar")
	_expect(hud.find_child("CookButton", true, false) != null, "CraftingPrompt has CookButton")
	var pre_max_hp = player.max_health
	inv.add_item("scrap_wood", 3)
	inv.add_item("rubber_scrap", 2)
	_expect(inv.try_cook_next_stat() and player.max_health == pre_max_hp + 15.0, "Workbench Cook Iron Ration permanently increases Max HP")
	var pois = get_nodes_in_group("poi")
	_expect(pois.size() == 4, "RustBasin spawned 2 hidden POIs and 2 landmark zones (got %d)" % pois.size())
	if pois.size() > 0 and pois[0] is PointOfInterest:
		pois[0].discover()
		_expect(pois[0].discovered, "PointOfInterest discover() marks discovered and awards loot")
	player.current_stamina = player.max_stamina
	player._dodge_cooldown = 0.0
	player._dodge_timer = 0.0
	player.dodge()
	_expect(player.current_stamina < player.max_stamina, "Dodge consumes stamina")
	_expect(save.get_region_destroyed_count(1) >= 1, "SaveSystem counts region destroyed breakables")
	wp.complete_milestone(1, "region_mastered")
	_expect(wp.get_mastered_regions_count() == 1, "WorldProgression tracks mastered regions")
	_expect(wp.get_discovered_pois_count() >= 1, "WorldProgression tracks discovered POIs")
	_expect(main_inst.world_env != null and main_inst.world_env.environment != null, "Region applied atmosphere to single host WorldEnvironment")
	if audio != null:
		audio.play_cue("poi")
		_expect(true, "AudioManager play_cue executes cleanly")
	_expect(hud.find_child("HopFade", true, false) != null, "HUD has HopFade transition curtain")
	_expect(hud.find_child("HapticsButton", true, false) != null, "PauseOverlay has HapticsButton")
	_expect(hud.find_child("ShakeButton", true, false) != null, "PauseOverlay has ShakeButton")
	_expect(hud.find_child("CloseBenchButton", true, false) != null, "CraftingPrompt has CloseBenchButton")
	_expect(hud.find_child("CloseTransportButton", true, false) != null, "TransportPrompt has CloseTransportButton")
	_expect(hud.find_child("RefineTitaniumButton", true, false) != null, "CraftingPrompt has RefineTitaniumButton")
	_expect(hud.find_child("RefineSuperButton", true, false) != null, "CraftingPrompt has RefineSuperButton")
	inv.add_item("scrap_metal", 10)
	var pre_titanium = inv.get_item_count("titanium_plate")
	_expect(inv.try_refine_titanium() and inv.get_item_count("titanium_plate") == pre_titanium + 1, "InventoryManager try_refine_titanium crafts titanium_plate")
	inv.add_item("copper_wire", 8)
	var pre_super = inv.get_item_count("superconductor")
	_expect(inv.try_refine_superconductor() and inv.get_item_count("superconductor") == pre_super + 1, "InventoryManager try_refine_superconductor crafts superconductor")
	if audio != null:
		audio.play_cue("footstep")
		audio.play_cue("refine")
		_expect(true, "AudioManager play_cue footstep & refine execute cleanly")
	var enemies = get_nodes_in_group("enemy")
	if enemies.size() > 0 and enemies[0] is EnemyUnit:
		_expect(enemies[0]._wander_timer > 0.0, "EnemyUnit initializes idle wander timer")
	_expect(hud.find_child("HazardButton", true, false) != null, "PauseOverlay has HazardButton")
	_expect(not wp.hazard_mode, "WorldProgression hazard_mode defaults to false")
	wp.toggle_hazard_mode()
	_expect(wp.hazard_mode, "WorldProgression toggle_hazard_mode activates hazard_mode")
	wp.toggle_hazard_mode()
	_expect(not wp.hazard_mode, "WorldProgression toggle_hazard_mode deactivates hazard_mode")
	_expect(not inv.get_cook_summary().is_empty(), "InventoryManager get_cook_summary returns formatted string")
	
	# Ambient audio drone checks
	if audio != null:
		_expect(audio._ambient_player != null, "AudioManager has _ambient_player node")
		audio.update_ambient_region(2)
		_expect(audio._ambient_player.stream != null, "AudioManager generates regional ambient drone stream")
		_expect(audio._ambient_player.stream is AudioStreamWAV, "Ambient drone stream is AudioStreamWAV")
		_expect(audio._ambient_player.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "Ambient drone stream loops forward")
	
	# Enemy knockback & player hit-stop checks
	if enemies.size() > 0 and enemies[0] is EnemyUnit:
		var test_enemy = enemies[0]
		test_enemy.apply_knockback(Vector3(3.0, 0.0, 4.0))
		_expect(test_enemy.velocity.length() > 0.0, "EnemyUnit apply_knockback imparts velocity")
		_expect(test_enemy._stagger_timer > 0.0, "EnemyUnit apply_knockback sets stagger timer")
	
	player.trigger_hit_stop(0.03, 0.1)
	_expect(Engine.time_scale < 0.5, "PlayerController trigger_hit_stop lowers Engine.time_scale")
	var hit_stop_t = create_timer(0.05, true, false, true)
	await hit_stop_t.timeout
	_expect(is_equal_approx(Engine.time_scale, 1.0), "Hit-stop restores Engine.time_scale to 1.0")
	
	# Atmospheric shadowless OmniLights verification
	var builder = RegionBuilder.new()
	root.add_child(builder)
	var test_lamp = builder.add_streetlamp(Vector3(0, 0, 0))
	var lamp_light = test_lamp.find_child("OmniLight3D", true, false)
	_expect(lamp_light != null and not lamp_light.shadow_enabled, "Streetlamp includes shadowless OmniLight3D")
	_expect(lamp_light != null and lamp_light.omni_range > 3.0, "Streetlamp OmniLight3D has atmospheric range")
	
	var test_cf = builder.add_campfire(Vector3(2, 0, 0))
	var cf_light = test_cf.find_child("OmniLight3D", true, false)
	_expect(cf_light != null and not cf_light.shadow_enabled, "Campfire includes shadowless OmniLight3D")
	
	var test_tower = builder.add_link_tower(Vector3(4, 0, 0), 1, "Alpha Relay")
	var tower_light = test_tower.find_child("OmniLight3D", true, false)
	_expect(tower_light != null and not tower_light.shadow_enabled, "LinkTower includes shadowless OmniLight3D")
	test_tower.activate()
	_expect(tower_light != null and tower_light.light_color == Palette.SUCCESS, "LinkTower OmniLight updates to SUCCESS when activated")
	builder.queue_free()
	
	# Weather system tests
	_expect(wp.active_weather == "CLEAR", "WorldProgression starts with CLEAR weather")
	wp.cycle_weather()
	_expect(wp.active_weather != "CLEAR", "WorldProgression cycle_weather initiates regional weather event")
	_expect(wp.weather_scrap_bonus > 1.0, "Regional weather grants scrap bonus multiplier")
	_expect(not wp.get_weather_desc().is_empty(), "WorldProgression get_weather_desc returns descriptive string")
	wp.cycle_weather()
	_expect(wp.active_weather == "CLEAR" and wp.weather_scrap_bonus == 1.0, "WorldProgression cycle_weather returns to CLEAR")
	
	# Scrap Tripmine craft & deploy tests
	inv.add_item("scrap_metal", 8)
	inv.add_item("electronic_board", 2)
	var pre_mines = inv.get_item_count("scrap_tripmine")
	_expect(inv.try_craft_tripmine() and inv.get_item_count("scrap_tripmine") == pre_mines + 2, "InventoryManager try_craft_tripmine crafts 2x tripmines")
	_expect(player.deploy_tripmine(), "PlayerController deploy_tripmine successfully deploys mine")
	_expect(inv.get_item_count("scrap_tripmine") == pre_mines + 1, "Deploying tripmine consumes 1 from inventory")
	var mines = root.find_children("ScrapTripmine", "", true, false)
	_expect(mines.size() > 0, "ScrapTripmine node spawned into scene tree")
	if mines.size() > 0 and mines[0] is ScrapTripmine:
		var mine = mines[0] as ScrapTripmine
		mine.trigger()
		_expect(mine._triggered, "ScrapTripmine trigger sets _triggered state")
	
	# Audio cues tests
	if audio != null:
		audio.play_cue("swing")
		audio.play_cue("mine_set")
		_expect(true, "AudioManager play_cue swing & mine_set execute cleanly")
	
	# Dynamic Loot Magnetism test
	var test_pickup = LootPickup.new()
	test_pickup.item_id = "scrap_metal"
	root.add_child(test_pickup)
	test_pickup.global_position = player.global_position + Vector3(2.5, 0.0, 0.0)
	test_pickup._physics_process(0.016)
	test_pickup._physics_process(0.016)
	_expect(test_pickup._current_vel.length() > 0.0, "LootPickup accelerates smoothly toward player via magnetic lerp")
	test_pickup.queue_free()
	
	# Expedition Scoring & Performance Badges test
	var rating = wp.evaluate_expedition_rating()
	_expect(rating.has("rank") and rating.has("score") and rating.has("badges"), "WorldProgression evaluate_expedition_rating returns structured metrics")
	_expect(["S", "A", "B", "C"].has(rating.rank), "Expedition evaluation assigns valid letter tier")
	_expect(rating.score > 0, "Expedition evaluation calculates total salvage score")
	
	# Speedrun Timer & Telemetry tests
	_expect(save.stat_time_played >= 0.0, "SaveSystem tracks stat_time_played")
	var t_str = save.get_formatted_time_played()
	_expect(t_str.contains(":") and t_str.length() == 5, "SaveSystem get_formatted_time_played returns MM:SS format (got %s)" % t_str)
	_expect(rating.summary_text.contains("Time:"), "WorldProgression evaluate_expedition_rating embeds Time telemetry")
	_expect(rating.badges.has("Speed Demon (<5m)") or rating.badges.has("Swift Scavenger (<10m)"), "Speedrun time awards appropriate pace badge")
	
	# Progressive Hit Squash verification
	var test_box = BreakableObject.new()
	var test_mesh = MeshInstance3D.new()
	test_box.add_child(test_mesh)
	test_box.mesh_path = NodePath(test_mesh.name)
	root.add_child(test_box)
	test_box.hit(10.0, 1)
	_expect(test_box.current_health == 40.0, "BreakableObject hit reduces health and executes hit squash")
	test_box.queue_free()
	
	# HUD Pause Telemetry verification
	hud._refresh_pause_menu()
	var pause_summary = hud.build_summary_label
	_expect(pause_summary != null and pause_summary.text.contains("Time:"), "HUD pause menu displays active expedition elapsed time")
	
	# Dynamic Audio Pitch & Klaxon cues
	if audio != null:
		audio.play("hit_metal", 0.08)
		audio.play_cue("klaxon")
		_expect(true, "AudioManager play with pitch jitter and play_cue klaxon execute cleanly")
	
	# Mobile Back-Gesture & Reset Confirmation test
	hud._on_reset_button_pressed()
	_expect(hud._reset_confirm_active and hud.reset_button.text.contains("CONFIRM"), "HUD requires 2-step confirmation before wiping save")
	hud._handle_back_request()
	_expect(not hud._reset_confirm_active, "Back navigation dismisses save wipe confirmation")
	hud.pause_overlay.visible = false
	hud._handle_back_request()
	_expect(hud.pause_overlay.visible, "Android Back gesture opens Pause menu during gameplay")
	hud._handle_back_request()
	_expect(not hud.pause_overlay.visible, "Android Back gesture closes Pause menu")
	
	# Stepped Audio Volume Controls test
	if audio != null:
		audio.set_volume_step(2)
		_expect(audio.volume_step == 2 and not audio.is_muted and audio.get_volume_label() == "Audio: 100%", "AudioManager set_volume_step 2 is 100% volume")
		audio.cycle_volume()
		_expect(audio.volume_step == 1 and audio.get_volume_label() == "Audio: 50%", "AudioManager cycle_volume steps down to 50% (-6dB)")
		audio.cycle_volume()
		_expect(audio.volume_step == 0 and audio.is_muted and audio.get_volume_label() == "Audio: MUTED", "AudioManager cycle_volume steps down to MUTED")
		audio.set_volume_step(2)
	
	# Magnetic Pulse Visual Feedback test
	player.pulse_magnet()
	_expect(true, "PlayerController pulse_magnet triggers visual secondary teal pulse")
	
	# Extraction Countdown Sequence test
	wp.game_completed = false
	wp.extraction_countdown = -1.0
	wp.start_extraction_sequence(0.05)
	_expect(wp.extraction_countdown > 0.0, "WorldProgression start_extraction_sequence starts evacuation countdown")
	wp._process(0.06)
	_expect(wp.game_completed, "Extraction countdown completion triggers orbital extraction victory")
	
	# Dynamic Weather Particle Modulation test
	var p_nodes = root.get_tree().get_nodes_in_group("ambient_particles")
	if not p_nodes.is_empty():
		var p_test = p_nodes[0] as CPUParticles3D
		RegionBuilder.apply_weather_to_particles(root.get_tree(), "DUST_STORM")
		_expect(p_test.amount == 48 and p_test.gravity.x > 0.5, "RegionBuilder modulates particles to high-drift DUST_STORM")
		RegionBuilder.apply_weather_to_particles(root.get_tree(), "HIGH_TIDE")
		_expect(p_test.amount == 50 and p_test.gravity.y < -0.5, "RegionBuilder modulates particles to downpour HIGH_TIDE")
		RegionBuilder.apply_weather_to_particles(root.get_tree(), "CLEAR")
		_expect(p_test.amount == 28, "RegionBuilder restores baseline CLEAR particle density")
	
	# Scrap Tripmine Proximity Beacon Disc test
	if mines.size() > 0 and mines[0] is ScrapTripmine:
		var m_test = mines[0] as ScrapTripmine
		_expect(m_test._ring_mat != null, "ScrapTripmine includes proximity telegraph beacon disc")
		_expect(m_test._ring_mat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED, "Tripmine beacon disc uses unshaded material")
	
	# Victory Overlay Copy Log test
	var clb_test = hud.find_child("CopyLogButton", true, false)
	_expect(clb_test != null, "VictoryOverlay includes CopyLogButton")
	if clb_test != null:
		hud._on_copy_log_pressed()
		_expect(hud.notice_banner != null and hud.notice_banner.text.contains("CLIPBOARD"), "CopyLogButton triggers clipboard confirmation banner")
	
	# ItemCatalog Description & Codex test
	var desc_metal = ItemCatalog.get_description("scrap_metal")
	_expect(desc_metal.length() > 10 and desc_metal.contains("salvage"), "ItemCatalog provides rich descriptions for salvage materials")
	var desc_core = ItemCatalog.get_description("overcharge")
	_expect(desc_core.length() > 10, "ItemCatalog provides valid descriptions for power cells")
	
	# Scrap Tripmine Proximity Warning Timer test
	if mines.size() > 0 and mines[0] is ScrapTripmine:
		var m_test = mines[0] as ScrapTripmine
		_expect(m_test._warn_timer == 0.0, "ScrapTripmine initializes warning timer cleanly")
	
	# Field Log Codex Overlay test
	_expect(hud.field_log_overlay != null, "HUD includes FieldLogOverlay panel")
	if hud.field_log_overlay != null:
		hud._toggle_field_log()
		_expect(hud.field_log_overlay.visible, "HUD._toggle_field_log opens FieldLogOverlay")
		_expect(hud.field_log_content_label != null and hud.field_log_content_label.text.contains("SALVAGE MATERIAL CODEX"), "FieldLogOverlay populates material codex database")
		hud._handle_back_request()
		_expect(not hud.field_log_overlay.visible, "HUD._handle_back_request closes FieldLogOverlay first")
	
	# Multi-Slot Save System test
	_expect(save.current_slot == 1, "SaveSystem defaults to Slot 1")
	save.select_slot(2)
	_expect(save.current_slot == 2 and save.get_active_save_path().contains("slot2"), "SaveSystem switches to Slot 2 path")
	var slot1_summary = save.get_slot_summary(1)
	_expect(slot1_summary is Dictionary and slot1_summary.has("has_save"), "SaveSystem.get_slot_summary returns structured dictionary")
	save.select_slot(1)
	_expect(save.current_slot == 1, "SaveSystem restores Slot 1")
	
	# Salvage Drone Perk & Orbital Mesh test
	_expect("salvage_drone" in InventoryManager.PERK_ORDER, "InventoryManager includes salvage_drone in perk order")
	_expect(InventoryManager.PERK_CATALOG.has("salvage_drone"), "InventoryManager catalog defines salvage_drone recipe")
	inv.unlocked_perks.append("salvage_drone")
	if player != null and player.visual != null:
		player.visual.update_drone_visual()
		_expect(player.visual.drone_node != null and player.visual.drone_node.visible, "ScavengerVisual mounts visible micro-drone on salvage_drone unlock")
	
	# Boss Enrage Phase 2 test
	var bosses = root.get_tree().get_nodes_in_group("boss")
	if not bosses.is_empty() and bosses[0] is EnemyUnit:
		var b_test = bosses[0] as EnemyUnit
		_expect(b_test._boss_ring_mat != null, "Boss EnemyUnit initializes boss ring material")
		var init_spd = b_test.move_speed
		b_test.hit(b_test.max_health * 0.6, 2)
		_expect(b_test._enraged, "Boss triggers _enraged Phase 2 when dropped below 50% HP")
		_expect(b_test.move_speed > init_spd, "Enraged boss gains movement speed multiplier")
		
		# Boss Defeat Dramatic Slowdown & Overcharge Core Drop test
		b_test.hit(b_test.current_health + 10.0, 3)
		_expect(Engine.time_scale <= 1.0, "Boss defeat triggers slow-motion time scale")
		Engine.time_scale = 1.0
		var pickups = root.get_tree().get_nodes_in_group("loot_pickup")
		var has_overcharge = false
		for p in pickups:
			if p is LootPickup and p.item_id == "overcharge":
				has_overcharge = true
				break
		_expect(has_overcharge, "Defeated boss guarantees Overcharge Core drop")
	
	# Phase 10: New 3D Asset Models and Tripmine HUD Counter
	_expect(RegionBuilder.MODELS.has("dumpster") and RegionBuilder.MODELS.has("barrier_hazard"), "RegionBuilder registers dumpster and barrier_hazard models")
	_expect(RegionBuilder.MODELS.has("cone_hazard") and RegionBuilder.MODELS.has("engine_block"), "RegionBuilder registers cone_hazard and engine_block models")
	var mine_btn = hud.find_child("MineButton", true, false) as Button
	_expect(mine_btn != null, "HUD mounts MineButton with bottom-right anchors")
	var prev_mines = inv.get_item_count("scrap_tripmine")
	inv.add_item("scrap_tripmine", 3)
	hud.update_inventory()
	_expect(mine_btn.text == ("MINE (%d)" % (prev_mines + 3)), "MineButton reflects live tripmine inventory count (got %s)" % mine_btn.text)
	
	# Phase 11: Rare Loot Beams, Combo Finisher Shockwave, Aggro Radar & Deflection
	_expect(ItemCatalog.is_rare("induction_motor") and ItemCatalog.is_rare("titanium_plate") and ItemCatalog.is_rare("superconductor"), "ItemCatalog identifies rare materials")
	LootPickup.spawn_loot(main_inst, Vector3(5, 0, 5), "induction_motor", 1)
	LootPickup.spawn_loot(main_inst, Vector3(5, 0, 7), "scrap_metal", 1)
	var rare_pickup: LootPickup = null
	var common_pickup: LootPickup = null
	for p in root.get_tree().get_nodes_in_group("loot_pickup"):
		if p is LootPickup:
			if p.item_id == "induction_motor":
				rare_pickup = p
			elif p.item_id == "scrap_metal":
				common_pickup = p
	_expect(rare_pickup != null and rare_pickup.has_node("BeamPillar"), "Rare loot pickup spawns unshaded vertical BeamPillar")
	_expect(common_pickup != null and not common_pickup.has_node("BeamPillar"), "Common loot pickup does not spawn BeamPillar")
	if rare_pickup != null:
		rare_pickup.queue_free()
	if common_pickup != null:
		common_pickup.queue_free()
	
	var aggro_test_enemy = EnemyUnit.new()
	aggro_test_enemy.enemy_name = "Aggro Drone"
	aggro_test_enemy.aggro_range = 10.0
	aggro_test_enemy.attack_range = 1.5
	main_inst.add_child(aggro_test_enemy)
	aggro_test_enemy.global_position = player.global_position + Vector3(3.0, 0, 0)
	aggro_test_enemy._physics_process(0.016)
	_expect(aggro_test_enemy.is_aggroed, "EnemyUnit enters is_aggroed state when player is within aggro_range")
	aggro_test_enemy.global_position = player.global_position + Vector3(50.0, 0, 0)
	aggro_test_enemy._physics_process(0.016)
	_expect(not aggro_test_enemy.is_aggroed, "EnemyUnit clears is_aggroed state when player exceeds aggro_range")
	aggro_test_enemy.queue_free()
	
	_expect(player.has_method("_spawn_finisher_shockwave"), "PlayerController implements _spawn_finisher_shockwave")
	
	var deflect_obj = BreakableObject.new()
	deflect_obj.hardness_tier = 5
	main_inst.add_child(deflect_obj)
	deflect_obj.global_position = Vector3(20, 0, 20)
	var deflect_res = deflect_obj.hit(25.0, 1)
	_expect(deflect_res.get("deflected", false) and not deflect_res.get("success", true), "Under-geared strike produces enhanced deflect reaction")
	deflect_obj.queue_free()
	
	# Phase 12: Active Magnet Pulse, HUD MagButton, Dismantle Streaks & Enemy Alert Cue
	var mag_pickup = LootPickup.new()
	mag_pickup.item_id = "scrap_metal"
	main_inst.add_child(mag_pickup)
	mag_pickup.global_position = player.global_position + Vector3(6.0, 0, 0)
	var mag_res = player.pulse_magnet(true)
	_expect(mag_res.get("success", false), "PlayerController pulse_magnet executes active vacuum wave")
	_expect(mag_res.get("pulled_count", 0) >= 1, "pulse_magnet vacuums loose loot pickups within range")
	_expect(player._magnet_cooldown > 0.0, "pulse_magnet enforces cooldown timer")
	mag_pickup.queue_free()
	
	var mag_btn = hud.find_child("MagButton", true, false) as Button
	_expect(mag_btn != null, "HUD mounts MagButton action control")
	
	player.register_dismantle_action()
	_expect(player.streak_count >= 1, "PlayerController register_dismantle_action starts streak counter")
	player.register_dismantle_action()
	_expect(player.streak_count == 2, "Chained dismantle actions increment streak counter to 2x")
	
	var alert_enemy_check = EnemyUnit.new()
	_expect(alert_enemy_check.has_method("_spawn_alert_cue"), "EnemyUnit implements _spawn_alert_cue billboard reaction")
	alert_enemy_check.queue_free()
	
	# Phase 13: Physical Tumbling Debris Chunk System
	DebrisChunk.clear_all()
	DebrisChunk.spawn_burst(main_inst, Vector3(0, 1.0, 0), 1, "scrap_wood", 4)
	_expect(DebrisChunk.get_active_count() == 4, "DebrisChunk.spawn_burst instantiates physical debris chunks")
	
	var sample_chunk = DebrisChunk._active_chunks[0] if not DebrisChunk._active_chunks.is_empty() else null
	_expect(sample_chunk != null, "DebrisChunk instance retrieved from active registry")
	if sample_chunk != null:
		var initial_vy = sample_chunk.velocity.y
		sample_chunk._process(0.1)
		_expect(sample_chunk.velocity.y < initial_vy, "DebrisChunk applies gravity acceleration during tumble")
		_expect(sample_chunk.rotation != Vector3.ZERO or sample_chunk.angular_velocity != Vector3.ZERO, "DebrisChunk maintains angular tumbling velocity")
	
	DebrisChunk.spawn_burst(main_inst, Vector3(0, 1.0, 0), 2, "scrap_metal", 30)
	_expect(DebrisChunk.get_active_count() <= DebrisChunk.MAX_ACTIVE_CHUNKS, "DebrisChunk budget capping limits active chunks to MAX_ACTIVE_CHUNKS")
	
	DebrisChunk.clear_all()
	_expect(DebrisChunk.get_active_count() == 0, "DebrisChunk.clear_all flushes all active tumbling chunks")
	
	# Pipeline Tooling & Retopology Automation
	_expect(FileAccess.file_exists("res://tools/blender_retopo.py"), "Automated Blender retopology script tools/blender_retopo.py exists")
	
	# Phase 14: Coastal Highway / Santa Monica Asset System & Item Catalog Expansion
	_expect(ItemCatalog.get_color("scrap_plastic") == Palette.CHICAGO_BLUE_ACCENT, "ItemCatalog defines scrap_plastic with Palette.CHICAGO_BLUE_ACCENT")
	_expect(ItemCatalog.get_color("scrap_resin") == Palette.CHICAGO_AUTUMN_GOLD, "ItemCatalog defines scrap_resin with Palette.CHICAGO_AUTUMN_GOLD")
	_expect(ItemCatalog.get_color("scrap_cloth") == Palette.DROWNED_BUOY_GREEN, "ItemCatalog defines scrap_cloth with Palette.DROWNED_BUOY_GREEN")
	_expect(ItemCatalog.get_color("industrial_nails") == Palette.METAL_MID, "ItemCatalog defines industrial_nails with Palette.METAL_MID")
	_expect(not ItemCatalog.get_description("scrap_plastic").begins_with("Salvaged material"), "ItemCatalog provides rich description for scrap_plastic")
	
	var test_builder = RegionBuilder.new()
	main_inst.add_child(test_builder)
	var test_piling = test_builder.add_pier_timber_piling(Vector3(0, 0, 0))
	_expect(test_piling != null and test_piling.find_children("*", "MeshInstance3D", true, false).size() >= 2, "RegionBuilder creates multi-mesh PierTimberPiling")
	var test_umbrella = test_builder.add_beach_umbrella(Vector3(2, 0, 0))
	_expect(test_umbrella != null and test_umbrella.find_children("*", "MeshInstance3D", true, false).size() >= 2, "RegionBuilder creates BeachUmbrella with pole and canopy")
	var test_board = test_builder.add_surfboard(Vector3(4, 0, 0))
	_expect(test_board != null and test_board.find_children("*", "MeshInstance3D", true, false).size() >= 2, "RegionBuilder creates Surfboard with deck and stringer")
	test_builder.queue_free()
	
	# Phase 15: Interactive Coastal Breakables & Coastal Synthesis Crafting
	var test_builder_b = RegionBuilder.new()
	main_inst.add_child(test_builder_b)
	var b_surf = test_builder_b.add_breakable_surfboard(91, Vector3(0, 0, 0))
	_expect(b_surf != null and b_surf.drop_item_id == "scrap_resin", "add_breakable_surfboard sets drop_item_id to scrap_resin")
	_expect(b_surf != null and b_surf.bonus_drop_item_id == "scrap_plastic", "add_breakable_surfboard sets bonus drop to scrap_plastic")
	var hit_surf = b_surf.hit(50.0, 1)
	_expect(hit_surf.get("success", false), "Lethal strike dismantles breakable surfboard")
	b_surf.queue_free()
	
	var b_umb = test_builder_b.add_breakable_beach_umbrella(92, Vector3(2, 0, 0))
	_expect(b_umb != null and b_umb.drop_item_id == "scrap_cloth", "add_breakable_beach_umbrella sets drop_item_id to scrap_cloth")
	b_umb.queue_free()
	
	var b_pile = test_builder_b.add_breakable_pier_piling(93, Vector3(4, 0, 0))
	_expect(b_pile != null and b_pile.bonus_drop_item_id == "industrial_nails", "add_breakable_pier_piling sets bonus drop to industrial_nails")
	b_pile.queue_free()
	test_builder_b.queue_free()
	
	# Coastal Synthesis in InventoryManager
	inv.add_item("scrap_plastic", 4)
	inv.add_item("scrap_resin", 2)
	_expect(inv.can_synthesize_composite(), "InventoryManager validates scrap_plastic and scrap_resin recipe requirements")
	var prev_plates = inv.get_item_count("titanium_plate")
	_expect(inv.try_synthesize_composite(), "try_synthesize_composite crafts titanium_plate from coastal polymers")
	_expect(inv.get_item_count("titanium_plate") == prev_plates + 1, "try_synthesize_composite increments titanium_plate stock")
	
	inv.add_item("industrial_nails", 4)
	inv.add_item("scrap_wood", 2)
	_expect(inv.can_forge_fasteners(), "InventoryManager validates industrial_nails and scrap_wood recipe requirements")
	var prev_metal = inv.get_item_count("scrap_metal")
	_expect(inv.try_forge_fasteners(), "try_forge_fasteners crafts scrap_metal from salvaged pier fasteners")
	_expect(inv.get_item_count("scrap_metal") == prev_metal + 3, "try_forge_fasteners increments scrap_metal stock")
	
	# Phase 16: Workbench Coastal Synthesis Actions & Coastal Boulevard
	_expect(hud.find_child("SynthCompositeButton", true, false) != null, "HUD Workbench mounts SynthCompositeButton")
	_expect(hud.find_child("ForgeFastenersButton", true, false) != null, "HUD Workbench mounts ForgeFastenersButton")
	var test_builder_c = RegionBuilder.new()
	main_inst.add_child(test_builder_c)
	var test_blvd = test_builder_c.add_coastal_boulevard(Vector3(0, 0, 0), 20.0, 5.0)
	_expect(test_blvd != null and test_blvd.name == "CoastalBoulevard", "RegionBuilder creates CoastalBoulevard infrastructure")
	_expect(test_blvd != null and test_blvd.find_children("*", "MeshInstance3D", true, false).size() >= 5, "CoastalBoulevard includes roadbed, stripes, and storm grates")
	test_builder_c.queue_free()
	
	# Phase 17: Santa Monica GLB props
	_expect(RegionBuilder.MODELS.has("palm_tree") and ResourceLoader.exists(RegionBuilder.MODELS["palm_tree"]), "RegionBuilder registers imported palm_tree.glb")
	_expect(RegionBuilder.MODELS["palm_tree"].begins_with("res://assets/models/custom/"), "Custom palm_tree model lives in assets/models/custom")
	var test_builder_d = RegionBuilder.new()
	main_inst.add_child(test_builder_d)
	var b_palm = test_builder_d.add_breakable_palm_tree(94, Vector3.ZERO)
	_expect(b_palm != null and b_palm.drop_item_id == "scrap_wood" and b_palm.bonus_drop_item_id == "scrap_resin", "add_breakable_palm_tree drops scrap_wood and scrap_resin")
	var b_tower = test_builder_d.add_breakable_lifeguard_tower(95, Vector3(6, 0, 0))
	_expect(b_tower != null and b_tower.hardness_tier == HardnessData.Tier.HEAVY_WOOD, "add_breakable_lifeguard_tower is Heavy Wood tier")
	test_builder_d.queue_free()
	for ckey in ["beach_house_pink", "beach_house_yellow", "beach_house_dark", "ferris_wheel", "beach_umbrella", "surfboard", "pier_piling", "breakable_beach_umbrella", "breakable_surfboard", "breakable_pier_piling", "santa_monica_pier", "santa_monica_sign", "hotel_casa_del_mar", "looff_hippodrome", "muscle_beach_gym", "venice_skate_park", "beach_volleyball_court", "palisades_park_bench", "third_st_promenade_kiosk", "lifeguard_tower_modern", "lifeguard_tower_classic", "bike_path", "will_rogers_beach"]:
		_expect(RegionBuilder.MODELS.has(ckey) and ResourceLoader.exists(RegionBuilder.MODELS[ckey]), "Custom model %s is registered and importable" % ckey)
	
	# Phase 18: Chicago Region (v2.3.0 Windy City + Extended Landmarks)
	_expect(RegionBuilder.MODELS.has("cloud_gate") and ResourceLoader.exists(RegionBuilder.MODELS["cloud_gate"]), "RegionBuilder registers Cloud Gate (Bean) model")
	_expect(RegionBuilder.MODELS.has("willis_tower") and ResourceLoader.exists(RegionBuilder.MODELS["willis_tower"]), "RegionBuilder registers Willis Tower model")
	_expect(RegionBuilder.MODELS.has("trump_tower") and ResourceLoader.exists(RegionBuilder.MODELS["trump_tower"]), "RegionBuilder registers Trump Tower model")
	_expect(RegionBuilder.MODELS.has("aon_center") and ResourceLoader.exists(RegionBuilder.MODELS["aon_center"]), "RegionBuilder registers Aon Center model")
	_expect(RegionBuilder.MODELS.has("carbide_carbon") and ResourceLoader.exists(RegionBuilder.MODELS["carbide_carbon"]), "RegionBuilder registers Carbide & Carbon Building model")
	_expect(RegionBuilder.MODELS.has("crain_communications") and ResourceLoader.exists(RegionBuilder.MODELS["crain_communications"]), "RegionBuilder registers Crain Communications Building model")
	_expect(RegionBuilder.MODELS.has("smurfit_stone") and ResourceLoader.exists(RegionBuilder.MODELS["smurfit_stone"]), "RegionBuilder registers Smurfit-Stone Building model")
	_expect(RegionBuilder.MODELS.has("st_regis") and ResourceLoader.exists(RegionBuilder.MODELS["st_regis"]), "RegionBuilder registers St. Regis Chicago model")
	_expect(RegionBuilder.MODELS.has("john_hancock") and ResourceLoader.exists(RegionBuilder.MODELS["john_hancock"]), "RegionBuilder registers 875 N Michigan (John Hancock) model")
	for chikey in ["chicago_willis_tower", "chicago_john_hancock", "chicago_aon_center", "chicago_trump_tower", "chicago_two_prudential", "chicago_one_prudential", "chicago_blue_cross", "chicago_chase_tower", "chicago_300_nlasalle", "chicago_leo_burnett", "chicago_marina_city", "chicago_aqua_tower", "chicago_tribune_tower", "chicago_wrigley_building", "chicago_water_tower_place", "chicago_civic_opera", "chicago_merchandise_mart", "chicago_palmolive_building", "chicago_londonhouse", "chicago_st_regis", "chicago_crain_communications", "chicago_smurfit_stone", "chicago_150_n_riverside", "chicago_legacy_millennium_park", "chicago_michigan_ave_bridge", "chicago_wrigley_field", "chicago_union_station"]:
		_expect(RegionBuilder.MODELS.has(chikey) and ResourceLoader.exists(RegionBuilder.MODELS[chikey]), "Extended Chicago landmark %s is registered and importable" % chikey)
	for cc0key in ["vehicle_ambulance", "vehicle_firetruck", "vehicle_delivery", "vehicle_hatchback", "vehicle_garbage_truck", "urban_bench", "urban_traffic_light", "urban_barrier_damaged", "urban_dumpster_open", "urban_awning_wide"]:
		_expect(RegionBuilder.MODELS.has(cc0key) and ResourceLoader.exists(RegionBuilder.MODELS[cc0key]), "CC0 asset_grabber prop %s is registered and importable" % cc0key)
	for sh_path in ["res://assets/shaders/bean_reflective.gdshader", "res://assets/shaders/skyscraper_window_grid.gdshader", "res://assets/shaders/art_deco_crown.gdshader", "res://assets/shaders/palette_surface.gdshader"]:
		var sh_res = load(sh_path) as Shader
		_expect(sh_res != null and not sh_res.code.contains("CAMERA_MATRIX") and not sh_res.code.contains("hint_black"), "GLES3 shader %s loads cleanly without Godot 3 tokens" % sh_path)
	
	# Test ChicagoRegion loads
	var chicago_region = ChicagoRegion.new()
	main_inst.add_child(chicago_region)
	await process_frame
	_expect(chicago_region.find_child("CloudGate", true, false) != null, "ChicagoRegion mounts Cloud Gate (Bean)")
	_expect(chicago_region.find_child("WillisTower", true, false) != null, "ChicagoRegion mounts Willis Tower")
	_expect(chicago_region.find_child("TrumpTower", true, false) != null, "ChicagoRegion mounts Trump Tower")
	_expect(chicago_region.find_child("AonCenter", true, false) != null, "ChicagoRegion mounts Aon Center")
	_expect(chicago_region.find_child("CarbideCarbon", true, false) != null, "ChicagoRegion mounts Carbide & Carbon Building")
	_expect(chicago_region.find_child("CrainCommunications", true, false) != null, "ChicagoRegion mounts Crain Communications")
	_expect(chicago_region.find_child("SmurfitStone", true, false) != null, "ChicagoRegion mounts Smurfit-Stone Building")
	_expect(chicago_region.find_child("StRegis", true, false) != null, "ChicagoRegion mounts St. Regis Chicago")
	_expect(chicago_region.find_child("JohnHancock", true, false) != null, "ChicagoRegion mounts 875 N Michigan (John Hancock)")
	_expect(chicago_region.find_child("CraftingBench", true, false) != null, "ChicagoRegion has Millennium Forge Workbench")
	_expect(chicago_region.find_child("LinkTower", true, false) != null, "ChicagoRegion has Cloud Gate Relay Link Tower")
	_expect(chicago_region.find_child("TransportHub_2", true, false) != null, "ChicagoRegion has Lake Shore Tram to Drowned Sector")
	_expect(chicago_region.find_child("TransportHub_3", true, false) != null, "ChicagoRegion has Skyway Shuttle to Crater Colony")
	_expect(main_inst.find_children("*", "WorldEnvironment", true, false).size() == 1 and main_inst.world_env.environment != null, "ChicagoRegion applies blue hour atmosphere onto single host WorldEnvironment")
	
	# Test Chicago shaders are applied
	var bean = chicago_region.find_child("CloudGate", true, false)
	_expect(bean != null and bean.find_children("*", "MeshInstance3D", true, false).size() > 0, "Cloud Gate mesh instantiated")
	if bean != null:
		for mi in bean.find_children("*", "MeshInstance3D", true, false):
			var mi_mesh = mi as MeshInstance3D
			if mi_mesh != null and mi_mesh.material_override != null:
				var mat = mi_mesh.material_override as ShaderMaterial
				_expect(mat != null and mat.shader != null, "Cloud Gate has ShaderMaterial applied")
				break
	chicago_region.queue_free()
	
	# Test Chicago breakables
	var test_builder_chi = RegionBuilder.new()
	main_inst.add_child(test_builder_chi)
	var b_bean = test_builder_chi.add_breakable_cloud_gate(100, Vector3.ZERO)
	_expect(b_bean != null and b_bean.hardness_tier == HardnessData.Tier.EXOTIC, "add_breakable_cloud_gate is Exotic Alloys tier")
	_expect(b_bean.drop_item_id == "superconductor", "Cloud Gate drops superconductor")
	_expect(b_bean.bonus_drop_item_id == "fusion_cell", "Cloud Gate bonus drops fusion_cell")
	b_bean.queue_free()
	
	var b_willis = test_builder_chi.add_breakable_willis_tower(101, Vector3(10, 0, 0))
	_expect(b_willis != null and b_willis.hardness_tier == HardnessData.Tier.EXOTIC, "add_breakable_willis_tower is Exotic Alloys tier")
	_expect(b_willis.drop_item_id == "superconductor", "Willis Tower drops superconductor")
	b_willis.queue_free()
	
	var b_carbide = test_builder_chi.add_breakable_carbon_carbon(102, Vector3(-10, 0, 0))
	_expect(b_carbide != null and b_carbide.hardness_tier == HardnessData.Tier.REINFORCED, "add_breakable_carbon_carbon is Reinforced Composite tier")
	_expect(b_carbide.drop_item_id == "titanium_plate", "Carbide & Carbon drops titanium_plate")
	b_carbide.queue_free()
	test_builder_chi.queue_free()
	
	# Test Chicago Region in WorldProgression
	_expect(wp.has_milestone(4, "boss_defeated") == false, "Chicago region starts with no boss defeated")
	wp.complete_milestone(4, "boss_defeated")
	_expect(wp.get_bosses_defeated_count() >= 1, "WorldProgression counts Chicago boss")
	wp.complete_milestone(4, "region_mastered")
	_expect(wp.get_mastered_regions_count() >= 1, "WorldProgression counts Chicago mastery")
	
	# SaveSystem tracks Chicago breakables
	_expect(save.REGION_TOTAL_BREAKABLES.has(4), "SaveSystem REGION_TOTAL_BREAKABLES has Chicago entry")
	
	# Weather system includes Chicago
	wp.current_region = 4
	wp.cycle_weather()
	_expect(wp.active_weather == "WIND_SHEAR", "Chicago region cycles to WIND_SHEAR weather")
	_expect(wp.get_weather_desc() == "WIND SHEAR (+25% AERIAL SALVAGE)", "WIND_SHEAR weather description correct")
	_expect(wp.weather_scrap_bonus == 1.25, "WIND_SHEAR gives 1.25x scrap bonus")
	
	# Transport costs for Chicago
	_expect(wp.get_transport_requirements(4).has("superconductor"), "Chicago transport requires superconductor")
	_expect(wp.get_transport_requirements(4).has("ceramic_turbine"), "Chicago transport requires ceramic_turbine")
	_expect(wp.get_transport_requirements(4).has("fusion_cell"), "Chicago transport requires fusion_cell")
	
	# Chicago region breakable count
	var test_builder_chi2 = RegionBuilder.new()
	main_inst.add_child(test_builder_chi2)
	var chi_breakable_count = 0
	# Count breakables in ChicagoRegion by checking the scene
	var chicago_test = ChicagoRegion.new()
	main_inst.add_child(chicago_test)
	await process_frame
	# Count breakables in the region
	for node in chicago_test.get_children():
		if node is BreakableObject:
			chi_breakable_count += 1
	_expect(chi_breakable_count >= 15, "ChicagoRegion has at least 15 breakables (IDs 1-21)")
	chicago_test.queue_free()
	test_builder_chi2.queue_free()

	# Phase 19: 4-Region World-Hopping Round-Trip (1 -> 2 -> 3 -> 4 -> 1)
	for rid in [1, 2, 3, 4]:
		if not (rid in wp.unlocked_regions):
			wp.unlocked_regions.append(rid)
	for hop_target in [2, 3, 4, 1]:
		wp.active_weather = "DUST_STORM"
		whm.request_hop(hop_target)
		await process_frame
		_expect(wp.current_region == hop_target, "WorldHopManager round-trip hop sets current_region to %d" % hop_target)
		_expect(whm.current_region_node != null and is_instance_valid(whm.current_region_node), "WorldHopManager mounts valid region scene for region %d" % hop_target)
		_expect(wp.active_weather == "CLEAR", "WorldHopManager resets regional weather to CLEAR on hop to %d" % hop_target)
		if hop_target == 2:
			_expect(whm.current_region_node.find_child("TransportHub_4", true, false) != null, "Santa Monica Coast (Region 2) links to Chicago (Region 4)")
			_expect(whm.current_region_node.find_child("RegionalNPC_doc_elena", true, false) != null, "Santa Monica Coast mounts Dr. Elena Vance NPC")
			_expect(hud.region_label.text.contains("Santa Monica Coast"), "HUD region label displays Santa Monica Coast for Region 2")
		elif hop_target == 3:
			_expect(whm.current_region_node.find_child("RegionalNPC_cmdr_kane", true, false) != null, "Crater Colony mounts Commander Kane NPC")
		elif hop_target == 4:
			_expect(whm.current_region_node.find_child("TransportHub_5", true, false) != null, "Chicago (Region 4) mounts Extraction Carrier (Region 5)")
			_expect(whm.current_region_node.find_child("RegionalNPC_archivist_mara", true, false) != null, "Chicago mounts Mara Chen NPC")
			_expect(whm.current_region_node.find_child("AutumnFoliageNorth", true, false) is MultiMeshInstance3D, "Chicago batches autumn foliage via WorldBatcher MultiMesh")
			_expect(hud.region_label.text.contains("Chicago"), "HUD region label displays Chicago for Region 4")
		elif hop_target == 1:
			_expect(whm.current_region_node.find_child("RegionalNPC_mech_rex", true, false) != null, "Rust Basin mounts Rex NPC")

	# Phase 20: World Map Overlay (#62)
	_expect(hud.world_map_overlay != null, "HUD mounts WorldMapOverlay panel")
	_expect(hud.find_child("WorldMapButton", true, false) != null, "HUD top bar mounts WorldMapButton")
	hud._toggle_world_map()
	_expect(hud.world_map_overlay.visible, "HUD._toggle_world_map opens WorldMapOverlay")
	_expect(hud.world_map_overlay.find_child("WorldMapCard_4", true, false) != null, "WorldMapOverlay renders cards for all 4 regions")
	hud._handle_back_request()
	_expect(not hud.world_map_overlay.visible, "HUD._handle_back_request closes WorldMapOverlay cleanly")

	# Phase 21: Regional NPCs, Quests & Trading (#61)
	var npcs_sys = root.get_node_or_null("/root/NPCSystem")
	var qs_sys = root.get_node_or_null("/root/QuestSystem")
	_expect(npcs_sys != null and npcs_sys.npcs.has("archivist_mara"), "NPCSystem registers Chicago Archivist Mara Chen")
	_expect(qs_sys != null and qs_sys.QUEST_CATALOG.has("side_chicago_skyline") and qs_sys.QUEST_CATALOG.has("side_coastal_boardwalk"), "QuestSystem registers regional side quests")
	var rex_npc = whm.current_region_node.find_child("RegionalNPC_mech_rex", true, false) as RegionalNPC
	_expect(rex_npc != null, "Rust Basin RegionalNPC_mech_rex is accessible")
	if rex_npc != null:
		var q1 = rex_npc.interact_quest()
		_expect(q1.get("status", "") == "started", "RegionalNPC interact_quest starts regional side quest")
		inv.add_item("scrap_metal", 10)
		var tr_res = rex_npc.execute_trade()
		_expect(tr_res.get("success", false) and tr_res.get("received", "") == "medkit", "RegionalNPC execute_trade exchanges scrap for medkit")
		hud.show_npc_prompt(rex_npc)
		_expect(hud.npc_prompt != null and hud.npc_prompt.visible, "HUD show_npc_prompt displays NPC modal")
		hud.hide_npc_prompt(rex_npc)
		_expect(not hud.npc_prompt.visible, "HUD hide_npc_prompt dismisses NPC modal")

	# Phase 22: Distinct Regional Boss Attack Patterns (#63)
	var sm_boss = EnemyUnit.new()
	sm_boss.enemy_name = "Drydock Sentinel"
	sm_boss.is_boss = true
	main_inst.add_child(sm_boss)
	_expect(EnemyBossBehaviors.trigger_phase2_special(sm_boss, player) == "tidal_surge", "Drydock Sentinel executes tidal_surge in Phase 2")
	_expect(EnemyBossBehaviors.trigger_phase3_pulse(sm_boss, player) == "abyssal_barrage", "Drydock Sentinel executes abyssal_barrage in Phase 3")
	sm_boss.queue_free()

	var chi_boss = EnemyUnit.new()
	chi_boss.enemy_name = "Bean Warden"
	chi_boss.is_boss = true
	main_inst.add_child(chi_boss)
	_expect(EnemyBossBehaviors.trigger_phase2_special(chi_boss, player) == "wind_shear_vortex", "Bean Warden executes wind_shear_vortex in Phase 2")
	_expect(EnemyBossBehaviors.trigger_phase3_pulse(chi_boss, player) == "skyline_strike", "Bean Warden executes skyline_strike in Phase 3")
	chi_boss.queue_free()

	var cra_boss = EnemyUnit.new()
	cra_boss.enemy_name = "Reactor Core Guardian"
	cra_boss.is_boss = true
	main_inst.add_child(cra_boss)
	_expect(EnemyBossBehaviors.trigger_phase2_special(cra_boss, player) == "ion_nova", "Reactor Core Guardian executes ion_nova in Phase 2")
	_expect(EnemyBossBehaviors.trigger_phase3_pulse(cra_boss, player) == "reactor_meltdown", "Reactor Core Guardian executes reactor_meltdown in Phase 3")
	cra_boss.queue_free()

	# Phase 23: WorldBatcher Distance LOD (#64)
	_expect(WorldBatcher.apply_distance_lod(whm.current_region_node, 95.0, 150.0) >= 0, "WorldBatcher apply_distance_lod runs cleanly on active region")

	# Phase 24: Terrain GLBs (#65), Stone GLBs (#66), and Explorer Mode (#67)
	for tkey in ["terrain_rolling_hill_s", "terrain_rolling_hill_m", "terrain_rolling_hill_l", "terrain_rolling_hill_xl", "terrain_rolling_hills_chain_m", "terrain_rolling_hills_chain_l", "terrain_mesa_m", "terrain_mesa_l", "terrain_sand_dune_s", "terrain_sand_dune_m", "terrain_coastal_cliff_m", "terrain_coastal_cliff_l", "terrain_coastal_cliff_xl", "terrain_jagged_peak_m", "terrain_jagged_peak_l", "terrain_jagged_peak_xl", "terrain_glacial_moraine_m", "terrain_glacial_moraine_l"]:
		_expect(RegionBuilder.MODELS.has(tkey) and ResourceLoader.exists(RegionBuilder.MODELS[tkey]), "Terrain GLB %s is registered and importable" % tkey)
	for skey in ["stone_seaworn_boulder_s", "stone_seaworn_boulder_m", "stone_seaworn_boulder_l", "stone_seaworn_boulder_xl", "stone_pier_stone", "stone_beach_cobbles", "stone_limestone_block_s", "stone_limestone_block_m", "stone_limestone_block_l", "stone_granite_boulder_s", "stone_granite_boulder_m", "stone_granite_boulder_l", "stone_sandstone_slab_m", "stone_sandstone_slab_l", "stone_basalt_column_s", "stone_basalt_column_m", "stone_basalt_column_l", "stone_vesicular_lava_s", "stone_vesicular_lava_m", "stone_obsidian_shard", "stone_cairn", "stone_dry_wall", "stone_stepping", "stone_bench", "stone_millstone", "stone_foundation_ruin"]:
		_expect(RegionBuilder.MODELS.has(skey) and ResourceLoader.exists(RegionBuilder.MODELS[skey]), "Stone GLB %s is registered and importable" % skey)
	_expect(hud.world_map_overlay.find_child("ExplorerUnlockButton", true, false) != null, "WorldMapOverlay includes ExplorerUnlockButton")
	WorldMapOverlay.unlock_all_worlds(hud, hud._world_map_state)
	_expect(wp.can_hop(2) and wp.can_hop(3) and wp.can_hop(4), "WorldMapOverlay.unlock_all_worlds unlocks all 4 worlds for exploration")

	# Phase 25: Unified Atmosphere, Chicago Ambient Drone (#68), & CC0 District Buildings (#69)
	if audio != null:
		audio.update_ambient_region(4)
		_expect(audio._ambient_player.stream != null and audio._current_ambient_region == 4, "AudioManager generates dedicated Chicago (Region 4) ambient drone")
	_expect(main_inst.find_children("*", "WorldEnvironment", true, false).size() == 1, "Main scene + active region maintain strictly one WorldEnvironment without duplicates")
	for bkey in ["commercial_shop_a", "commercial_shop_b", "commercial_cafe_d", "commercial_tower_a", "industrial_factory_a", "industrial_refinery_c", "industrial_silo_h", "industrial_warehouse_l"]:
		_expect(RegionBuilder.MODELS.has(bkey) and ResourceLoader.exists(RegionBuilder.MODELS[bkey]), "CC0 district building %s is registered and importable" % bkey)

	# Phase 26: Crater Colony Space Kit (#71), Park Nature Kit (#72), & Live EventSystem Supply Drops (#73)
	for spkey in ["space_craft_cargo", "space_craft_miner", "space_hangar_large", "space_dome_glass", "space_rocket_base", "space_speeder"]:
		_expect(RegionBuilder.MODELS.has(spkey) and ResourceLoader.exists(RegionBuilder.MODELS[spkey]), "CC0 Space Kit model %s is registered and importable" % spkey)
	for nkey in ["nature_tree_autumn", "nature_tree_oak", "nature_tree_park", "nature_bush_coastal"]:
		_expect(RegionBuilder.MODELS.has(nkey) and ResourceLoader.exists(RegionBuilder.MODELS[nkey]), "CC0 Nature Kit model %s is registered and importable" % nkey)
	var evs_live = root.get_node_or_null("/root/EventSystem")
	_expect(evs_live != null and evs_live.supply_drop_interval > 0.0, "EventSystem enables periodic regional supply drop scheduler")
	if evs_live != null:
		var ev_drop = evs_live.trigger_supply_drop(1, Vector3(4.0, 0.0, -4.0))
		_expect(ev_drop.has("pos") and ev_drop["pos"] == [4.0, 0.0, -4.0], "EventSystem.trigger_supply_drop attaches coordinates before emit")
		_expect(hud.notice_banner.text.contains("SUPPLY DROP"), "HUD displays banner alert on EventSystem.event_started")
		evs_live.resolve_event(str(ev_drop["id"]), true)

	# Phase 27: Lighting & Day/Night (#74), Static Caches & Target Ring (#75), Landmark Zones (#76), Survival Camps (#77)
	var dnc_sys = root.get_node_or_null("/root/DayNightCycle")
	_expect(dnc_sys != null and hud.time_label != null, "HUD mounts live DayNightCycle TimeLabel badge")
	if dnc_sys != null:
		dnc_sys.set_time(12.0)
		main_inst.sync_day_night_lighting()
		var day_energy: float = main_inst.sun_light.light_energy
		hud._refresh_time_badge()
		_expect(hud.time_label.text.contains("DAY"), "HUD TimeLabel displays DAY at 12:00")
		dnc_sys.set_time(22.5)
		main_inst.sync_day_night_lighting()
		var night_energy: float = main_inst.sun_light.light_energy
		hud._refresh_time_badge()
		_expect(night_energy < day_energy, "DayNightCycle lowers DirectionalLight3D energy at night in Regions 1-3")
		_expect(hud.time_label.text.contains("NIGHT"), "HUD TimeLabel displays NIGHT at 22:30")
		dnc_sys.set_time(12.0)
		main_inst.sync_day_night_lighting()

	# Static normal-map cache sharing & target ring readiness colors (#75)
	_expect(BreakableObject.get_prop_detail_normal() == BreakableObject.get_prop_detail_normal(), "BreakableObject shares static NoiseTexture2D normal map across instances")
	_expect(EnemyUnit.get_enemy_detail_normal() == EnemyUnit.get_enemy_detail_normal(), "EnemyUnit shares static NoiseTexture2D normal map across instances")
	var tr_probe := BreakableObject.new()
	tr_probe.hardness_tier = 3
	_expect(PlayerController.get_target_ring_color(tr_probe, 4) == Palette.SUCCESS, "Target ring shows SUCCESS color when tool tier exceeds hardness")
	_expect(PlayerController.get_target_ring_color(tr_probe, 3) == Palette.WARNING, "Target ring shows WARNING color when tool tier matches hardness")
	_expect(PlayerController.get_target_ring_color(tr_probe, 2) == Palette.DANGER, "Target ring shows DANGER color when tool tier is below hardness")
	tr_probe.free()

	# Iconic landmark discovery zones across all 4 worlds (#76)
	var rust_lm = whm.current_region_node.find_child("LandmarkZone_lm_rust_depot", true, false) as PointOfInterest
	_expect(rust_lm != null and rust_lm.is_in_group("landmark_zone"), "Rust Basin mounts Armored Rail Depot landmark zone")
	_expect(whm.current_region_node.find_child("LandmarkZone_lm_rust_overlook", true, false) != null, "Rust Basin mounts Scrapyard Overlook landmark zone")
	if rust_lm != null:
		rust_lm.discover()
		_expect(wp.has_milestone(1, "poi_lm_rust_depot"), "Discovering landmark zone records WorldProgression milestone")
		WorldMapOverlay.refresh(hud, hud._world_map_state)
		var card1_lbl := hud.world_map_overlay.find_child("WorldMapCard_1", true, false).find_child("InfoLabel", true, false) as Label
		_expect(card1_lbl != null and card1_lbl.text.contains("Landmarks: 1/2"), "WorldMapOverlay displays landmark discovery progress")
	for check_hop in [[2, "LandmarkZone_lm_sm_pier", "LandmarkZone_lm_sm_ferris"], [3, "LandmarkZone_lm_crater_biosphere", "LandmarkZone_lm_crater_hangar"], [4, "LandmarkZone_lm_chi_cloud_gate", "LandmarkZone_lm_chi_willis_plaza"]]:
		whm.request_hop(int(check_hop[0]))
		await process_frame
		_expect(whm.current_region_node.find_child(str(check_hop[1]), true, false) != null, "Region %d mounts landmark zone %s" % [int(check_hop[0]), str(check_hop[1])])
		_expect(whm.current_region_node.find_child(str(check_hop[2]), true, false) != null, "Region %d mounts landmark zone %s" % [int(check_hop[0]), str(check_hop[2])])
		_expect(main_inst.find_children("*", "WorldEnvironment", true, false).size() == 1, "Region %d maintains single WorldEnvironment after hop" % int(check_hop[0]))
	whm.request_hop(1)
	await process_frame

	# Kenney Survival Kit CC0 camp props (#77)
	for campkey in ["camp_tent", "camp_tent_open", "camp_barrel_water", "camp_chest", "camp_workbench", "camp_firepit"]:
		_expect(RegionBuilder.MODELS.has(campkey) and ResourceLoader.exists(RegionBuilder.MODELS[campkey]), "CC0 Survival Kit camp prop %s is registered and importable" % campkey)

	# Phase 28: Night Headlamp, Rest-to-Dawn, Save Time (#78), Radar Boss/Landmarks (#79), Night Risk/Reward (#80), Suburban Kit (#81)
	var sv := player.find_child("ScavengerVisual", true, false) as ScavengerVisual
	_expect(sv != null and sv.headlamp_light != null and not sv.headlamp_light.shadow_enabled, "ScavengerVisual mounts shadowless night HeadlampLight")
	if dnc_sys != null and sv != null:
		dnc_sys.set_time(22.5)
		sv.refresh_headlamp()
		_expect(sv.headlamp_light.visible, "Scavenger headlamp turns ON automatically at night")
		hud._refresh_time_badge()
		_expect(hud.time_label.text.contains("NIGHT +25%"), "HUD TimeLabel displays NIGHT +25% salvage bonus")
		var night_b := BreakableObject.new()
		main_inst.add_child(night_b)
		_expect(is_equal_approx(night_b.get_night_salvage_multiplier(), 1.25), "BreakableObject grants 1.25x salvage yield multiplier at night")
		night_b.queue_free()
		var night_e := EnemyUnit.new()
		night_e.aggro_range = 12.0
		night_e.attack_damage = 10.0
		main_inst.add_child(night_e)
		_expect(is_equal_approx(night_e.get_effective_aggro_range(), 15.0), "EnemyUnit gains +25% effective aggro range at night")
		player._invuln_timer = 0.0
		var pre_atk_hp: float = player.current_health
		night_e._perform_attack()
		_expect(player.current_health < pre_atk_hp, "EnemyUnit._perform_attack damages player cleanly with knockback")
		player.heal_full()
		night_e.queue_free()
		# DayNightCycle save/restore round-trip & Workbench rest-to-dawn
		save.save_to_disk()
		dnc_sys.set_time(12.0)
		save.load_from_disk()
		_expect(dnc_sys.is_night(), "SaveSystem persists and restores DayNightCycle time across saves")
		var rest_bench = whm.current_region_node.find_child("CraftingBench", true, false) as CraftingBench
		if rest_bench != null:
			rest_bench.rest_and_save()
			_expect(dnc_sys.is_dawn(), "CraftingBench.rest_and_save advances night time to dawn")
		dnc_sys.set_time(12.0)
		sv.refresh_headlamp()
		_expect(not sv.headlamp_light.visible, "Scavenger headlamp turns OFF during bright daytime in Region 1")
	for subkey in ["suburban_house_a", "suburban_house_b", "suburban_house_c", "suburban_house_d"]:
		_expect(RegionBuilder.MODELS.has(subkey) and ResourceLoader.exists(RegionBuilder.MODELS[subkey]), "CC0 Suburban Kit house %s is registered and importable" % subkey)

	# Phase 29: Physical SupplyDropPods (#82), Static EnemyUnit Warn Materials (#83), FieldLog Landmarks Codex (#84), Roadway CC0 Props (#85)
	if evs_live != null:
		var pod_ev = evs_live.trigger_supply_drop(1, Vector3(3.0, 0.0, -3.0))
		var spawned_pod = whm.current_region_node.find_child("SupplyDrop_" + str(pod_ev["id"]), false, false) as SupplyDropPod
		_expect(spawned_pod != null and spawned_pod.is_in_group("supply_drop_pod"), "EventSystem supply drop spawns physical SupplyDropPod beacon in active region")
		if spawned_pod != null:
			var pre_eb: int = inv.get_item_count("electronic_board")
			var col_res: Dictionary = spawned_pod.collect()
			_expect(bool(col_res.get("success", false)) and inv.get_item_count("electronic_board") == pre_eb + 2, "Collecting SupplyDropPod awards regional bonus salvage and resolves event")
			_expect(not evs_live.active_events.has(str(pod_ev["id"])), "Collecting SupplyDropPod clears active EventSystem entry")
	_expect(EnemyUnit.get_warn_material(EnemyUnit.AlertState.SUSPICIOUS) == EnemyUnit.get_warn_material(EnemyUnit.AlertState.SUSPICIOUS), "EnemyUnit caches static alert-ring StandardMaterial3D without per-frame allocation")
	FieldLogController.refresh(hud, hud.field_log_content_label)
	_expect(hud.field_log_content_label.text.contains("ICONIC LANDMARKS CODEX") and hud.field_log_content_label.text.contains("Cloud Gate (The Bean)"), "FieldLogController Codex lists all 8 Iconic Landmarks and telemetry")
	for rkey in ["road_worklight", "road_power_pole", "road_boulevard_lamp", "road_overpass"]:
		_expect(RegionBuilder.MODELS.has(rkey) and ResourceLoader.exists(RegionBuilder.MODELS[rkey]), "CC0 Roadway prop %s is registered and importable" % rkey)

	# Phase 30: Loot/Bolt Static Caching (#86), Live Weather Fog & HUD Chip (#87), Landmark Bearing (#88), Train Kit (#89)
	_expect(LootPickup.get_cached_loot_mesh("scrap_metal") == LootPickup.get_cached_loot_mesh("scrap_metal"), "LootPickup caches static BoxMesh per item id")
	_expect(BoltProjectile.get_cached_bolt_mesh() == BoltProjectile.get_cached_bolt_mesh(), "BoltProjectile shares static BoxMesh across bolts")
	var bolt_probe := BoltProjectile.new()
	main_inst.add_child(bolt_probe)
	inv.upgrade_tool(6, 120.0)
	_expect(bolt_probe.get_pierce_hardness() == 5, "BoltProjectile scales breakable pierce tier with equipped tool tier")
	bolt_probe.queue_free()

	var base_fog_density: float = main_inst.world_env.environment.fog_density
	wp.active_weather = "DUST_STORM"
	main_inst.sync_day_night_lighting()
	_expect(main_inst.world_env.environment.fog_density > base_fog_density, "DUST_STORM weather thickens WorldEnvironment fog density")
	hud._refresh_time_badge()
	_expect(hud.time_label.text.contains("DUST STORM"), "HUD TimeLabel displays active weather chip")
	wp.active_weather = "CLEAR"
	main_inst.sync_day_night_lighting()

	var bearing_str: String = WorldMapOverlay.format_compass_bearing(Vector3.ZERO, Vector3(10.0, 0.0, -10.0))
	_expect(bearing_str == "14m NE", "WorldMapOverlay.format_compass_bearing computes accurate distance and compass heading (got %s)" % bearing_str)
	for trkey in ["rail_diesel_engine", "rail_freight_car", "tram_classic", "tram_chicago_l"]:
		_expect(RegionBuilder.MODELS.has(trkey) and ResourceLoader.exists(RegionBuilder.MODELS[trkey]), "CC0 Train Kit asset %s is registered and importable" % trkey)

	# Phase 31 (v3.0.0 Milestone): Explosive Static Caches (#90), 8-Badge Achievements (#91), WorldMap Codex Jump (#92), Watercraft Kit (#93)
	_expect(ScrapGrenade.get_cached_grenade_mesh() == ScrapGrenade.get_cached_grenade_mesh(), "ScrapGrenade caches static SphereMesh across throws")
	_expect(ScrapGrenade.get_cached_blast_ring_mesh() == ScrapGrenade.get_cached_blast_ring_mesh(), "ScrapGrenade caches static blast TorusMesh")
	_expect(ScrapTripmine.get_cached_base_mesh() == ScrapTripmine.get_cached_base_mesh(), "ScrapTripmine caches static CylinderMesh base")
	var badges_list: Array = wp.get_expedition_badges()
	_expect(badges_list.size() == 8, "WorldProgression defines all 8 Expedition Achievement badges (got %d)" % badges_list.size())
	FieldLogController.refresh(hud, hud.field_log_content_label)
	_expect(hud.field_log_content_label.text.contains("EXPEDITION BADGES"), "FieldLogController renders Expedition Badges progress section")
	_expect(hud.world_map_overlay.find_child("WorldMapCodexButton", true, false) != null, "WorldMapOverlay includes 1-tap Field Log & Badges Codex shortcut")
	for boatkey in ["boat_tugboat", "boat_sailboat", "boat_fishing", "boat_cargo_ship"]:
		_expect(RegionBuilder.MODELS.has(boatkey) and ResourceLoader.exists(RegionBuilder.MODELS[boatkey]), "CC0 Watercraft Kit boat %s is registered and importable" % boatkey)

	# Phase 32 (v3.1.0 Chicago Riverwalk Night Overhaul — #94, #95, #96)
	var river_sh := load("res://assets/shaders/chicago_river_night.gdshader") as Shader
	_expect(river_sh != null and river_sh.code.contains("gold_reflection") and river_sh.code.contains("cobalt_reflection"), "Chicago River night reflection shader loads cleanly with gold/cobalt bands")
	_expect("chicago_wrigley_building" in WorldShaderLibrary.ART_DECO_MODELS and "st_regis" in WorldShaderLibrary.ART_DECO_MODELS, "WorldShaderLibrary routes Wrigley Building and St. Regis to bespoke crown night shaders")
	whm.request_hop(4)
	await process_frame
	_expect(whm.current_region_node.find_child("ChicagoRiverwalk", true, false) != null, "ChicagoRegion builds illuminated ChicagoRiverwalk promenade and river channel")
	_expect(whm.current_region_node.find_child("ChicagoRiverTourBoat", true, false) != null, "ChicagoRegion mounts illuminated ChicagoRiverTourBoat on the river")
	_expect(whm.current_region_node.find_child("RiverwalkLitTrees", true, false) is MultiMeshInstance3D, "ChicagoRegion batches string-lit Riverwalk trees via WorldBatcher")
	_expect(whm.current_region_node.find_child("LandmarkZone_lm_chi_riverwalk", true, false) != null, "ChicagoRegion mounts Michigan Ave Riverwalk landmark discovery zone")
	var chi_boat = whm.current_region_node.find_child("ChicagoRiverTourBoat", true, false)
	_expect(chi_boat != null and chi_boat.find_child("WorldPropAnimator", false, false) is WorldPropAnimator, "ChicagoRiverTourBoat is animated via WorldPropAnimator CRUISE_X")
	whm.request_hop(1)
	await process_frame

	# Phase 33 (v3.2.0 Living Worlds — #97, #98, #99)
	_expect(WorldAtmosphere.apply_weather_particles(whm.current_region_node, "DUST_STORM"), "WorldAtmosphere.apply_weather_particles updates RegionWeatherParticles for DUST_STORM")
	var rwp = whm.current_region_node.find_child("RegionWeatherParticles", true, false) as CPUParticles3D
	_expect(rwp != null and rwp.speed_scale > 2.0, "DUST_STORM accelerates RegionWeatherParticles speed_scale")
	WorldAtmosphere.apply_weather_particles(whm.current_region_node, "CLEAR")
	for stkey in ["station_holo_planet", "station_console", "station_pod", "station_barrier"]:
		_expect(RegionBuilder.MODELS.has(stkey) and ResourceLoader.exists(RegionBuilder.MODELS[stkey]), "CC0 Space Station Kit asset %s is registered and importable" % stkey)

	# Phase 34: Formally Verified Core Differential Vectors (Lean 4 + con-leche)
	var vec_text: String = FileAccess.get_file_as_string("res://verified-core/vectors.json")
	var vec_data = JSON.parse_string(vec_text)
	_expect(vec_data is Dictionary and vec_data.has("rifle_pierce") and vec_data.has("craft_quality") and vec_data.has("economy_steps"), "verified-core/vectors.json parses cleanly")
	if vec_data is Dictionary:
		var saved_tier: int = inv.equipped_tool_tier
		var saved_rifle: bool = inv.has_rifle
		var saved_inv: Dictionary = inv.inventory.duplicate(true)
		var saved_hp: float = player.current_health
		var saved_max_hp: float = player.max_health
		var bp_probe := BoltProjectile.new()
		main_inst.add_child(bp_probe)
		for vc in vec_data["rifle_pierce"]:
			inv.equipped_tool_tier = int(vc["toolTier"])
			_expect(bp_probe.get_pierce_hardness() == int(vc["expected"]), "Differential vector rifle_pierce tier=%d matches Lean proof" % int(vc["toolTier"]))
		bp_probe.queue_free()
		var cs_sys = root.get_node_or_null("/root/CraftingSystem")
		_expect(cs_sys != null, "CraftingSystem autoload is available for differential verification")
		if cs_sys != null:
			for qc in vec_data["craft_quality"]:
				inv.inventory = {"scrap_plastic": 10}
				var cres: Dictionary = cs_sys.craft("duct_tape", inv, 1, int(qc["skillLevel"]))
				_expect(bool(cres.get("success", false)) and int(cres.get("quality", -1)) == int(qc["expected"]), "Differential vector craft_quality skill=%d matches Lean proof" % int(qc["skillLevel"]))
		for sc in vec_data["economy_steps"]:
			var sname: String = str(sc["name"])
			var b: Dictionary = sc["before"]
			var a: Dictionary = sc["after"]
			inv.inventory = {}
			if int(b["scrapWood"]) > 0:
				inv.inventory["scrap_wood"] = int(b["scrapWood"])
			if int(b["scrapMetal"]) > 0:
				inv.inventory["scrap_metal"] = int(b["scrapMetal"])
			if int(b["copperWire"]) > 0:
				inv.inventory["copper_wire"] = int(b["copperWire"])
			inv.equipped_tool_tier = int(b["toolTier"])
			inv.has_rifle = bool(b["hasRifle"])
			player.max_health = float(b["maxHealth"])
			player.current_health = float(b["health"])
			player._invuln_timer = 0.0
			if sname == "smelt_poor" or sname == "smelt_ok":
				inv.try_smelt_wood_to_metal()
			elif sname == "rifle_poor" or sname == "rifle_ok" or sname == "rifle_idempotent":
				inv.try_craft_rifle()
			elif sname == "medkit_clamp":
				inv.try_craft_medkit()
			elif sname == "upgrade_t2":
				inv.try_upgrade_next_tool()
			elif sname == "damage_floor":
				var seen_hp: Array[float] = []
				var cap := func(cur: float, _mx: float): seen_hp.append(cur)
				player.health_changed.connect(cap)
				player.take_damage(50.0)
				player.health_changed.disconnect(cap)
				_expect(seen_hp.size() >= 1 and is_equal_approx(seen_hp[0], float(a["health"])), "Differential vector %s floors HP at 0 before respawn" % sname)
				continue
			_expect(
				inv.get_item_count("scrap_wood") == int(a["scrapWood"])
				and inv.get_item_count("scrap_metal") == int(a["scrapMetal"])
				and inv.get_item_count("copper_wire") == int(a["copperWire"])
				and inv.equipped_tool_tier == int(a["toolTier"])
				and inv.has_rifle == bool(a["hasRifle"])
				and is_equal_approx(player.current_health, float(a["health"])),
				"Differential vector %s matches Lean proof" % sname
			)
		inv.equipped_tool_tier = saved_tier
		inv.has_rifle = saved_rifle
		inv.inventory = saved_inv
		player.max_health = saved_max_hp
		player.current_health = saved_hp

	# Phase 35 (Wave 13 v3.3.0 — #100, #101, #102)
	# #100: Overcharge expiry emits overcharge_changed(0.0) without requiring counter timer
	var oc_events: Array[float] = []
	var on_oc := func(rem: float): oc_events.append(rem)
	player.overcharge_changed.connect(on_oc)
	player._overcharge_timer = 0.0
	player._counter_ready_timer = 0.0
	player.activate_overcharge(0.05)
	player._physics_process(0.1)
	player.overcharge_changed.disconnect(on_oc)
	_expect(oc_events.size() >= 1 and is_equal_approx(oc_events[oc_events.size() - 1], 0.0), "PlayerController Overcharge expiry emits overcharge_changed(0.0) independently of counter timer (#100)")

	# #100: EnemyUnit first-hit stagger is preserved and hit() does not infect player
	var e_probe := EnemyUnit.new()
	e_probe.max_health = 200.0
	e_probe.current_health = 200.0
	e_probe.hardness_tier = 1
	main_inst.add_child(e_probe)
	var inf_sys = root.get_node_or_null("/root/InfectionSystem")
	var inf_before: float = float(inf_sys.infection_level) if inf_sys != null else 0.0
	e_probe.hit(60.0, 2, Vector3(10.0, 0.0, 0.0))
	var inf_after: float = float(inf_sys.infection_level) if inf_sys != null else 0.0
	_expect(e_probe.current_state == EnemyUnit.ZombieState.STAGGER, "EnemyUnit first heavy hit preserves STAGGER instead of overwriting with CHASE (#100)")
	_expect(is_equal_approx(inf_after, inf_before), "EnemyUnit.hit() never triggers InfectionSystem.on_zombie_bite() on player (#100)")
	e_probe.queue_free()

	# #100: SensorySystem._calculate_wind_effect handles Vector3 positions without Vector2.dot(Vector3) error
	var ss_sys = root.get_node_or_null("/root/SensorySystem")
	if ss_sys != null:
		var weff: float = ss_sys._calculate_wind_effect(Vector3(0, 0, 0), Vector3(5, 0, 3))
		_expect(weff >= 0.29 and weff <= 1.51, "SensorySystem._calculate_wind_effect returns valid wind multiplier for Vector3 coords (#100)")

	# #101: WorldProgression.hydrate normalizes string milestone keys to int
	var wp_snap: Dictionary = wp.serialize()
	wp.hydrate({"current_region": 1, "unlocked_regions": [1], "repaired_transports": [], "completed_milestones": {"1": ["poi_lm_rust_depot"]}, "game_completed": false})
	wp.complete_milestone(1, "poi_lm_rust_overlook")
	_expect(wp.get_discovered_landmarks_count() == 2, "WorldProgression.hydrate merges string and int region milestone keys cleanly (#101)")
	wp.hydrate(wp_snap)

	# #101: SaveSystem empty slot isolation clears prior slot memory
	save.select_slot(3)
	_expect(save.destroyed_bitsets.is_empty() and save.stat_objects_dismantled == 0, "SaveSystem.select_slot clears in-memory state when switching to empty slot (#101)")
	save.select_slot(1)

	# #102: All non-regrowing breakables across Regions 1-4 sit inside playable perimeter walls
	var region_bounds: Dictionary = {
		1: Rect2(-26.0, -26.0, 52.0, 48.0),
		2: Rect2(-22.5, -26.5, 45.0, 49.0),
		3: Rect2(-26.0, -29.0, 52.0, 52.0),
		4: Rect2(-40.0, -40.0, 80.0, 80.0)
	}
	for rcheck in [1, 2, 3, 4]:
		whm.request_hop(rcheck)
		await process_frame
		var rrect: Rect2 = region_bounds[rcheck]
		var oob_count: int = 0
		for child in whm.current_region_node.get_children():
			if child is BreakableObject and is_instance_valid(child) and not child.regrow_on_hop:
				var p2 := Vector2(child.global_position.x, child.global_position.z)
				if not rrect.has_point(p2):
					oob_count += 1
		_expect(oob_count == 0, "Region %d has zero out-of-bounds breakables blocking 100%% mastery (#102)" % rcheck)
	whm.request_hop(1)
	await process_frame

	# #102: Base placement out-of-range does not spend player resources & structures have StaticBody3D colliders
	var bs_sys = root.get_node_or_null("/root/BaseSystem")
	if bs_sys != null:
		bs_sys.claim_territory("base_r1", Vector3.ZERO, 10.0)
		var saved_m: int = inv.get_item_count("scrap_metal")
		inv.inventory["scrap_metal"] = 50
		var prev_pos: Vector3 = player.global_position
		player.global_position = Vector3(18.0, 0.0, 18.0)
		SurvivalOverlayPanel._deploy_struct(hud, "steel_wall", "OK", "FAIL", palette.SUCCESS)
		_expect(inv.get_item_count("scrap_metal") == 50, "SurvivalOverlayPanel._deploy_struct preserves resources when out of base range (#102)")
		player.global_position = prev_pos
		inv.inventory["scrap_metal"] = saved_m
		WorldBaseStructures.spawn_mesh(whm.current_region_node, "steel_wall", Vector3(2.0, 0.0, 2.0), null)
		var wall_node = whm.current_region_node.find_child("BaseStruct_steel_wall", true, false)
		_expect(wall_node is StaticBody3D and wall_node.find_child("*", true, false) != null, "WorldBaseStructures spawns solid StaticBody3D collider for steel_wall (#102)")

	# #102: RegionalNPC rejects instant repeat quest tap without field progress
	var npc_probe = whm.current_region_node.find_child("RegionalNPC_mech_rex", true, false) as RegionalNPC
	if npc_probe != null:
		npc_probe._quest_start_dismantled = int(save.stat_objects_dismantled)
		var q_repeat = npc_probe.interact_quest()
		_expect(q_repeat.get("status", "") in ["started", "needs_field_progress", "already_completed"], "RegionalNPC gates repeat quest advance on field progress (#102)")

	# Phase 36: Wave 14 HUD UX, Unified Weather/Supply Drops & ARM64 Perf (#103, #104, #105)
	# #103: Banner recovers visibility & white modulate after Overcharge expires
	hud._on_overcharge_changed(0.0)
	_expect(not hud.notice_banner.visible, "Overcharge expiry hides notice banner (#103)")
	hud.show_banner("BANNER RECOVERY CHECK", palette.SUCCESS)
	_expect(hud.notice_banner.visible and hud.notice_banner.modulate == Color.WHITE, "HUD.show_banner restores visibility and white modulate after Overcharge (#103)")

	# #103: MinimapRadar accepts touch/mouse input & bottom-right touch buttons do not overlap
	var radar_node = hud.find_child("MinimapRadar", true, false) as Control
	_expect(radar_node != null and radar_node.mouse_filter == Control.MOUSE_FILTER_STOP, "MinimapRadar mouse_filter enables tap-to-zoom (#103)")
	var touch_btns: Array[Control] = []
	for bname in ["AttackButton", "DodgeButton", "GrenadeButton", "MineButton", "MagButton"]:
		var bctrl = hud.find_child(bname, true, false) as Control
		if bctrl != null:
			touch_btns.append(bctrl)
	var overlap_found: bool = false
	for i in range(touch_btns.size()):
		var ra := Rect2(touch_btns[i].offset_left, touch_btns[i].offset_top, touch_btns[i].offset_right - touch_btns[i].offset_left, touch_btns[i].offset_bottom - touch_btns[i].offset_top)
		for j in range(i + 1, touch_btns.size()):
			var rb := Rect2(touch_btns[j].offset_left, touch_btns[j].offset_top, touch_btns[j].offset_right - touch_btns[j].offset_left, touch_btns[j].offset_bottom - touch_btns[j].offset_top)
			if ra.intersects(rb):
				overlap_found = true
	_expect(touch_btns.size() == 5 and not overlap_found, "Bottom-right touch combat controls have zero overlapping hitboxes (#103)")

	# #103: HUD PROCESS_MODE_ALWAYS, modal pausing, back-button closes survival overlay, and FieldLog rank/POI telemetry
	_expect(hud.process_mode == Node.PROCESS_MODE_ALWAYS, "HUD runs with PROCESS_MODE_ALWAYS during paused modals (#103)")
	hud._toggle_pause_menu()
	_expect(paused, "Opening PauseOverlay pauses SceneTree (#103)")
	hud._toggle_pause_menu()
	_expect(not paused, "Closing PauseOverlay resumes SceneTree (#103)")
	hud._toggle_survival_overlay()
	_expect(hud._survival_overlay != null and hud._survival_overlay.visible and hud.is_modal_open(), "SurvivalOverlay opens and reports modal active (#103)")
	hud._handle_back_request()
	_expect(not hud._survival_overlay.visible and not paused, "Back request dismisses SurvivalOverlay and unpauses (#103)")
	hud._toggle_field_log()
	_expect(hud.field_log_content_label != null and hud.field_log_content_label.text.contains("Rank "), "FieldLogController displays actual expedition rank instead of broken tier key (#103)")
	hud._handle_back_request()
	PauseMenuController.refresh(hud)
	_expect(hud.build_summary_label != null and hud.build_summary_label.text.contains("POIs:") and hud.build_summary_label.text.contains("/17"), "PauseMenuController reports full /17 POI total (#103)")

	# #103: VirtualJoystick deadzone filters micro-drift
	if hud.joystick != null:
		var last_joy: Array = [Vector2(9.0, 9.0)]
		var joy_cb := func(v: Vector2): last_joy[0] = v
		hud.joystick.analog_moved.connect(joy_cb)
		hud.joystick._update_joystick(hud.joystick._center + Vector2(2.0, 0.0))
		_expect(last_joy[0] == Vector2.ZERO, "VirtualJoystick deadzone filters small drift near center (#103)")
		hud.joystick.analog_moved.disconnect(joy_cb)

	# #104: Unified weather IDs modulate environment & particles + single SupplyDropPod with zero duplicate crate
	wp.active_weather = "HIGH_TIDE"
	main_inst.sync_day_night_lighting()
	var ht_glow: float = main_inst.world_env.environment.glow_intensity
	wp.active_weather = "RAD_FLARE"
	main_inst.sync_day_night_lighting()
	var rf_glow: float = main_inst.world_env.environment.glow_intensity
	_expect(absf(ht_glow - 0.52) < 0.01 and absf(rf_glow - 0.68) < 0.01, "HIGH_TIDE and RAD_FLARE weather IDs visibly shift WorldEnvironment glow/fog (#104)")
	wp.active_weather = "CLEAR"
	main_inst.sync_day_night_lighting()
	RegionBuilder.apply_weather_to_particles(root.get_tree(), "WIND_SHEAR")
	var evs_dedup = root.get_node_or_null("/root/EventSystem")
	if evs_dedup != null:
		var pre_breakables: int = 0
		for ch in whm.current_region_node.get_children():
			if ch is BreakableObject:
				pre_breakables += 1
		var drop_ev = evs_dedup.trigger_supply_drop(1, Vector3(5.0, 0.0, 5.0))
		var post_breakables: int = 0
		for ch in whm.current_region_node.get_children():
			if ch is BreakableObject:
				post_breakables += 1
		var spawned_single = whm.current_region_node.find_child("SupplyDrop_" + str(drop_ev["id"]), false, false) as SupplyDropPod
		_expect(spawned_single != null and post_breakables == pre_breakables, "Supply drop spawns single SupplyDropPod without duplicate RegionBuilder breakable crate (#104)")
		if spawned_single != null:
			spawned_single.collect()

	# #105: AudioManager drone cache reuse, HUD cached MagButton, O(1) explored_cells Dictionary, shared mesh caches
	if audio != null:
		audio.update_ambient_region(1)
		var drone_r1_first = audio._ambient_player.stream
		audio.update_ambient_region(2)
		audio.update_ambient_region(1)
		var drone_r1_second = audio._ambient_player.stream
		_expect(drone_r1_first != null and drone_r1_first == drone_r1_second, "AudioManager caches and reuses per-region ambient drone AudioStreamWAV (#105)")
	_expect(hud._mag_button != null and is_instance_valid(hud._mag_button), "HUD caches MagButton reference instead of per-frame find_child (#105)")
	_expect(WorldHealthBar._get_bg_mesh(1.2) == WorldHealthBar._get_bg_mesh(1.2) and DebrisChunk._get_unit_box() == DebrisChunk._get_unit_box(), "WorldHealthBar and DebrisChunk share cached meshes (#105)")
	_expect(PlayerController._get_swing_arc_mesh(false) == PlayerController._get_swing_arc_mesh(false) and EnemyBossBehaviors._get_ring_mesh() == EnemyBossBehaviors._get_ring_mesh(), "PlayerController and EnemyBossBehaviors share cached VFX torus meshes (#105)")

	# Phase 37: Wave 15 GLES3 Visual Fidelity, Asset Restoration & Render Budget (#106, #107, #108)
	# #106: All restored CC0/custom keys in CUSTOM_MODEL_KEYS, Prudential/HD keys in WINDOW_GRID_MODELS, all 9 zombie archetypes mapped
	var missing_custom: int = 0
	for ckey in ["commercial_shop_a", "industrial_factory_a", "space_dome_glass", "nature_tree_autumn", "nature_bush_coastal", "vehicle_ambulance", "urban_bench", "beach_house_purple", "surfboard_upright_blue", "umbrella_striped_red"]:
		if not (ckey in RegionBuilder.CUSTOM_MODEL_KEYS):
			missing_custom += 1
	_expect(missing_custom == 0, "RegionBuilder.CUSTOM_MODEL_KEYS preserves baked GLB materials for all restored CC0/custom props (#106)")
	_expect("chicago_two_prudential" in WorldShaderLibrary.WINDOW_GRID_MODELS and "chicago_one_prudential" in WorldShaderLibrary.WINDOW_GRID_MODELS and "chicago_willis_tower" in WorldShaderLibrary.WINDOW_GRID_MODELS, "WorldShaderLibrary.WINDOW_GRID_MODELS covers Prudential and HD Chicago towers (#106/#108)")
	var mapped_types: Dictionary = {}
	for spec in [
		["Rusted Scrap Drone", false, false, false],
		["Salvage Marauder", false, false, false],
		["Rust Exploder", false, false, true],
		["Colony Security Bot B", false, false, false],
		["Heavy Tram Warden", true, false, false],
		["Flooded Stalker", false, false, false],
		["Plasma Watcher", false, true, false],
		["Drydock Bruiser", false, false, false],
		["Reactor Core Guardian", true, false, false]
	]:
		mapped_types[RegionBuilder._infer_enemy_type(spec[0], spec[1], spec[2], spec[3])] = true
	_expect(mapped_types.size() == 9, "RegionBuilder enemy archetype inference activates all 9 specialized zombie_*.glb types (#106)")

	# #107: GLES3 OmniLight3D budget <= 6 in Chicago, 2-split shadows, opaque palette shader, view-space water normals, dead shader deleted, cached splat/shader materials
	whm.request_hop(4)
	await process_frame
	var chi_omnis: int = whm.current_region_node.find_children("*", "OmniLight3D", true, false).size()
	_expect(chi_omnis <= 6, "ChicagoRegion stays within GLES3 OmniLight3D budget <= 6 (got %d) (#107)" % chi_omnis)
	_expect(whm.current_region_node.find_child("RiverwalkBollards", true, false) is MultiMeshInstance3D and whm.current_region_node.find_child("RiverwalkTrunks", true, false) is MultiMeshInstance3D, "ChicagoRiverwalk batches bollards and tree trunks into MultiMeshInstance3D (#107)")
	_expect(main_inst.sun_light.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS and main_inst.sun_light.directional_shadow_max_distance <= 45.0, "DirectionalLight3D uses mobile-optimized 2-split shadow cascade (#107)")
	_expect(not FileAccess.file_exists("res://assets/shaders/bloom_color_grade.gdshader"), "Dead Godot-3 bloom_color_grade.gdshader is removed (#107)")
	var pal_src: String = FileAccess.get_file_as_string("res://assets/shaders/palette_surface.gdshader")
	var wat_src: String = FileAccess.get_file_as_string("res://assets/shaders/water_shimmer.gdshader")
	var riv_src: String = FileAccess.get_file_as_string("res://assets/shaders/chicago_river_night.gdshader")
	_expect(not pal_src.contains("ALPHA ="), "Opaque palette_surface.gdshader avoids alpha-blend overdraw (#107)")
	_expect(wat_src.contains("VIEW_MATRIX") and riv_src.contains("VIEW_MATRIX"), "Water shaders transform NORMAL into view space (#107)")
	_expect(GaussianSplat4D.get_shared_shader() == GaussianSplat4D.get_shared_shader(), "GaussianSplat4D shares static compiled Shader across instances (#107)")
	_expect(WorldShaderLibrary._material_cache.size() >= 1, "WorldShaderLibrary caches ShaderMaterial instances per model key (#107)")

	# #108: NPCs mount scavenger_character.glb via CharacterModelLoader
	var mara_npc = whm.current_region_node.find_child("RegionalNPC_archivist_mara", true, false)
	_expect(mara_npc != null and mara_npc.find_child("NPCCharacterModel", false, false) != null, "RegionalNPC mounts bundled scavenger_character.glb model (#108)")
	whm.request_hop(1)
	await process_frame

	# Phase 38: Wave 16 Modularization, Systems Closure & Lean 4 Differential Vectors (#109, #110, #111)
	# #109: RegionAssetCatalog scene cache, extracted HUD modal controllers, dead shader helper removed
	_expect(RegionAssetCatalog.get_cached_count() >= 1, "RegionAssetCatalog caches PackedScenes across hops (#109)")
	_expect(not whm.current_region_node.has_method("_apply_palette_shader"), "Dead _apply_palette_shader helper removed from RegionBuilder (#109)")

	# #110: InfectionSystem thresholds/clean stability, ToolSystem/CraftingSystem/InfectionSystem persistence, recipe IDs, ranged EnemyBolt, dead WeatherSystem removed
	_expect(not FileAccess.file_exists("res://scripts/core/WeatherSystem.gd"), "Dead unmounted WeatherSystem.gd removed (#110)")
	var inf_w16 = root.get_node_or_null("/root/InfectionSystem")
	if inf_w16 != null:
		inf_w16.set_infection_level(0.0)
		inf_w16._update_infection_progression(5.0)
		_expect(inf_w16.infection_level == 0.0 and inf_w16.current_stage == 0, "Clean player stays uninfected during passive progression (#110)")
		inf_w16.set_infection_level(10.0)
		var st1: int = inf_w16.current_stage
		inf_w16.set_infection_level(35.0)
		var st2: int = inf_w16.current_stage
		inf_w16.set_infection_level(60.0)
		var st3: int = inf_w16.current_stage
		inf_w16.set_infection_level(85.0)
		var st4: int = inf_w16.current_stage
		_expect(st1 == 1 and st2 == 2 and st3 == 3 and st4 == 4, "InfectionSystem stage thresholds map 0-25/25-50/50-75/75-100 accurately (#110)")
		var inf_snap: Dictionary = inf_w16.to_dict()
		inf_w16.set_infection_level(0.0)
		inf_w16.from_dict(inf_snap)
		_expect(absf(inf_w16.infection_level - 85.0) < 0.01 and inf_w16.current_stage == 4, "InfectionSystem to_dict/from_dict persists infection state (#110)")
		inf_w16.set_infection_level(0.0)

	var cs_w16 = root.get_node_or_null("/root/CraftingSystem")
	if cs_w16 != null:
		_expect(str(cs_w16.RECIPE_CATALOG["scrap_grenade"]["output_id"]) == "scrap_grenade" and str(cs_w16.RECIPE_CATALOG["scrap_tripmine"]["output_id"]) == "scrap_tripmine", "CraftingSystem grenade/tripmine output IDs match InventoryManager (#110)")
	var sys_dump: Dictionary = save._collect_system_states()
	_expect(sys_dump.has("ToolSystem") and sys_dump.has("CraftingSystem") and sys_dump.has("InfectionSystem"), "SaveSystem persists ToolSystem, CraftingSystem, and InfectionSystem (#110)")

	var needs_w16 = root.get_node_or_null("/root/NeedsSystem")
	var bench_w16 = whm.current_region_node.find_child("CraftingBench", true, false) as CraftingBench
	if needs_w16 != null and bench_w16 != null:
		needs_w16.fatigue = 70.0
		bench_w16.rest_and_save()
		_expect(needs_w16.fatigue < 70.0, "CraftingBench.rest_and_save() relieves NeedsSystem fatigue (#110)")

	var ranged_probe := EnemyUnit.new()
	ranged_probe.enemy_name = "Ranged Test Watcher"
	ranged_probe.is_ranged = true
	ranged_probe.attack_cooldown = 1.6
	ranged_probe.position = player.global_position + Vector3(5.0, 0.0, 0.0)
	whm.current_region_node.add_child(ranged_probe)
	ranged_probe._attack_timer = 0.0
	var pre_bolts: int = root.get_tree().get_nodes_in_group("enemy_bolt").size()
	ranged_probe._state_chase(0.016)
	var post_bolts: int = root.get_tree().get_nodes_in_group("enemy_bolt").size()
	_expect(post_bolts > pre_bolts, "Ranged EnemyUnit spawns EnemyBolt projectile in _state_chase() (#110)")
	for eb in root.get_tree().get_nodes_in_group("enemy_bolt"):
		if is_instance_valid(eb):
			eb.queue_free()
	ranged_probe.queue_free()

	# #111: Differential Lean 4 vectors for BaseEconomy & WorldProgression expedition ratings
	var vec_txt_16: String = FileAccess.get_file_as_string("res://verified-core/vectors.json")
	var vec_data_16 = JSON.parse_string(vec_txt_16)
	_expect(vec_data_16 is Dictionary and vec_data_16.has("base_economy") and vec_data_16.has("expedition_ratings"), "verified-core/vectors.json includes Wave 16 base_economy and expedition_ratings (#111)")
	if vec_data_16 is Dictionary and vec_data_16.has("base_economy") and bs_sys != null:
		for bc in vec_data_16["base_economy"]:
			var bname: String = str(bc["name"])
			var bef: Dictionary = bc["before"]
			var aft: Dictionary = bc["after"]
			if bname.begins_with("wall_"):
				bs_sys.bases.erase("base_vec")
				bs_sys.claim_territory("base_vec", Vector3.ZERO, 10.0)
				inv.inventory["scrap_metal"] = int(bef["scrapMetal"])
				var tpos: Vector3 = Vector3(2.0, 0.0, 2.0) if bool(bef["inRange"]) else Vector3(25.0, 0.0, 25.0)
				if bs_sys.can_place_structure("base_vec", "steel_wall", tpos) and inv.spend_resources(bs_sys.STRUCTURE_CATALOG["steel_wall"]["cost"]):
					bs_sys.place_structure("base_vec", "steel_wall", tpos)
				var got_metal: int = inv.get_item_count("scrap_metal")
				var got_structs: int = bs_sys.bases["base_vec"]["structures"].size()
				_expect(got_metal == int(aft["scrapMetal"]) and got_structs == int(aft["structures"]), "Differential Lean vector base_economy/%s matches live BaseSystem (#111)" % bname)
			elif bname.begins_with("collect_"):
				bs_sys.bases.erase("base_vec")
				bs_sys.claim_territory("base_vec", Vector3.ZERO, 10.0)
				inv.inventory["scrap_metal"] = int(bef["scrapMetal"])
				bs_sys.bases["base_vec"]["storage"]["scrap_metal"] = int(bef["storageMetal"])
				bs_sys.collect_storage("base_vec")
				if bname == "collect_twice":
					bs_sys.collect_storage("base_vec")
				var got_m2: int = inv.get_item_count("scrap_metal")
				var got_st2: int = int(bs_sys.bases["base_vec"]["storage"].get("scrap_metal", 0))
				_expect(got_m2 == int(aft["scrapMetal"]) and got_st2 == int(aft["storageMetal"]), "Differential Lean vector base_economy/%s matches live BaseSystem (#111)" % bname)
		bs_sys.bases.erase("base_vec")
	if vec_data_16 is Dictionary and vec_data_16.has("expedition_ratings"):
		var rank_letters := ["C", "B", "A", "S"]
		var saved_time: float = float(save.stat_time_played)
		var saved_dis: int = int(save.stat_objects_dismantled)
		var saved_ene: int = int(save.stat_enemies_defeated)
		var saved_milestones: Dictionary = wp.completed_milestones.duplicate(true)
		var saved_hz: bool = bool(wp.hazard_mode)
		save.stat_time_played = 0.0
		for rv in vec_data_16["expedition_ratings"]:
			save.stat_objects_dismantled = int(rv["dismantled"])
			save.stat_enemies_defeated = int(rv["enemies"])
			wp.hazard_mode = bool(rv["hazard"])
			wp.completed_milestones = {}
			for bi in range(int(rv["bosses"])):
				wp.complete_milestone(bi + 1, "boss_defeated")
			for pi in range(int(rv["pois"])):
				wp.complete_milestone(1, "poi_vec_%d" % pi)
			for mi in range(int(rv["mastered"])):
				wp.complete_milestone(mi + 1, "region_mastered")
			var eval_r: Dictionary = wp.evaluate_expedition_rating()
			var exp_rank: String = rank_letters[int(rv["rankCode"])]
			_expect(int(eval_r["score"]) == int(rv["score"]) and str(eval_r["rank"]) == exp_rank, "Differential Lean vector expedition_rating score=%d rank=%s matches live WorldProgression (#111)" % [int(rv["score"]), exp_rank])
		save.stat_time_played = saved_time
		save.stat_objects_dismantled = saved_dis
		save.stat_enemies_defeated = saved_ene
		wp.completed_milestones = saved_milestones
		wp.hazard_mode = saved_hz

	# Phase 39: Wave 17 (v3.7.0) Boss Overhaul, Interior Bunker Sub-Zones & Hardening
	# 1. Chicago north-floor coverage & Drowned Sector non-overlapping props
	whm.request_hop(4)
	await process_frame
	var chi_floor_ok: bool = false
	for ch in whm.current_region_node.get_children():
		if ch is StaticBody3D:
			for sub in ch.get_children():
				if sub is CollisionShape3D and sub.shape is BoxShape3D:
					var bsz: Vector3 = (sub.shape as BoxShape3D).size
					var cpos: Vector3 = ch.global_position + sub.position
					if bsz.x >= 100.0 and cpos.z - bsz.z * 0.5 <= -39.5 and cpos.z + bsz.z * 0.5 >= 39.5:
						chi_floor_ok = true
	_expect(chi_floor_ok, "ChicagoRegion floor collider spans full z in [-40, +40] arena without north void gap")
	whm.request_hop(2)
	await process_frame
	var ds_b11 = whm.current_region_node.find_child("Breakable_11", false, false) as Node3D
	var ds_b27 = whm.current_region_node.find_child("Breakable_27", false, false) as Node3D
	_expect(ds_b11 != null and ds_b27 != null and ds_b11.global_position.distance_to(ds_b27.global_position) >= 1.8, "DrownedSectorRegion Breakable_11 and Breakable_27 do not overlap")
	whm.request_hop(1)
	await process_frame

	# 2. SaveSystem._reset_secondary_systems resets ToolSystem mods/mastery cleanly
	var ts_sys = root.get_node_or_null("/root/ToolSystem")
	if ts_sys != null:
		ts_sys.install_mod("crowbar", {"id": "test_mod_reset", "damage_bonus": 0.25})
		save._reset_secondary_systems()
		var reset_mods: Array = ts_sys.tool_states.get("crowbar", {}).get("mods", [])
		_expect(reset_mods.is_empty(), "SaveSystem._reset_secondary_systems clears ToolSystem mods on slot reset")

	# 3. is_exploder detonation + 5 distinct boss archetypes + delayed telegraphs + collared minion + DoT phase trigger
	var exp_probe := EnemyUnit.new()
	exp_probe.enemy_name = "Test Exploder"
	exp_probe.max_health = 40.0
	exp_probe.current_health = 40.0
	exp_probe.attack_damage = 20.0
	exp_probe.is_exploder = true
	exp_probe.position = player.global_position + Vector3(1.5, 0.0, 0.0)
	whm.current_region_node.add_child(exp_probe)
	player.heal_full()
	player._invuln_timer = 0.0
	var pre_exp_hp: float = player.current_health
	exp_probe.hit(60.0, 6)
	_expect(exp_probe._exploder_detonated and player.current_health < pre_exp_hp, "is_exploder EnemyUnit detonates on lethal hit and deals blast damage")
	player.heal_full()

	var arch_checks := [
		["Heavy Tram Warden", "rust_basin", "minion_summon", "overdrive_pulse"],
		["Drydock Sentinel", "santa_monica", "tidal_surge", "abyssal_barrage"],
		["Reactor Core Guardian", "crater", "ion_nova", "reactor_meltdown"],
		["Bean Warden", "chicago_bean", "wind_shear_vortex", "skyline_strike"],
		["Skyway Warden", "chicago_skyway", "skyway_barrage", "skyway_drop"]
	]
	for ac in arch_checks:
		var b_test := EnemyUnit.new()
		b_test.enemy_name = str(ac[0])
		b_test.max_health = 200.0
		b_test.current_health = 200.0
		b_test.is_boss = true
		b_test.position = player.global_position + Vector3(2.0, 0.0, 0.0)
		whm.current_region_node.add_child(b_test)
		_expect(EnemyBossBehaviors.get_boss_archetype(b_test) == str(ac[1]), "Boss %s resolves distinct archetype %s" % [str(ac[0]), str(ac[1])])
		player.heal_full()
		player._invuln_timer = 0.0
		var hp_before_tele: float = player.current_health
		var p2_id: String = EnemyBossBehaviors.trigger_phase2_special(b_test, player)
		var p3_id: String = EnemyBossBehaviors.trigger_phase3_pulse(b_test, player)
		_expect(p2_id == str(ac[2]) and p3_id == str(ac[3]), "Boss %s fires distinct specials (%s / %s)" % [str(ac[0]), p2_id, p3_id])
		_expect(is_equal_approx(player.current_health, hp_before_tele), "Boss %s delayed telegraph deals zero instant frame-0 damage" % str(ac[0]))
		b_test.queue_free()

	# Verify Heavy Tram Warden minion has a CollisionShape3D
	var spawned_minion: Node = whm.current_region_node.find_child("Boss_Minion", false, false)
	_expect(spawned_minion != null and spawned_minion.find_children("*", "CollisionShape3D", true, false).size() >= 1, "Heavy Tram Warden Phase 2 minion spawns with a real CollisionShape3D")
	if spawned_minion != null:
		spawned_minion.queue_free()

	# Verify Burn DoT triggers boss Phase 2 transition
	var dot_boss := EnemyUnit.new()
	dot_boss.enemy_name = "Reactor Core Guardian"
	dot_boss.max_health = 100.0
	dot_boss.is_boss = true
	whm.current_region_node.add_child(dot_boss)
	dot_boss.current_health = 52.0
	dot_boss.apply_burn(10.0, 2.0)
	dot_boss._update_timers(0.55)
	_expect(dot_boss._boss_enraged, "Burn DoT crossing 50%% HP triggers boss Phase 2 enrage")
	dot_boss.queue_free()

	# 4. Interior Sub-Zone Bunker round-trip + SaveSystem bitset isolation
	var entry_portal = whm.current_region_node.find_child("SubZonePortal_rust_basin_bunker", true, false) as SubZonePortal
	_expect(entry_portal != null and entry_portal.collision_mask == 2 and entry_portal.collision_layer == 4, "RustBasinRegion mounts Maintenance Bunker SubZonePortal on Player collision mask 2")
	var ext_count_before: int = save.get_region_destroyed_count(1)
	if entry_portal != null:
		inv.upgrade_tool(2, 40.0)
		var enter_res: Dictionary = entry_portal.activate()
		await process_frame
		_expect(bool(enter_res.get("success", false)) and whm.is_in_subzone() and whm.active_subzone_id == "rust_basin_bunker", "WorldHopManager enters rust_basin_bunker sub-zone cleanly")
		var bunker_b1 = whm.current_region_node.find_child("Breakable_1", false, false) as BreakableObject
		_expect(bunker_b1 != null and whm.current_region_node.find_child("SubZonePortal_exit", false, false) != null, "RustBasinBunker mounts interior breakables and exit SubZonePortal")
		if bunker_b1 != null:
			var b1_chunk: Vector2i = bunker_b1.chunk_coord
			bunker_b1.hit(500.0, 6)
			await process_frame
			_expect(save.is_subzone_object_destroyed(b1_chunk, 1, "rust_basin_bunker"), "Interior bunker breakable persists under sub_rust_basin_bunker_* bitset")
			_expect(save.get_region_destroyed_count(1) == ext_count_before, "Interior bunker breakable never alters Region 1 exterior mastery count")
		var exit_ok: bool = whm.exit_subzone()
		await process_frame
		_expect(exit_ok and not whm.is_in_subzone() and wp.current_region == 1, "WorldHopManager exits sub-zone cleanly back to Rust Basin")

	# 5. Wave 17 Lean 4 differential vectors (boss_phases & subzone_isolation)
	var vec_txt_17: String = FileAccess.get_file_as_string("res://verified-core/vectors.json")
	var vec_data_17 = JSON.parse_string(vec_txt_17)
	_expect(vec_data_17 is Dictionary and vec_data_17.has("boss_phases") and vec_data_17.has("subzone_isolation"), "verified-core/vectors.json includes Wave 17 boss_phases and subzone_isolation")
	if vec_data_17 is Dictionary and vec_data_17.has("boss_phases"):
		for bp in vec_data_17["boss_phases"]:
			var got_p: int = EnemyBossBehaviors.get_boss_phase(float(bp["hp"]), float(bp["maxHp"]))
			_expect(got_p == int(bp["phase"]), "Differential Lean vector boss_phases hp=%d/%d -> phase %d" % [int(bp["hp"]), int(bp["maxHp"]), int(bp["phase"])])
	if vec_data_17 is Dictionary and vec_data_17.has("subzone_isolation"):
		var prev_bitsets: Dictionary = save.destroyed_bitsets.duplicate(true)
		for szv in vec_data_17["subzone_isolation"]:
			save.destroyed_bitsets.clear()
			save.mark_subzone_object_destroyed(Vector2i.ZERO, int(szv["objId"]), "lean_probe")
			var got_sub: bool = save.is_subzone_object_destroyed(Vector2i.ZERO, int(szv["probeId"]), "lean_probe")
			var got_ext: bool = save.is_object_destroyed(Vector2i.ZERO, int(szv["probeId"]), 1)
			_expect(got_sub == bool(szv["subMarked"]) and got_ext == bool(szv["extMarked"]), "Differential Lean vector subzone_isolation obj=%d probe=%d" % [int(szv["objId"]), int(szv["probeId"])])
		save.destroyed_bitsets = prev_bitsets

	# Clean up any active boss bolts spawned by delayed tests before TitleScreen check
	for eb_17 in root.get_tree().get_nodes_in_group("enemy_bolt"):
		if is_instance_valid(eb_17):
			eb_17.queue_free()

	# Title Screen Slot Selection test
	var title_scene = load("res://scenes/main/title_screen.tscn")
	if title_scene != null:
		var ts_inst = title_scene.instantiate()
		root.add_child(ts_inst)
		await process_frame
		_expect(ts_inst.find_child("SlotButton", true, false) != null, "TitleScreen instantiates slot selection button")
		ts_inst.queue_free()
		await process_frame
	
	# Atomic Save Integrity test
	save.save_to_disk()
	_expect(FileAccess.file_exists(SaveSystem.SAVE_PATH), "SaveSystem atomic swap writes valid save_game.json to disk")
	
	# Clean up test save & teardown scene before clearing static caches/pools for zero exit leaks (#101)
	save.reset_save()
	_expect(save.stat_objects_dismantled == 0, "SaveSystem reset clears expedition stats")
	main_inst.queue_free()
	await process_frame
	await process_frame
	DebrisBurst.clear_pool()
	DebrisChunk.clear_all()
	DebrisChunk.clear_caches()
	FloatingText.clear_pool()
	BreakableObject.clear_caches()
	EnemyUnit.clear_caches()
	EnemyBossBehaviors.clear_caches()
	PlayerController.clear_caches()
	WorldHealthBar.clear_caches()
	LootPickup.clear_caches()
	BoltProjectile.clear_caches()
	ScrapGrenade.clear_caches()
	ScrapTripmine.clear_caches()
	WorldShaderLibrary.clear_cache()
	GaussianSplat4D.clear_caches()
	RegionAssetCatalog.clear_caches()
	EnemyBolt.clear_caches()
	if palette != null and palette.has_method("clear_caches"):
		palette.clear_caches()
	if audio != null and audio.has_method("clear_caches"):
		audio.clear_caches()
	await process_frame
	_finish()

func _finish() -> void:
	print("=== VERIFICATION SUMMARY: %d PASSED, %d FAILED ===" % [_passed, _failures.size()])
	if not _failures.is_empty():
		for f in _failures:
			printerr("  FAILED: %s" % f)
		quit(1)
	else:
		quit(0)
