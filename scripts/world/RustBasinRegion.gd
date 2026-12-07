extends RegionBuilder

func _ready() -> void:
	setup_post_processing()
	
	# Concrete industrial yard floor + compound perimeter walls + access road & lamps
	add_floor(Vector3(70, 1, 70), Vector3(0, -0.5, 0), Palette.SURFACE_RAISED)
	add_perimeter_walls(26.0, 24.0, -2.0, Palette.BORDER, 1.8)
	add_road_strip(Vector3(0, 0, -4.0), Vector2(4.2, 34.0), Palette.SURFACE_RAISED)
	add_streetlamp(Vector3(-3.2, 0, -7.5), Palette.ACCENT)
	add_streetlamp(Vector3(3.2, 0, -7.5), Palette.ACCENT)
	add_streetlamp(Vector3(-3.2, 0, 5.5), Palette.ACCENT)
	add_streetlamp(Vector3(3.2, 0, 5.5), Palette.ACCENT)
	
	# Framing landmarks (non-breakable scenery scaled proportionally to 1.8m player)
	add_landmark("depot", Vector3(-18, 0, -16), 0.0, 4.2)
	add_landmark("depot", Vector3(18, 0, -16), 180.0, 4.2)
	add_landmark("tower", Vector3(-20, 0, 12), 90.0, 3.8)
	add_landmark("tower", Vector3(20, 0, 12), -90.0, 3.8)
	
	# Salvage Workbench right near spawn
	add_crafting_bench(Vector3(4.5, 0, 2.5), "Rust Basin Workbench")
	add_regional_npc(Vector3(7.2, 0, 1.5), "mech_rex", "Rex", "Scrap Engineer", 1, "side_rust_salvage", "Strip those yard vehicles and I will trade you field kits.", Palette.PRIMARY, "scrap_metal", 6, "medkit", 1)
	add_survivor_camp(Vector3(9.4, 0, 3.8), -35.0)
	
	# Regional Link Tower (clears radar fog + rewards grenades)
	add_link_tower(Vector3(-12.5, 0, 5.5), 1, "Rust Basin Link Tower")
	
	# Armored Rail Tram to Region 2 (Santa Monica Coast)
	add_transport_hub(Vector3(0, 0, -18), 2, "Armored Rail Tram -> Santa Monica Coast", Palette.INFO)
	add_landmark("rail_diesel_engine", Vector3(5.5, 0, -21.5), 90.0, 1.8)
	add_landmark("rail_freight_car", Vector3(-5.5, 0, -21.5), 90.0, 1.8)
	
	# Tier 1: Wooden Crates (scrap_wood) - yields ~20 wood
	add_breakable(1, "crate_small", Vector3(-3.5, 0, 1.5), 1, 40.0, "scrap_wood", 3, 4, Vector3(1.1, 1.1, 1.1), 1.3)
	add_breakable(2, "crate_large", Vector3(-5.5, 0, -0.5), 1, 55.0, "scrap_wood", 4, 5, Vector3(1.4, 1.4, 1.4), 1.4)
	add_breakable(3, "cone_hazard", Vector3(-2.5, 0, -4.0), 1, 35.0, "rubber_scrap", 2, 3, Vector3(0.8, 1.2, 0.8), 1.5, "", 0, true)
	add_breakable(4, "crate_large", Vector3(3.5, 0, -4.5), 1, 55.0, "scrap_wood", 4, 5, Vector3(1.4, 1.4, 1.4), 1.4)
	add_breakable(5, "crate_small", Vector3(-7.5, 0, 4.5), 1, 40.0, "scrap_wood", 3, 4, Vector3(1.1, 1.1, 1.1), 1.3)
	add_breakable(6, "crate_large", Vector3(7.0, 0, 5.5), 1, 55.0, "scrap_wood", 4, 5, Vector3(1.4, 1.4, 1.4), 1.4)
	
	# Tier 2: Fences, Barriers, Dumpsters & Tires (scrap_metal + rubber_scrap)
	add_breakable(7, "barrier_hazard", Vector3(-8.5, 0, -4.0), 2, 75.0, "scrap_metal", 4, 6, Vector3(2.2, 1.3, 0.6), 1.45)
	add_breakable(8, "fence", Vector3(8.5, 0, -4.0), 2, 75.0, "scrap_metal", 4, 6, Vector3(2.2, 1.4, 0.7), 1.45)
	add_breakable(9, "tire", Vector3(-9.0, 0, 1.0), 2, 65.0, "scrap_metal", 4, 5, Vector3(1.2, 1.2, 1.2), 1.25, "rubber_scrap", 2)
	add_breakable(10, "tire", Vector3(9.5, 0, 1.5), 2, 65.0, "scrap_metal", 4, 5, Vector3(1.2, 1.2, 1.2), 1.25, "rubber_scrap", 2)
	add_breakable(11, "dumpster", Vector3(-4.5, 0, -9.5), 2, 85.0, "scrap_metal", 6, 8, Vector3(2.2, 1.6, 1.4), 1.4, "rubber_scrap", 2)
	add_breakable(12, "conveyor", Vector3(4.5, 0, -9.5), 2, 80.0, "scrap_metal", 5, 7, Vector3(1.8, 1.2, 1.8), 1.35)
	
	# Tier 3: Brick Chimneys (stone_chunk + brick_fragment)
	add_breakable(13, "chimney", Vector3(-11.0, 0, -8.0), 3, 110.0, "stone_chunk", 3, 5, Vector3(1.6, 3.2, 1.6), 1.7, "brick_fragment", 2)
	add_breakable(14, "chimney", Vector3(11.0, 0, -8.0), 3, 110.0, "stone_chunk", 3, 5, Vector3(1.6, 3.2, 1.6), 1.7, "brick_fragment", 2)
	add_breakable(15, "chimney", Vector3(-12.0, 0, 7.5), 3, 110.0, "stone_chunk", 3, 5, Vector3(1.6, 3.2, 1.6), 1.7, "brick_fragment", 2)
	add_breakable(16, "chimney", Vector3(12.0, 0, 7.5), 3, 110.0, "stone_chunk", 3, 5, Vector3(1.6, 3.2, 1.6), 1.7, "brick_fragment", 2)
	
	# Tier 4: Industrial Tanks, Heavy Machinery & Trucks (copper_wire + electronic_board + induction_motor)
	add_breakable(17, "truck", Vector3(-10.5, 0, -13.0), 4, 150.0, "copper_wire", 4, 5, Vector3(3.2, 2.2, 5.4), 1.6, "electronic_board", 2)
	add_breakable(18, "truck", Vector3(10.5, 0, -13.0), 4, 150.0, "copper_wire", 4, 5, Vector3(3.2, 2.2, 5.4), 1.6, "electronic_board", 2)
	add_breakable(19, "tank", Vector3(-6.0, 0, -14.5), 4, 180.0, "copper_wire", 4, 6, Vector3(2.4, 3.2, 2.4), 1.65, "induction_motor", 1)
	add_breakable(20, "engine_block", Vector3(6.0, 0, -14.5), 4, 180.0, "scrap_metal", 6, 8, Vector3(2.0, 1.6, 2.0), 1.5, "alloy_shard", 1)
	
	# Hidden Points of Interest & Iconic Landmark Discovery Zones
	add_poi("rust_annex", Vector3(18.5, 0, -7.5), "Rail Yard Cache", "electronic_board", 2)
	add_poi("rust_west", Vector3(-16.5, 0, -10.5), "Depot Stash", "rubber_scrap", 3)
	add_landmark_zone("lm_rust_depot", Vector3(-13.5, 0, -14.5), "Armored Rail Depot", "electronic_board", 2)
	add_landmark_zone("lm_rust_overlook", Vector3(16.0, 0, 10.5), "Scrapyard Overlook", "copper_wire", 3)
	
	# Hostile Patrol Drones
	add_enemy("Rusted Scrap Drone", Vector3(-6.5, 0.2, -11.5), 75.0, 3.1, 10.0, Palette.DANGER, "scrap_metal", 4)
	add_enemy("Heavy Tram Warden", Vector3(6.5, 0.2, -12.5), 140.0, 2.8, 14.0, Palette.WARNING, "copper_wire", 3, "induction_motor", 1, true)
	
	# Regional Medkits, Regrowing Scrap Piles & Rust Dust Atmosphere
	add_medkit(Vector3(-9.5, 0, -6.0))
	add_medkit(Vector3(9.5, 0, -6.0))
	add_scrap_pile(Vector3(-5.0, 0, 5.5), "scrap_wood")
	add_scrap_pile(Vector3(5.0, 0, 5.5), "scrap_metal")
	add_ambient_particles(Palette.TEXT_MUTED, 0.7)
	set_region_atmosphere(Color(0.16, 0.14, 0.17), Color(0.46, 0.28, 0.18), Color(0.32, 0.22, 0.16), 0.0045)
	# CC0 Industrial District Framing Buildings
	add_landmark("industrial_factory_a", Vector3(-24.0, 0, -4.0), 90.0, 3.2)
	add_landmark("industrial_refinery_c", Vector3(24.0, 0, -6.0), -90.0, 3.2)
	add_landmark("industrial_silo_h", Vector3(-22.0, 0, 18.0), 0.0, 3.4)
	add_landmark("industrial_warehouse_l", Vector3(22.0, 0, 18.0), 180.0, 3.2)
	add_landmark("road_worklight", Vector3(-4.2, 0, -14.5), 25.0, 1.8)
	add_landmark("road_power_pole", Vector3(-15.0, 0, 9.0), 0.0, 2.2)
	add_landmark("road_power_pole", Vector3(15.0, 0, -11.0), 180.0, 2.2)
	add_zone_sign(Vector3(-4.2, 0, -16.5), "Rail Loading Dock", Palette.ACCENT)
	add_jersey_barrier(Vector3(-15.5, 0, -1.5), 90.0)
	add_jersey_barrier(Vector3(15.5, 0, -1.5), 90.0)
	add_boulder(Vector3(-19.5, 0, 4.5), 1.5, Palette.BORDER)
	add_boulder(Vector3(19.5, 0, 4.5), 1.5, Palette.BORDER)
	
	# East Salvage Annex (enclosed concrete wings gated by Tier 3 Barricade + Maintenance Bunker Hatch)
	add_concrete_wall(Vector3(16.0, 1.1, -6.2), Vector3(0.7, 2.2, 5.8), Palette.BORDER)
	add_concrete_wall(Vector3(16.0, 1.1, 2.4), Vector3(0.7, 2.2, 6.2), Palette.BORDER)
	add_breakable(21, "fence", Vector3(16.0, 0, -2.0), 3, 105.0, "scrap_metal", 4, 6, Vector3(0.8, 1.4, 2.4), 1.4)
	add_breakable(22, "crate_large", Vector3(20.5, 0, -4.5), 2, 70.0, "copper_wire", 3, 5, Vector3(1.4, 1.4, 1.4), 1.4)
	add_breakable(23, "tank", Vector3(21.5, 0, 0.5), 4, 160.0, "copper_wire", 4, 6, Vector3(2.0, 2.8, 2.0), 1.4, "induction_motor", 1)
	add_subzone_portal(
		Vector3(22.0, 0.0, -6.5),
		"rust_basin_bunker",
		"res://scenes/world/bunker_rust_basin.tscn",
		"MAINTENANCE BUNKER (T2+)",
		false,
		2,
		Vector3(-2.4, 0.0, 1.5)
	)
	add_medkit(Vector3(19.5, 0, 2.5))
	add_enemy("Salvage Marauder", Vector3(19.0, 0.2, -2.0), 95.0, 3.3, 12.0, Palette.DANGER, "copper_wire", 3)

	# Rolling hills (industrial wasteland terrain)
	add_landmark("terrain_rolling_hill_l", Vector3(-30.0, 0, -30.0), 0.0, 2.0)
	
	# CC0 Urban & Industrial Salvage Props (asset_grabber pipeline)
	add_breakable(31, "vehicle_garbage_truck", Vector3(-13.5, 0, 2.5), 4, 175.0, "scrap_metal", 5, 7, Vector3(2.4, 2.2, 4.8), 1.3, "induction_motor", 1)
	add_breakable(32, "vehicle_delivery", Vector3(13.5, 0, -10.5), 3, 130.0, "copper_wire", 3, 5, Vector3(2.2, 2.0, 4.2), 1.3, "electronic_board", 1)
	add_breakable(33, "urban_dumpster_open", Vector3(-12.5, 0, -2.5), 2, 75.0, "scrap_metal", 4, 6, Vector3(1.8, 1.3, 1.2), 1.4)
	add_breakable(34, "urban_barrier_damaged", Vector3(12.5, 0, 2.5), 2, 65.0, "stone_chunk", 3, 4, Vector3(2.0, 1.1, 0.7), 1.4)
	add_landmark("terrain_rolling_hill_l", Vector3(30.0, 0, -30.0), 0.0, 2.0)
	add_landmark("terrain_rolling_hill_m", Vector3(-28.0, 0, 30.0), 0.0, 1.5)
	add_landmark("terrain_rolling_hill_m", Vector3(28.0, 0, 30.0), 0.0, 1.5)

	# Mesas (industrial plateaus)
	add_landmark("terrain_mesa_l", Vector3(-25.0, 0, -35.0), 0.0, 1.8)
	add_landmark("terrain_mesa_l", Vector3(25.0, 0, -35.0), 0.0, 1.8)

	# Hills chain (ridge lines)
	add_landmark("terrain_rolling_hills_chain_m", Vector3(0, 0, -40.0), 90.0, 1.8)
	# Bundled limestone & granite outcrops framing industrial yard (#108)
	add_landmark("stone_limestone_block_m", Vector3(-23.0, 0, -10.0), 20.0, 1.4)
	add_landmark("stone_limestone_block_l", Vector3(23.5, 0, -12.0), -15.0, 1.5)
	add_landmark("stone_granite_boulder_m", Vector3(-22.5, 0, 11.0), 35.0, 1.4)
	add_landmark("stone_granite_boulder_l", Vector3(23.0, 0, 12.0), -40.0, 1.5)

	# Explosive Red Barrels near enemy patrols
	add_explosive_barrel(24, Vector3(-5.0, 0, -11.5))
	add_explosive_barrel(25, Vector3(5.0, 0, -11.5))

	# Rolling hills breakables (inside perimeter bounds x∈[-24,24], z∈[-24,20])
	add_breakable(26, "terrain_rolling_hill_l", Vector3(-21.0, 0, -21.0), 3, 120.0, "scrap_rock", 3, 4, Vector3(3.0, 2.5, 3.0), 1.5)
	add_breakable(27, "terrain_rolling_hill_m", Vector3(21.0, 0, 17.0), 2, 80.0, "scrap_rock", 2, 3, Vector3(2.0, 1.5, 2.0), 1.3)

	# Mesa breakables
	add_breakable(28, "terrain_mesa_l", Vector3(-19.5, 0, -21.5), 4, 200.0, "scrap_concrete", 5, 7, Vector3(4.0, 3.0, 4.0), 2.0, "industrial_nails", 2)
	add_breakable(29, "terrain_mesa_l", Vector3(19.5, 0, -21.5), 4, 200.0, "scrap_concrete", 5, 7, Vector3(4.0, 3.0, 4.0), 2.0, "industrial_nails", 2)

	# Hills chain breakable
	add_breakable(30, "terrain_rolling_hills_chain_m", Vector3(0, 0, -21.5), 3, 180.0, "scrap_rock", 4, 5, Vector3(5.0, 2.0, 5.0), 1.8)
	WorldBatcher.apply_distance_lod(self, 95.0, 145.0)
