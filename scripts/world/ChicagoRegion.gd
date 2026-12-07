extends RegionBuilder

func _ready() -> void:
	setup_post_processing()
	
	# Chicago Night Riverwalk & Blue Hour atmosphere (inspired by assets/reference/chicago)
	set_region_atmosphere(
		Color(0.024, 0.031, 0.055),  # sky_top - deep night navy
		Color(0.067, 0.082, 0.125),  # horizon - luminous night haze
		Color(0.045, 0.062, 0.105),  # fog_color - cool riverfront night mist
		0.0038
	)
	
	# Millennium Park plaza - dark granite concrete with warm streetlights (covers full z in [-40, +40] perimeter)
	add_floor(Vector3(120, 1, 80), Vector3(0, -0.5, 0.0), Color(0.32, 0.34, 0.37))
	# North riverfront skyline embankment beyond Chicago River
	add_floor(Vector3(140, 1, 36), Vector3(0, -0.5, -74.0), Color(0.22, 0.24, 0.28))
	add_chicago_riverwalk(-46.0)
	
	# Perimeter walls - low concrete curbs
	add_perimeter_walls(40.0, 40.0, 0.0, Color(0.353, 0.373, 0.392), 0.6)
	
	# Central promenade path
	add_road_strip(Vector3(0, 0, -10.0), Vector2(8.0, 50.0), Color(0.353, 0.373, 0.392))
	
	# Streetlights along promenade (warm amber; only central hero pair emits dynamic OmniLight3D for GLES3 budget)
	for z in range(-20, 25, 10):
		var hero_light: bool = (z == 0)
		add_streetlamp(Vector3(-6.0, 0, z), Color(0.961, 0.659, 0.220), hero_light)
		add_streetlamp(Vector3(6.0, 0, z), Color(0.961, 0.659, 0.220), hero_light)
	
	# === MILLENNIUM PARK LANDMARKS ===
	
	# Cloud Gate (The Bean) - CENTERPIECE
	add_cloud_gate(Vector3(0, 0, 5.0), 0.0, 1.0)
	add_gaussian_anomaly(Vector3(0.0, 1.5, 5.0), 80, 2.2, Palette.ACCENT)
	
	# Willis Tower (Sears Tower) - distant skyline, twin antennas visible
	add_willis_tower(Vector3(35.0, 0, -40.0), 0.0, 0.8)
	
	# Trump Tower - dark blue glass, flat roof
	add_trump_tower(Vector3(-30.0, 0, -35.0), 0.0, 0.8)
	
	# Aon Center - rectangular glass-steel
	add_aon_center(Vector3(25.0, 0, -30.0), 0.0, 0.8)
	
	# John Hancock Center (875 N Michigan) - X-bracing, twin top windows
	add_john_hancock(Vector3(-25.0, 0, -38.0), 0.0, 0.8)
	
	# Carbide & Carbon Building - Art Deco, gold crown
	add_carbide_carbon(Vector3(15.0, 0, -20.0), 0.0, 0.8)
	
	# Crain Communications Building - slanted roof, blue accent
	add_crain_communications(Vector3(-18.0, 0, -15.0), 0.0, 0.8)
	
	# Smurfit-Stone Building - angular crown, gold edge lighting
	add_smurfit_stone(Vector3(22.0, 0, -25.0), 0.0, 0.8)
	
	# St. Regis Chicago - east Riverwalk focal tower with signature cobalt-blue crown
	add_st_regis(Vector3(24.0, 0, -58.0), 0.0, 0.85)
	
	# Extended Chicago Skyline & District Landmarks (v2.6–v3.1 Riverwalk Framing)
	add_landmark("chicago_marina_city", Vector3(-38.0, 0, -18.0), 15.0, 0.45)
	add_landmark("chicago_aqua_tower", Vector3(38.0, 0, -16.0), -15.0, 0.45)
	add_landmark("chicago_tribune_tower", Vector3(-34.0, 0, -58.0), 0.0, 0.48)
	add_landmark("chicago_wrigley_building", Vector3(-16.0, 0, -58.0), 0.0, 0.55)
	add_landmark("chicago_two_prudential", Vector3(42.0, 0, -32.0), -30.0, 0.45)
	add_landmark("chicago_one_prudential", Vector3(44.0, 0, -22.0), -20.0, 0.45)
	add_landmark("chicago_merchandise_mart", Vector3(-44.0, 0, -58.0), 0.0, 0.5)
	add_landmark("chicago_michigan_ave_bridge", Vector3(0.0, 0, -46.0), 0.0, 0.62)
	add_landmark("chicago_wrigley_field", Vector3(44.0, 0, 18.0), -90.0, 0.45)
	add_landmark("chicago_union_station", Vector3(-32.0, 0, 42.0), 180.0, 0.5)
	# CC0 Loop Street-Level Commercial Storefronts & Mid-Rises
	add_landmark("commercial_shop_b", Vector3(-28.0, 0, 26.0), 90.0, 3.0)
	add_landmark("commercial_cafe_d", Vector3(28.0, 0, 26.0), -90.0, 3.0)
	add_landmark("commercial_tower_a", Vector3(-32.0, 0, -10.0), 90.0, 3.6)
	add_landmark("commercial_tower_a", Vector3(32.0, 0, -10.0), -90.0, 3.6)
	# CC0 Nature Kit Stylized Millennium Park Autumn & Oak Trees
	add_landmark("nature_tree_autumn", Vector3(-14.0, 0, 10.0), 15.0, 2.6)
	add_landmark("nature_tree_autumn", Vector3(14.0, 0, 10.0), -25.0, 2.6)
	add_landmark("nature_tree_autumn", Vector3(-16.0, 0, -8.0), 45.0, 2.8)
	add_landmark("nature_tree_autumn", Vector3(16.0, 0, -8.0), -40.0, 2.8)
	add_landmark("nature_tree_oak", Vector3(-22.0, 0, 18.0), 0.0, 2.5)
	add_landmark("nature_tree_park", Vector3(22.0, 0, 18.0), 90.0, 2.5)
	add_landmark("nature_bush_coastal", Vector3(-9.0, 0, 14.0), 0.0, 2.0)
	add_landmark("nature_bush_coastal", Vector3(9.0, 0, 14.0), 45.0, 2.0)
	
	# Autumn trees lining the park (batched via WorldBatcher to cut GLES3 draw calls)
	var orange_foliage: Array[Vector3] = []
	var gold_foliage: Array[Vector3] = []
	var crimson_foliage: Array[Vector3] = []
	var bright_orange_foliage: Array[Vector3] = []
	for x in range(-35, 40, 10):
		orange_foliage.append(Vector3(float(x), 0.9, -30.0))
		gold_foliage.append(Vector3(float(x), 0.9, 40.0))
	for z in range(-35, 45, 10):
		crimson_foliage.append(Vector3(-40.0, 0.75, float(z)))
		bright_orange_foliage.append(Vector3(40.0, 0.75, float(z)))
	WorldBatcher.spawn_sphere_multimesh(self, 1.2, Color(0.769, 0.353, 0.102), orange_foliage, 115.0, "AutumnFoliageNorth")
	WorldBatcher.spawn_sphere_multimesh(self, 1.2, Color(0.831, 0.627, 0.165), gold_foliage, 115.0, "AutumnFoliageSouth")
	WorldBatcher.spawn_sphere_multimesh(self, 1.0, Color(0.627, 0.165, 0.102), crimson_foliage, 115.0, "AutumnFoliageWest")
	WorldBatcher.spawn_sphere_multimesh(self, 1.0, Color(0.878, 0.471, 0.102), bright_orange_foliage, 115.0, "AutumnFoliageEast")
	
	# New Stone Props - Chicago Stones
	# Basalt columns (modern architectural elements)
	add_landmark("stone_basalt_column_m", Vector3(-28.0, 0, -30.0), 0.0, 1.0)
	add_landmark("stone_basalt_column_m", Vector3(28.0, 0, -30.0), 0.0, 1.0)
	add_landmark("stone_basalt_column_s", Vector3(-32.0, 0, 20.0), 0.0, 0.6)
	add_landmark("stone_basalt_column_s", Vector3(32.0, 0, 20.0), 0.0, 0.6)
	
	# Limestone blocks (architectural accents)
	add_landmark("stone_limestone_block_m", Vector3(-20.0, 0, -20.0), 0.0, 1.0)
	add_landmark("stone_limestone_block_m", Vector3(20.0, 0, -20.0), 0.0, 1.0)
	
	# Granite boulders (park accents)
	add_landmark("stone_granite_boulder_m", Vector3(-30.0, 0, -10.0), 45.0, 1.2)
	add_landmark("stone_granite_boulder_m", Vector3(30.0, 0, -10.0), -45.0, 1.2)
	add_landmark("stone_granite_boulder_s", Vector3(-35.0, 0, 15.0), 0.0, 0.8)
	add_landmark("stone_granite_boulder_s", Vector3(35.0, 0, 15.0), 0.0, 0.8)
	
	# Sandstone slabs (plaza accents)
	add_landmark("stone_sandstone_slab_m", Vector3(-15.0, 0, 30.0), 0.0, 1.0)
	add_landmark("stone_sandstone_slab_m", Vector3(15.0, 0, 30.0), 0.0, 1.0)
	
	# Stepping stones (pathway through plaza)
	for i in range(5):
		add_landmark("stone_stepping", Vector3(-25.0 + i * 10.0, 0, 28.0), 0.0, 0.4)
	
	# Dry stone wall segments (perimeter)
	for i in range(3):
		add_landmark("stone_dry_wall", Vector3(-38.0, 0, -30.0 + i * 5.0), 90.0, 1.0)
		add_landmark("stone_dry_wall", Vector3(38.0, 0, -30.0 + i * 5.0), 90.0, 1.0)
	
	# Cairn trail markers
	add_landmark("stone_cairn", Vector3(-25.0, 0, -25.0), 0.0, 1.0)
	add_landmark("stone_cairn", Vector3(25.0, 0, -25.0), 0.0, 1.0)
	
	# Stone benches (seating areas)
	add_landmark("stone_bench", Vector3(-18.0, 0, 20.0), 0.0, 1.0)
	add_landmark("stone_bench", Vector3(18.0, 0, 20.0), 0.0, 1.0)
	
	# Millstone (sculpture feature)
	add_landmark("stone_millstone", Vector3(0.0, 0, -25.0), 0.0, 0.8)
	
	# Foundation ruin (ruined architectural remnant)
	add_landmark("stone_foundation_ruin", Vector3(-22.0, 0, -35.0), 0.0, 1.0)
	add_landmark("stone_foundation_ruin", Vector3(22.0, 0, -35.0), 0.0, 1.0)

	# Rolling hills (park terrain - gentle slopes around Millennium Park)
	add_landmark("terrain_rolling_hill_m", Vector3(-35.0, 0, -40.0), 0.0, 1.5)
	add_landmark("terrain_rolling_hill_m", Vector3(35.0, 0, -40.0), 0.0, 1.5)
	add_landmark("terrain_rolling_hill_s", Vector3(-42.0, 0, 30.0), 0.0, 1.0)
	add_landmark("terrain_rolling_hill_s", Vector3(42.0, 0, 30.0), 0.0, 1.0)

	# Hills chain (park ridges)
	add_landmark("terrain_rolling_hills_chain_m", Vector3(0, 0, -45.0), 90.0, 1.5)

	# Glacial moraines (foundation ruins - Chicago was built on glacial terrain)
	add_landmark("terrain_glacial_moraine_m", Vector3(-38.0, 0, -38.0), 0.0, 1.5)
	add_landmark("terrain_glacial_moraine_m", Vector3(38.0, 0, -38.0), 0.0, 1.5)

	# Mesas (building foundations - flat-topped remnants) & Lakefront Townhomes
	add_landmark("terrain_mesa_m", Vector3(-30.0, 0, 38.0), 0.0, 1.2)
	add_landmark("terrain_mesa_m", Vector3(30.0, 0, 38.0), 0.0, 1.2)
	add_landmark("suburban_house_c", Vector3(-26.0, 0, 30.0), 90.0, 2.8)
	add_landmark("suburban_house_d", Vector3(26.0, 0, 30.0), -90.0, 2.8)
	add_landmark("road_boulevard_lamp", Vector3(-5.0, 0, 19.0), 90.0, 2.4)
	add_landmark("road_boulevard_lamp", Vector3(5.0, 0, 19.0), -90.0, 2.4)
	add_landmark("road_overpass", Vector3(0.0, 0, 35.0), 0.0, 3.2)
	# CC0 Lake Michigan Waterfront Sailboats & Freighter Silhouette (gentle lake swell)
	WorldPropAnimator.attach(add_landmark("boat_sailboat", Vector3(-42.0, -0.6, 12.0), 40.0, 2.6), WorldPropAnimator.Mode.WAVE_BOB, 0.95, 0.16)
	WorldPropAnimator.attach(add_landmark("boat_sailboat", Vector3(42.0, -0.6, 8.0), -50.0, 2.6), WorldPropAnimator.Mode.WAVE_BOB, 1.05, 0.16)
	WorldPropAnimator.attach(add_landmark("boat_tugboat", Vector3(44.0, -0.6, -18.0), -120.0, 2.4), WorldPropAnimator.Mode.WAVE_BOB, 0.8, 0.14)

	# Streetlights around perimeter (emissive halo poles to stay within GLES3 8-light limit)
	for x in [-38.0, 38.0]:
		for z in [-35.0, 0.0, 35.0]:
			add_streetlamp(Vector3(x, 0, z), Color(0.961, 0.659, 0.220), false)
	
	# Salvage Workbench - "Millennium Forge"
	add_crafting_bench(Vector3(8.0, 0, 15.0), "Millennium Forge")
	add_regional_npc(Vector3(11.0, 0, 14.5), "archivist_mara", "Mara Chen", "Loop Archivist", 4, "side_chicago_skyline", "Catalog the skyline landmarks around Cloud Gate and trade for cells.", Palette.ACCENT, "electronic_board", 3, "overcharge", 1)
	add_survivor_camp(Vector3(13.8, 0, 16.8), -40.0)
	
	# Regional Link Tower - "Cloud Gate Relay"
	add_link_tower(Vector3(-10.0, 0, 20.0), 4, "Cloud Gate Relay")
	
	# Return transport to Region 2 (Santa Monica Coast / Drowned Sector) - "Lake Shore Tram"
	add_transport_hub(Vector3(0, 0, 25.0), 2, "Lake Shore Tram -> Santa Monica Coast", Palette.INFO)
	add_landmark("tram_chicago_l", Vector3(-7.0, 0, 27.5), 90.0, 1.9)
	add_landmark("tram_chicago_l", Vector3(7.0, 0, 27.5), -90.0, 1.9)
	
	# Transport to Region 3 (Crater Colony) - "Skyway Shuttle"
	add_transport_hub(Vector3(0, 0, -30.0), 3, "Skyway Shuttle -> Crater Colony", Palette.PRIMARY)
	
	# Final Off-World Extraction Carrier (Region 5)
	add_transport_hub(Vector3(14.0, 0, -24.0), 5, "Orbital Extraction Carrier [EXTRACTION]", Palette.WARNING)
	
	# === TIER 1-2 BREAKABLES (Park fixtures) ===
	
	# Park benches (Tier 1 - Fragile)
	add_breakable(1, "crate_small", Vector3(-5.0, 0, 8.0), 1, 25.0, "scrap_wood", 1, 2, Vector3(1.5, 0.5, 0.8), 1.2)
	add_breakable(2, "crate_small", Vector3(5.0, 0, 8.0), 1, 25.0, "scrap_wood", 1, 2, Vector3(1.5, 0.5, 0.8), 1.2)
	add_breakable(3, "crate_small", Vector3(-12.0, 0, -5.0), 1, 25.0, "scrap_wood", 1, 2, Vector3(1.5, 0.5, 0.8), 1.2)
	add_breakable(4, "crate_small", Vector3(12.0, 0, -5.0), 1, 25.0, "scrap_wood", 1, 2, Vector3(1.5, 0.5, 0.8), 1.2)
	
	# Trash receptacles (Tier 1)
	add_breakable(5, "crate_small", Vector3(-8.0, 0, 12.0), 1, 30.0, "scrap_metal", 2, 3, Vector3(0.8, 1.2, 0.8), 1.0)
	add_breakable(6, "crate_small", Vector3(8.0, 0, 12.0), 1, 30.0, "scrap_metal", 2, 3, Vector3(0.8, 1.2, 0.8), 1.0)
	
	# === TIER 2-3 BREAKABLES (Park structures) ===
	
	# Light poles (Tier 2 - Soft Metal)
	add_breakable(7, "cone_hazard", Vector3(-15.0, 0, -10.0), 2, 55.0, "scrap_metal", 2, 3, Vector3(0.5, 4.0, 0.5), 1.5, "", 0, true)
	add_breakable(8, "cone_hazard", Vector3(15.0, 0, -10.0), 2, 55.0, "scrap_metal", 2, 3, Vector3(0.5, 4.0, 0.5), 1.5, "", 0, true)
	
	# Information kiosks (Tier 2)
	add_breakable(9, "crate_large", Vector3(-20.0, 0, 5.0), 2, 65.0, "scrap_metal", 3, 4, Vector3(1.2, 2.0, 0.8), 1.3)
	add_breakable(10, "crate_large", Vector3(20.0, 0, 5.0), 2, 65.0, "scrap_metal", 3, 4, Vector3(1.2, 2.0, 0.8), 1.3)
	
	# === TIER 3-4 BREAKABLES (Sculptures & monuments) ===
	
	# Decorative sculptures (Tier 3 - Heavy Wood & Stone; offset from LinkTower at (-10, 20))
	add_breakable(11, "chimney", Vector3(-14.0, 0, 20.0), 3, 100.0, "stone_chunk", 3, 5, Vector3(1.5, 2.5, 1.5), 1.6, "brick_fragment", 2)
	add_breakable(12, "chimney", Vector3(10.0, 0, 20.0), 3, 100.0, "stone_chunk", 3, 5, Vector3(1.5, 2.5, 1.5), 1.6, "brick_fragment", 2)
	
	# Fountain elements (Tier 3)
	add_breakable(13, "tank", Vector3(0, 0, -15.0), 3, 120.0, "scrap_metal", 4, 6, Vector3(2.0, 1.5, 2.0), 1.4)
	
	# === TIER 4-5 BREAKABLES (Architectural elements) ===
	
	# Ornamental gates (Tier 4 - Structural Steel)
	add_breakable(14, "fence", Vector3(-18.0, 0, -25.0), 4, 140.0, "copper_wire", 3, 5, Vector3(2.5, 2.0, 0.5), 1.5)
	add_breakable(15, "fence", Vector3(18.0, 0, -25.0), 4, 140.0, "copper_wire", 3, 5, Vector3(2.5, 2.0, 0.5), 1.5)
	
	# Subway entrance structures (Tier 4)
	add_breakable(16, "tank", Vector3(-12.0, 0, 30.0), 4, 160.0, "copper_wire", 4, 5, Vector3(2.0, 2.5, 2.0), 1.5, "induction_motor", 1)
	add_breakable(17, "tank", Vector3(12.0, 0, 30.0), 4, 160.0, "copper_wire", 4, 5, Vector3(2.0, 2.5, 2.0), 1.5, "induction_motor", 1)
	
	# === TIER 5-6 BREAKABLES (Major landmarks - offset from static landmarks & bosses) ===
	
	# Cloud Gate (The Bean) - Tier 6 EXOTIC_ALLOYS - THE ULTIMATE PRIZE
	add_breakable_cloud_gate(18, Vector3(-6.5, 0, 1.5), 0.0, 1.0)
	
	# Willis Tower base section - Tier 6 EXOTIC_ALLOYS (inside perimeter bounds)
	add_breakable_willis_tower(19, Vector3(31.0, 0, -32.0), 0.0, 0.8)
	
	# Carbide & Carbon crown - Tier 5 REINFORCED_COMPOSITE
	add_breakable_carbon_carbon(20, Vector3(19.0, 0, -16.0), 0.0, 0.8)
	
	# === REGENERATING SCRAP PILES ===
	add_scrap_pile(Vector3(-6.0, 0, 10.0), "scrap_wood")
	add_scrap_pile(Vector3(6.0, 0, 10.0), "scrap_metal")
	add_scrap_pile(Vector3(-8.0, 0, -20.0), "scrap_wood")
	add_scrap_pile(Vector3(8.0, 0, -20.0), "scrap_metal")
	
	# === MEDKITS ===
	add_medkit(Vector3(-10.0, 0, 15.0))
	add_medkit(Vector3(10.0, 0, 15.0))
	add_medkit(Vector3(0.0, 0, -20.0))
	add_medkit(Vector3(0.0, 0, 22.0))
	
	# === POINTS OF INTEREST & LANDMARK ZONES ===
	add_poi("chi_millennium_park", Vector3(-5.0, 0, 12.0), "Millennium Park Cache", "superconductor", 2)
	add_poi("chi_bean_undercroft", Vector3(0.0, 0, 1.0), "Bean Undercroft Vault", "fusion_cell", 1)
	add_poi("chi_crown_jewels", Vector3(11.5, 0, -17.5), "Carbide Crown Jewels", "ceramic_turbine", 2)
	add_poi("chi_antenna_array", Vector3(28.0, 0, -35.0), "Willis Antenna Array", "superconductor", 3)
	add_landmark_zone("lm_chi_cloud_gate", Vector3(0.0, 0, 8.5), "Cloud Gate (The Bean)", "superconductor", 2)
	add_landmark_zone("lm_chi_willis_plaza", Vector3(26.0, 0, -28.0), "Willis Tower Plaza", "fusion_cell", 1)
	add_landmark_zone("lm_chi_riverwalk", Vector3(0.0, 0, -34.0), "Michigan Ave Riverwalk", "overcharge", 1)
	
	# === ENEMIES ===
	
	# Tier 1-2: Park security drones
	add_enemy("Park Sentry", Vector3(-8.0, 0.2, 5.0), 80.0, 3.0, 8.0, Palette.DANGER, "scrap_metal", 3)
	add_enemy("Park Sentry B", Vector3(8.0, 0.2, 5.0), 80.0, 3.0, 8.0, Palette.DANGER, "scrap_metal", 3)
	add_enemy("Maintenance Bot", Vector3(-12.0, 0.2, -5.0), 95.0, 2.8, 10.0, Palette.WARNING, "scrap_metal", 3, "", 0, false, false)
	
	# Tier 3-4: Architectural guardians
	add_enemy("Facade Guardian", Vector3(-15.0, 0.2, 18.0), 140.0, 3.2, 14.0, Palette.DANGER, "copper_wire", 3)
	add_enemy("Facade Guardian B", Vector3(15.0, 0.2, 18.0), 140.0, 3.2, 14.0, Palette.DANGER, "copper_wire", 3)
	add_enemy("Ornament Sentinel", Vector3(0.0, 0.2, -12.0), 160.0, 3.0, 15.0, Palette.WARNING, "copper_wire", 3, "", 0, false, true)
	
	# Tier 5-6: Landmark bosses (clear of landmark colliders & inside walls)
	add_enemy("Bean Warden", Vector3(6.5, 0.2, 2.0), 300.0, 2.5, 22.0, Palette.PRIMARY, "superconductor", 4, "fusion_cell", 1, true)
	add_enemy("Skyway Warden", Vector3(24.0, 0.2, -33.0), 320.0, 2.2, 24.0, Palette.WARNING, "superconductor", 4, "fusion_cell", 1, true)
	
	# === ATMOSPHERE PARTICLES ===
	# Cool blue ambient particles for blue hour
	add_ambient_particles(Color(0.059, 0.153, 0.322), 0.6)
	
	# Warm golden particles near Bean
	add_ambient_particles(Color(0.961, 0.824, 0.275), 0.4)
	
	# Autumn leaf particles
	add_ambient_particles(Color(0.769, 0.353, 0.102), 0.3)
	
	# Zone sign
	add_zone_sign(Vector3(0, 0, 28.0), "MILLENNIUM PARK - CLOUD GATE DISTRICT", Palette.ACCENT)
	
	# Concrete bollards and jersey barriers
	for x in [-35.0, 35.0]:
		add_jersey_barrier(Vector3(x, 0, 15.0), 90.0)
		add_jersey_barrier(Vector3(x, 0, -25.0), 90.0)
	
	# Crystal clusters near Bean (blue hour reflections)
	add_crystal_cluster(Vector3(-8.0, 0, 5.0), Color(0.102, 0.353, 0.541))
	add_crystal_cluster(Vector3(8.0, 0, 5.0), Color(0.102, 0.353, 0.541))

	# Rolling hills breakables (inside perimeter bounds x∈[-38,38], z∈[-38,38])
	add_breakable(21, "terrain_rolling_hill_m", Vector3(-32.0, 0, -35.0), 2, 80.0, "scrap_rock", 2, 3, Vector3(2.0, 1.5, 2.0), 1.3)
	add_breakable(22, "terrain_rolling_hill_s", Vector3(35.0, 0, 28.0), 1, 40.0, "scrap_rock", 1, 2, Vector3(1.2, 1.0, 1.2), 1.1)

	# Hills chain breakable
	add_breakable(23, "terrain_rolling_hills_chain_m", Vector3(0, 0, -35.0), 3, 150.0, "scrap_rock", 3, 5, Vector3(4.0, 2.0, 4.0), 1.5)

	# Glacial moraine breakables
	add_breakable(24, "terrain_glacial_moraine_m", Vector3(-36.0, 0, -36.0), 3, 120.0, "scrap_rock", 3, 4, Vector3(2.5, 2.0, 2.5), 1.4, "brick_fragment", 2)
	add_breakable(25, "terrain_glacial_moraine_m", Vector3(36.0, 0, -36.0), 3, 120.0, "scrap_rock", 3, 4, Vector3(2.5, 2.0, 2.5), 1.4, "brick_fragment", 2)

	# Mesa breakables
	add_breakable(26, "terrain_mesa_m", Vector3(-28.0, 0, 36.0), 4, 160.0, "scrap_concrete", 4, 6, Vector3(3.0, 2.0, 3.0), 1.5, "industrial_nails", 2)
	add_breakable(27, "terrain_mesa_m", Vector3(28.0, 0, 36.0), 4, 160.0, "scrap_concrete", 4, 6, Vector3(3.0, 2.0, 3.0), 1.5, "industrial_nails", 2)

	# Sub-sector signs
	add_zone_sign(Vector3(-20.0, 0, -30.0), "GRANT PARK", Palette.SECONDARY)
	add_zone_sign(Vector3(20.0, 0, -30.0), "LOOP DISTRICT", Palette.SECONDARY)
	add_zone_sign(Vector3(-35.0, 0, 35.0), "MICHIGAN AVE", Palette.ACCENT)
	add_zone_sign(Vector3(35.0, 0, 35.0), "LAKE SHORE DR", Palette.ACCENT)

	# Loop Transit Checkpoint sub-zone (Tier 4-5 salvage & Loop Enforcer)
	add_breakable(28, "crate_large", Vector3(23.0, 0, -23.0), 5, 220.0, "electronic_board", 3, 5, Vector3(1.5, 1.5, 1.5), 1.35, "superconductor", 1)
	add_breakable(29, "urban_barrier_damaged", Vector3(20.0, 0, -21.0), 4, 150.0, "scrap_metal", 4, 6, Vector3(2.2, 1.3, 0.9), 1.2)
	add_breakable(31, "vehicle_ambulance", Vector3(-14.0, 0, 14.0), 4, 180.0, "electronic_board", 3, 5, Vector3(2.2, 2.0, 4.4), 1.35, "superconductor", 1)
	add_breakable(32, "vehicle_firetruck", Vector3(16.0, 0, -10.0), 5, 240.0, "titanium_plate", 4, 6, Vector3(2.5, 2.4, 5.2), 1.35, "hydraulic_pump", 2)
	add_landmark("urban_traffic_light", Vector3(-6.2, 0, 16.0), 0.0, 1.5)
	add_landmark("urban_traffic_light", Vector3(6.2, 0, -16.0), 180.0, 1.5)
	add_landmark("urban_bench", Vector3(-7.5, 0, 2.0), 90.0, 1.4)
	add_landmark("urban_bench", Vector3(7.5, 0, 2.0), -90.0, 1.4)
	add_explosive_barrel(30, Vector3(24.5, 0, -20.5))
	add_medkit(Vector3(21.5, 0, -25.0))
	add_enemy("Loop Enforcer", Vector3(24.0, 0.2, -26.0), 220.0, 3.8, 20.0, Palette.WARNING, "superconductor", 2)
	WorldBatcher.apply_distance_lod(self, 95.0, 160.0)
