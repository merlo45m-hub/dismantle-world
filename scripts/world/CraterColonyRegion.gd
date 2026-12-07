extends RegionBuilder

func _ready() -> void:
	setup_post_processing()
	
	# Dark lunar regolith terrain + colony containment perimeter
	add_floor(Vector3(74, 1, 74), Vector3(0, -0.5, 0), Palette.SURFACE_RAISED)
	add_perimeter_walls(26.0, 26.0, -3.0, Palette.BORDER, 1.8)
	add_road_strip(Vector3(0, 0, -5.0), Vector2(4.4, 36.0), Palette.SURFACE_RAISED)
	add_streetlamp(Vector3(-3.4, 0, 2.5), Palette.INFO)
	add_streetlamp(Vector3(3.4, 0, 2.5), Palette.INFO)
	add_streetlamp(Vector3(-3.4, 0, -11.0), Palette.INFO)
	add_streetlamp(Vector3(3.4, 0, -11.0), Palette.INFO)
	
	# Derelict exo-habitat reactor complexes
	add_landmark("reactor", Vector3(-22, 0, -18), 45.0, 3.6)
	add_landmark("reactor", Vector3(22, 0, -18), -45.0, 3.6)
	add_landmark("tower", Vector3(-24, 0, 14), 15.0, 3.4)
	add_landmark("tower", Vector3(24, 0, 14), -15.0, 3.4)
	
	# Salvage Workbench near landing pad
	add_crafting_bench(Vector3(5.5, 0, 9.0), "Colony Forge Bench")
	add_regional_npc(Vector3(8.5, 0, 8.5), "cmdr_kane", "Commander Kane", "Colony Commander", 3, "side_crater_cores", "Secure reactor cores and I can supply grenades for the push to Chicago.", Palette.INFO, "titanium_plate", 3, "scrap_grenade", 2)
	add_survivor_camp(Vector3(11.0, 0, 10.6), -35.0)
	
	# Regional Link Tower
	add_link_tower(Vector3(-12.5, 0, 5.5), 3, "Colony Comms Tower")
	
	# Return Submersible -> Region 2 (Drowned Sector)
	add_transport_hub(Vector3(-8.5, 0, 13.0), 2, "Return Submersible -> Drowned Sector", Palette.INFO)
	
	# Skyway Shuttle -> Region 4 (Chicago Windy City)
	add_transport_hub(Vector3(0, 0, -21.0), 4, "Skyway Shuttle -> Chicago (Windy City)", Palette.PRIMARY)
	
	# Tier 5 Breakables: Heavy Turbines, Struts & Conduits (superconductor, titanium_plate, hydraulic_pump)
	add_breakable(1, "engine_block", Vector3(-6.0, 0, 2.5), 5, 220.0, "superconductor", 2, 3, Vector3(2.0, 1.6, 2.0), 1.5)
	add_breakable(2, "conveyor", Vector3(6.0, 0, 2.5), 5, 220.0, "superconductor", 2, 3, Vector3(1.8, 1.3, 1.8), 1.4)
	add_breakable(3, "fence", Vector3(-10.0, 0, -3.5), 5, 210.0, "titanium_plate", 5, 7, Vector3(2.2, 1.3, 0.6), 1.4, "", 0, true)
	add_breakable(4, "fence", Vector3(10.0, 0, -3.5), 5, 210.0, "hydraulic_pump", 3, 4, Vector3(2.2, 1.3, 0.6), 1.4)
	add_breakable(5, "tank", Vector3(0.0, 0, -4.5), 5, 240.0, "superconductor", 3, 4, Vector3(2.0, 2.8, 2.0), 1.4)
	
	# Tier 6 Breakables: Reactor Shielding Cores (superconductor + fusion_cell)
	add_breakable(6, "reactor", Vector3(-11.0, 0, -13.5), 6, 360.0, "superconductor", 4, 5, Vector3(3.4, 3.4, 3.4), 1.5, "fusion_cell", 1)
	add_breakable(7, "reactor", Vector3(11.0, 0, -13.5), 6, 360.0, "superconductor", 4, 5, Vector3(3.4, 3.4, 3.4), 1.5, "fusion_cell", 1)
	add_poi("crater_bunker", Vector3(16.5, 0, -7.5), "Orbital Supply Pod", "alloy_shard", 3)
	add_breakable(8, "chimney", Vector3(-5.0, 0, -16.0), 6, 320.0, "superconductor", 3, 5, Vector3(1.6, 3.2, 1.6), 1.7)
	add_breakable(9, "chimney", Vector3(5.0, 0, -16.0), 6, 320.0, "superconductor", 3, 5, Vector3(1.6, 3.2, 1.6), 1.7)
	
	# Rogue Colony Security Bots
	add_enemy("Colony Security Bot", Vector3(-8.0, 0.2, -8.0), 210.0, 3.8, 20.0, Palette.DANGER, "superconductor", 3)
	add_enemy("Colony Security Bot B", Vector3(8.0, 0.2, -8.0), 210.0, 3.8, 20.0, Palette.DANGER, "superconductor", 3)
	add_enemy("Reactor Core Guardian", Vector3(0.0, 0.2, -15.5), 340.0, 3.4, 24.0, Palette.WARNING, "superconductor", 4, "fusion_cell", 1, true)
	
	# Regional Medkits & Ion Spark Atmosphere
	add_medkit(Vector3(-9.5, 0, -1.0))
	add_medkit(Vector3(9.5, 0, -1.0))
	add_ambient_particles(Palette.INFO, 1.1)
	add_gaussian_anomaly(Vector3(0.0, 1.4, -15.5), 80, 2.0, Palette.INFO)
	
	# East Reactor Bunker (gated by Tier 5 Security Barrier)
	add_breakable(10, "barrier_hazard", Vector3(15.5, 0, -3.5), 5, 220.0, "titanium_plate", 4, 6, Vector3(2.2, 1.3, 0.6), 1.4)
	add_breakable(11, "conveyor", Vector3(19.5, 0, -6.0), 5, 230.0, "superconductor", 3, 5, Vector3(1.8, 1.3, 1.8), 1.4)
	add_breakable(12, "reactor", Vector3(20.5, 0, 0.0), 6, 340.0, "superconductor", 4, 6, Vector3(3.0, 3.0, 3.0), 1.2, "fusion_cell", 1)
	add_explosive_barrel(13, Vector3(0.0, 0, -9.0))
	add_medkit(Vector3(18.5, 0, 3.0))
	add_enemy("Reactor Drone", Vector3(18.5, 0.2, -3.5), 230.0, 3.9, 22.0, Palette.DANGER, "superconductor", 3)
	add_enemy("Orbital Turret", Vector3(-14.5, 0.2, -8.5), 160.0, 1.8, 16.0, Palette.DANGER, "alloy_shard", 2, "", 0, false, true)
	add_enemy("Volatile Sapper", Vector3(6.0, 0.2, -5.5), 65.0, 3.8, 24.0, Palette.PRIMARY, "alloy_shard", 2, "", 0, false, false, true)
	add_scrap_pile(Vector3(-4.5, 0, 5.5), "scrap_metal")
	add_scrap_pile(Vector3(4.5, 0, 5.5), "scrap_wood")
	set_region_atmosphere(Color(0.05, 0.06, 0.15), Color(0.22, 0.16, 0.38), Color(0.12, 0.14, 0.26), 0.0042)
	add_landmark("industrial_silo_h", Vector3(-25.0, 0, -2.0), 45.0, 3.5)
	add_landmark("industrial_refinery_c", Vector3(25.0, 0, -2.0), -45.0, 3.4)
	# CC0 Space Kit Exo-Habitat Landmarks (Geodesic Domes, Hangar, Spacecraft & Speeder)
	add_landmark("space_dome_glass", Vector3(-16.0, 0, 14.0), 0.0, 3.2)
	add_landmark("space_dome_glass", Vector3(16.0, 0, 14.0), 180.0, 3.2)
	add_landmark("space_hangar_large", Vector3(-18.0, 0, -14.0), 45.0, 3.0)
	add_landmark("space_craft_cargo", Vector3(14.0, 0, -16.0), -35.0, 2.6)
	add_landmark("space_craft_miner", Vector3(-12.0, 0, 4.0), 110.0, 2.4)
	add_landmark("space_rocket_base", Vector3(0.0, 0, -24.0), 0.0, 2.8)
	WorldPropAnimator.attach(add_landmark("space_speeder", Vector3(10.5, 0, 3.5), -60.0, 2.2), WorldPropAnimator.Mode.HOVER_BOB, 1.3, 0.32)
	# CC0 Space Station Kit Command Outpost (Spinning Holographic Planet + Consoles + Blast Barriers)
	WorldPropAnimator.attach(add_landmark("station_holo_planet", Vector3(7.2, 0, 6.2), 0.0, 2.0), WorldPropAnimator.Mode.SPIN_Y, 0.75)
	add_landmark("station_console", Vector3(9.5, 0, 6.8), -35.0, 2.0)
	add_landmark("station_pod", Vector3(-13.5, 0, 9.5), 25.0, 2.2)
	add_landmark("station_barrier", Vector3(-4.5, 0, -16.5), 0.0, 2.0)
	add_landmark("station_barrier", Vector3(4.5, 0, -16.5), 180.0, 2.0)
	add_landmark_zone("lm_crater_biosphere", Vector3(-15.5, 0, 11.5), "Geodesic Biosphere", "superconductor", 2)
	add_landmark_zone("lm_crater_hangar", Vector3(-15.5, 0, -12.5), "Orbital Cargo Hangar", "fusion_cell", 1)
	add_zone_sign(Vector3(-4.8, 0, -18.5), "Orbital Shuttle Pad", Palette.ACCENT)
	add_crystal_cluster(Vector3(-19.5, 0, -13.5), Palette.INFO)
	add_crystal_cluster(Vector3(19.5, 0, -13.5), Palette.SECONDARY)
	add_boulder(Vector3(-20.0, 0, 8.5), 1.7, Palette.BORDER)

	# Jagged volcanic peaks (Crater Colony volcanic terrain)
	add_landmark("terrain_jagged_peak_xl", Vector3(-35.0, 0, -35.0), 0.0, 2.5)
	add_landmark("terrain_jagged_peak_xl", Vector3(35.0, 0, -35.0), 0.0, 2.5)
	add_landmark("terrain_jagged_peak_l", Vector3(-30.0, 0, 35.0), 0.0, 2.0)
	add_landmark("terrain_jagged_peak_l", Vector3(30.0, 0, 35.0), 0.0, 2.0)

	# Glacial moraines (ancient glacial terrain beneath the colony)
	add_landmark("terrain_glacial_moraine_l", Vector3(-32.0, 0, -38.0), 0.0, 1.8)
	add_landmark("terrain_glacial_moraine_l", Vector3(32.0, 0, -38.0), 0.0, 1.8)

	# Mesas (flat-topped volcanic plateaus)
	add_landmark("terrain_mesa_l", Vector3(-28.0, 0, 38.0), 0.0, 1.5)
	add_landmark("terrain_mesa_l", Vector3(28.0, 0, 38.0), 0.0, 1.5)
	# Bundled volcanic lava rocks & obsidian shards around crater rim (#108)
	add_landmark("stone_vesicular_lava_m", Vector3(-22.5, 0, -4.0), 25.0, 1.5)
	add_landmark("stone_vesicular_lava_s", Vector3(22.5, 0, -5.0), -30.0, 1.3)
	add_landmark("stone_obsidian_shard", Vector3(-19.5, 0, -16.0), 15.0, 1.8)
	add_landmark("stone_obsidian_shard", Vector3(19.5, 0, -16.0), -20.0, 1.8)

	# Volcanic peaks breakables (inside perimeter bounds x∈[-24,24], z∈[-27,21])
	add_breakable(14, "terrain_jagged_peak_xl", Vector3(-21.5, 0, -23.5), 6, 400.0, "scrap_rock", 5, 7, Vector3(5.0, 4.0, 5.0), 2.5, "fusion_cell", 1)
	add_breakable(15, "terrain_jagged_peak_l", Vector3(21.5, 0, 18.0), 5, 280.0, "scrap_rock", 4, 6, Vector3(4.0, 3.5, 4.0), 2.0)

	# Glacial moraine breakables
	add_breakable(16, "terrain_glacial_moraine_l", Vector3(-15.5, 0, -24.0), 4, 180.0, "scrap_rock", 3, 5, Vector3(3.5, 2.5, 3.5), 1.8, "brick_fragment", 3)
	add_breakable(17, "terrain_glacial_moraine_l", Vector3(15.5, 0, -24.0), 4, 180.0, "scrap_rock", 3, 5, Vector3(3.5, 2.5, 3.5), 1.8, "brick_fragment", 3)

	# Mesa breakables
	add_breakable(18, "terrain_mesa_l", Vector3(-20.5, 0, 18.5), 5, 250.0, "scrap_concrete", 5, 7, Vector3(4.5, 3.0, 4.5), 2.2, "industrial_nails", 2)
	add_breakable(19, "terrain_mesa_l", Vector3(15.0, 0, 18.5), 5, 250.0, "scrap_concrete", 5, 7, Vector3(4.5, 3.0, 4.5), 2.2, "industrial_nails", 2)

	# North-East Reactor Vault sub-zone (Tier 5-6 high-value salvage)
	add_breakable(20, "tank", Vector3(21.0, 0, -21.0), 6, 360.0, "titanium_plate", 4, 6, Vector3(2.4, 2.8, 2.4), 1.4, "fusion_cell", 2)
	add_breakable(21, "crate_large", Vector3(22.5, 0, -19.0), 5, 240.0, "electronic_board", 3, 5, Vector3(1.5, 1.5, 1.5), 1.35, "superconductor", 1)
	add_breakable(22, "urban_barrier_damaged", Vector3(19.0, 0, -20.0), 4, 170.0, "scrap_metal", 4, 6, Vector3(2.2, 1.3, 0.9), 1.2)
	add_explosive_barrel(23, Vector3(22.5, 0, -17.0))
	add_enemy("Reactor Guard", Vector3(21.5, 0.2, -23.5), 210.0, 4.2, 24.0, Palette.DANGER, "titanium_plate", 3)
	WorldBatcher.apply_distance_lod(self, 95.0, 145.0)
