extends RegionBuilder

func _ready() -> void:
	setup_post_processing()
	
	# Deep ocean water surface beneath platforms
	add_water_plane(Vector2(180, 180), -1.1, Palette.SURFACE)
	
	# Main raised rusted steel dock platforms + perimeter safety curb
	add_floor(Vector3(46, 1, 50), Vector3(0, -0.5, -2), Palette.SURFACE_RAISED)
	add_perimeter_walls(22.5, 24.5, -2.0, Palette.BORDER, 1.1)
	add_coastal_boulevard(Vector3(0, 0, -4.0), 34.0, 4.6)
	add_streetlamp(Vector3(-3.0, 0, 2.0), Palette.SECONDARY)
	add_streetlamp(Vector3(3.0, 0, 2.0), Palette.SECONDARY)
	add_streetlamp(Vector3(-3.0, 0, -10.0), Palette.SECONDARY)
	add_streetlamp(Vector3(3.0, 0, -10.0), Palette.SECONDARY)
	
	# Submerged corporate towers & cranes
	add_landmark("tower", Vector3(-24, -4.0, -18), 30.0, 4.2)
	add_landmark("tower", Vector3(24, -5.0, -14), -45.0, 4.5)
	add_landmark("depot", Vector3(-26, -3.5, 10), 90.0, 3.8)
	add_landmark("catwalk_cross", Vector3(-14, 0, -6), 0.0, 2.2)
	add_landmark("catwalk_cross", Vector3(14, 0, -6), 0.0, 2.2)
	add_landmark("beach_house_purple", Vector3(-19.0, 0, 12.0), 25.0, 1.8)
	add_landmark("umbrella_striped_red", Vector3(16.0, 0, 10.0), 0.0, 1.6)
	add_landmark("surfboard_upright_blue", Vector3(17.5, 0, 9.0), -15.0, 1.5)
	
	# Salvage Workbench near dock arrival
	add_crafting_bench(Vector3(5.0, 0, 8.0), "Drydock Salvage Bench")
	add_regional_npc(Vector3(7.8, 0, 7.5), "doc_elena", "Dr. Elena Vance", "Coastal Medic", 2, "side_coastal_boardwalk", "Bring polymer salvage from the Santa Monica pier for medical packs.", Palette.SECONDARY, "scrap_plastic", 4, "medkit", 1)
	add_survivor_camp(Vector3(10.4, 0, 9.6), -30.0)
	
	# Regional Link Tower
	add_link_tower(Vector3(-12.0, 0, 5.0), 2, "Drydock Relay Tower")
	
	# Return Tram -> Region 1 (Rust Basin)
	add_transport_hub(Vector3(-8.0, 0, 13.0), 1, "Return Rail Tram -> Rust Basin", Palette.INFO)
	
	# Lake Shore Tram -> Region 4 (Chicago Windy City)
	add_transport_hub(Vector3(8.0, 0, 13.0), 4, "Lake Shore Tram -> Chicago", Palette.ACCENT)
	add_landmark("tram_classic", Vector3(13.0, 0, 15.0), -25.0, 1.75)
	
	# Sealed Cargo Submersible -> Region 3 (Crater Colony)
	add_transport_hub(Vector3(0, 0, -19.0), 3, "Cargo Submersible -> Crater Colony", Palette.PRIMARY)
	
	# Tier 4 Breakables: Submerged Cargo, Pumps, Tanks (titanium_plate, copper_wire, hydraulic_pump)
	add_breakable(1, "dumpster", Vector3(-5.0, 0, 2.0), 4, 130.0, "titanium_plate", 3, 5, Vector3(2.2, 1.6, 1.4), 1.4)
	add_breakable(2, "conveyor", Vector3(5.0, 0, 2.0), 4, 130.0, "titanium_plate", 3, 5, Vector3(1.8, 1.2, 1.8), 1.4)
	add_breakable(3, "truck", Vector3(-10.0, 0, -3.0), 4, 160.0, "copper_wire", 4, 6, Vector3(3.2, 2.2, 5.4), 1.6, "electronic_board", 2, true)
	add_breakable(4, "truck", Vector3(10.0, 0, -3.0), 4, 160.0, "copper_wire", 4, 6, Vector3(3.2, 2.2, 5.4), 1.6, "electronic_board", 2)
	add_poi("drowned_drydock", Vector3(-16.5, 0, -7.5), "Submerged Locker", "alloy_shard", 2)
	add_breakable(5, "tank", Vector3(-6.5, 0, -8.5), 4, 175.0, "hydraulic_pump", 2, 3, Vector3(2.0, 2.8, 2.0), 1.4)
	add_breakable(6, "tank", Vector3(6.5, 0, -8.5), 4, 175.0, "hydraulic_pump", 2, 3, Vector3(2.0, 2.8, 2.0), 1.4)
	
	# Tier 5 Breakables: Reinforced Naval Bulkheads & Turbine Housing (titanium_plate, hydraulic_pump, ceramic_turbine)
	add_breakable(7, "reactor", Vector3(-11.0, 0, -14.0), 5, 240.0, "titanium_plate", 5, 7, Vector3(3.0, 3.0, 3.0), 1.1)
	add_breakable(8, "reactor", Vector3(11.0, 0, -14.0), 5, 240.0, "hydraulic_pump", 3, 4, Vector3(3.0, 3.0, 3.0), 1.1)
	add_breakable(9, "tank", Vector3(0.0, 0, -12.5), 5, 260.0, "titanium_plate", 5, 7, Vector3(2.2, 3.0, 2.2), 1.5, "ceramic_turbine", 1)
	
	# Hostile Flooded Stalkers
	add_enemy("Flooded Stalker", Vector3(-7.0, 0.2, -5.0), 135.0, 3.6, 15.0, Palette.DANGER, "titanium_plate", 4)
	add_enemy("Drydock Sentinel", Vector3(7.0, 0.2, -13.0), 210.0, 3.2, 18.0, Palette.WARNING, "hydraulic_pump", 2, "ceramic_turbine", 1, true)
	
	# Regional Medkits & Sea Mist Atmosphere
	add_medkit(Vector3(-8.0, 0, 1.0))
	add_medkit(Vector3(8.5, 0, -9.0))
	add_ambient_particles(Palette.SECONDARY, 0.9)
	add_gaussian_anomaly(Vector3(0.0, 0.9, -12.5), 72, 1.8, Palette.SECONDARY)
	
	# West Drydock Vault (gated by Tier 5 Bulkhead Barrier)
	add_breakable(10, "barrier_hazard", Vector3(-14.5, 0, -2.0), 5, 190.0, "titanium_plate", 4, 6, Vector3(2.2, 1.3, 0.6), 1.4)
	add_breakable(11, "conveyor", Vector3(-18.5, 0, -5.0), 4, 150.0, "hydraulic_pump", 3, 4, Vector3(1.8, 1.2, 1.8), 1.4)
	add_breakable(12, "tank", Vector3(-18.5, 0, 1.0), 5, 240.0, "titanium_plate", 5, 7, Vector3(2.0, 2.8, 2.0), 1.4, "ceramic_turbine", 1)
	add_explosive_barrel(13, Vector3(-4.0, 0, -5.0))
	add_medkit(Vector3(-17.5, 0, 3.5))
	add_enemy("Drydock Bruiser", Vector3(-17.5, 0.2, -2.0), 165.0, 3.4, 16.0, Palette.DANGER, "hydraulic_pump", 2)
	add_enemy("Plasma Watcher", Vector3(14.5, 0.2, -8.5), 110.0, 2.4, 12.0, Palette.DANGER, "electronic_board", 2, "", 0, false, true)
	add_enemy("Rust Exploder", Vector3(6.5, 0.2, -5.0), 45.0, 3.6, 22.0, Palette.PRIMARY, "scrap_metal", 3, "", 0, false, false, true)
	add_scrap_pile(Vector3(-4.0, 0, 5.0), "scrap_metal")
	add_scrap_pile(Vector3(4.0, 0, 5.0), "scrap_wood")
	set_region_atmosphere(Color(0.14, 0.34, 0.62), Color(0.95, 0.56, 0.34), Color(0.42, 0.54, 0.66), 0.0038)
	# CC0 Coastal Boardwalk Shops & Palisades Bluff Houses (Santa Monica Promenade)
	add_landmark("commercial_shop_a", Vector3(-18.0, 0, 18.5), 0.0, 2.8)
	add_landmark("commercial_cafe_d", Vector3(16.0, 0, 18.5), 0.0, 2.8)
	add_landmark("suburban_house_a", Vector3(-22.5, 0, 17.0), 20.0, 2.5)
	add_landmark("suburban_house_b", Vector3(22.5, 0, 16.5), -20.0, 2.5)
	add_landmark("road_boulevard_lamp", Vector3(-3.8, 0, 14.5), 90.0, 2.2)
	add_landmark("road_boulevard_lamp", Vector3(3.8, 0, 14.5), -90.0, 2.2)
	# CC0 Nature Kit Palisades Park Trees & Coastal Shrubs
	add_landmark("nature_tree_oak", Vector3(-11.0, 0, 15.0), 20.0, 2.3)
	add_landmark("nature_tree_park", Vector3(11.0, 0, 15.0), -30.0, 2.3)
	add_landmark("nature_bush_coastal", Vector3(-7.0, 0, 14.0), 0.0, 1.8)
	add_landmark("nature_bush_coastal", Vector3(7.0, 0, 14.0), 60.0, 1.8)
	add_zone_sign(Vector3(-4.5, 0, -17.0), "Flooded Pumpyard", Palette.ACCENT)
	add_jersey_barrier(Vector3(-14.5, 0, 1.5), 90.0)
	add_boulder(Vector3(-20.0, 0, -12.0), 1.6, Palette.BORDER)
	add_boulder(Vector3(20.0, 0, -12.0), 1.6, Palette.BORDER)
	
	# Coastal Boardwalk & Marine Scenery (Santa Monica / Pier Inspiration)
	add_pier_timber_piling(Vector3(-22.0, -1.1, -8.0), 3.8)
	add_pier_timber_piling(Vector3(-22.0, -1.1, 4.0), 3.8)
	add_pier_timber_piling(Vector3(22.0, -1.1, -8.0), 3.8)
	add_pier_timber_piling(Vector3(22.0, -1.1, 4.0), 3.8)

	# New Stone Props - Coastal Stones
	# Sea-worn boulders (various sizes)
	add_landmark("stone_seaworn_boulder_l", Vector3(-28.0, -1.1, -6.0), 0.0, 2.0)
	add_landmark("stone_seaworn_boulder_m", Vector3(-30.0, -1.1, 2.0), 45.0, 1.2)
	add_landmark("stone_seaworn_boulder_m", Vector3(28.0, -1.1, -4.0), -30.0, 1.2)
	add_landmark("stone_seaworn_boulder_s", Vector3(-32.0, -1.1, 8.0), 0.0, 0.6)
	add_landmark("stone_seaworn_boulder_s", Vector3(32.0, -1.1, -10.0), 0.0, 0.6)

	# Pier stones (foundation elements)
	add_landmark("stone_pier_stone", Vector3(-24.0, -1.1, -10.0), 0.0, 1.0)
	add_landmark("stone_pier_stone", Vector3(24.0, -1.1, -10.0), 0.0, 1.0)

	# Beach cobbles (scatter)
	for x in range(-30, 35, 8):
		add_landmark("stone_beach_cobbles", Vector3(float(x), -1.1, -14.0), 0.0, 0.3)

	# Rolling dunes (beach area)
	for x in range(-25, 30, 10):
		add_landmark("terrain_sand_dune_m", Vector3(float(x), -1.1, -20.0), 0.0, 1.0)
		add_landmark("terrain_sand_dune_s", Vector3(float(x) + 4.0, -1.1, -18.0), 0.0, 0.5)

	# Coastal cliffs
	add_landmark("terrain_coastal_cliff_l", Vector3(-35.0, -1.1, -20.0), 0.0, 2.0)
	add_landmark("terrain_coastal_cliff_l", Vector3(35.0, -1.1, -20.0), 0.0, 2.0)
	add_landmark("terrain_coastal_cliff_m", Vector3(-30.0, -1.1, 15.0), 0.0, 1.5)
	add_landmark("terrain_coastal_cliff_m", Vector3(30.0, -1.1, 15.0), 0.0, 1.5)

	# Coastal breakables - new stone variants
	add_breakable(19, "stone_seaworn_boulder_m", Vector3(-10.0, 0, 12.0), 3, 120.0, "scrap_wood", 2, 4, Vector3(1.2, 1.2, 1.2), 1.2, "scrap_resin", 1)
	add_breakable(20, "stone_seaworn_boulder_s", Vector3(10.0, 0, 12.0), 3, 80.0, "scrap_wood", 1, 3, Vector3(0.8, 0.8, 0.8), 1.0, "scrap_resin", 1)
	add_breakable(21, "stone_pier_stone", Vector3(-15.0, 0, -12.0), 3, 100.0, "scrap_metal", 2, 3, Vector3(1.0, 1.5, 1.0), 1.2)
	add_breakable(22, "stone_beach_cobbles", Vector3(15.0, 0, 10.0), 1, 30.0, "scrap_wood", 1, 2, Vector3(0.5, 0.5, 0.5), 1.0)

	# Rolling dunes breakables
	add_breakable(23, "terrain_sand_dune_m", Vector3(-18.0, 0, -18.0), 1, 40.0, "scrap_sand", 2, 3, Vector3(1.0, 1.0, 1.0), 1.2)
	add_breakable(24, "terrain_sand_dune_s", Vector3(18.0, 0, -18.0), 1, 25.0, "scrap_sand", 1, 2, Vector3(0.6, 0.6, 0.6), 1.0)

	# Coastal cliff breakables (inside perimeter bounds x∈[-20.5,20.5], z∈[-24.5,20.5])
	add_breakable(25, "terrain_coastal_cliff_m", Vector3(-19.5, 0, -14.0), 4, 150.0, "scrap_rock", 3, 5, Vector3(2.0, 3.0, 2.0), 1.5)
	add_breakable(26, "terrain_coastal_cliff_l", Vector3(19.5, 0, -14.0), 5, 300.0, "scrap_rock", 5, 7, Vector3(3.0, 5.0, 3.0), 2.0)

	# Coastal Breakables (IDs 14-16: Beach Umbrella, Surfboard & Pier Piling)
	add_breakable_beach_umbrella(14, Vector3(12.0, 0, 8.0), -20.0, Palette.ACCENT)
	add_breakable_surfboard(15, Vector3(13.2, 0, 7.8), -35.0, Palette.PRIMARY)
	add_breakable_pier_piling(16, Vector3(14.5, 0, 6.0), 2.8)
	add_surfboard(Vector3(13.5, 0, 7.5), -45.0, Palette.INFO)
	
	# Santa Monica Boulevard Props (IDs 17-18: Palm Tree & Lifeguard Tower)
	add_coastal_palm_tree(Vector3(-4.2, 0, -14.0), 15.0, 1.0)
	add_coastal_palm_tree(Vector3(4.2, 0, 4.0), -20.0, 1.1)
	add_breakable_palm_tree(17, Vector3(-4.2, 0, 8.0), 40.0, 1.0)
	add_breakable_lifeguard_tower(18, Vector3(16.5, 0, 2.0), -90.0, 1.0)
	
	# Beach house row along the north sea wall + pier Ferris wheel (see assets/reference/santa_monica)
	add_landmark("beach_house_dark", Vector3(-14.0, 0, 19.0), 0.0, 1.4)
	add_landmark("beach_house_pink", Vector3(-6.0, 0, 19.0), 0.0, 1.4)
	add_landmark("beach_house_yellow", Vector3(2.0, 0, 19.0), 0.0, 1.4)
	add_landmark("beach_house_pink", Vector3(10.0, 0, 19.0), 0.0, 1.4)
	add_landmark("ferris_wheel", Vector3(0, 0, -23.5), 0.0, 1.8)
	
	# Santa Monica Coastal Landmarks & Boardwalk Props (Option A Coastal World)
	add_landmark("santa_monica_pier", Vector3(0.0, 0, -26.0), 0.0, 0.45)
	add_landmark("santa_monica_sign", Vector3(-6.5, 0, -19.5), 0.0, 0.65)
	add_landmark("hotel_casa_del_mar", Vector3(19.5, 0, 16.5), -90.0, 0.55)
	add_landmark("looff_hippodrome", Vector3(-16.0, 0, -22.0), 25.0, 0.55)
	add_landmark("muscle_beach_gym", Vector3(17.0, 0, -14.0), -45.0, 0.75)
	add_landmark("venice_skate_park", Vector3(-18.5, 0, -15.5), 20.0, 0.5)
	add_landmark("beach_volleyball_court", Vector3(16.5, 0, -2.5), 90.0, 0.65)
	add_landmark("palisades_park_bench", Vector3(-4.5, 0, 12.0), 90.0, 1.0)
	add_landmark("palisades_park_bench", Vector3(4.5, 0, 12.0), -90.0, 1.0)
	add_landmark("third_st_promenade_kiosk", Vector3(12.5, 0, 14.0), -30.0, 0.9)
	add_landmark("lifeguard_tower_modern", Vector3(-19.5, 0, 4.0), 90.0, 0.7)
	add_landmark("lifeguard_tower_classic", Vector3(19.5, 0, 6.0), -90.0, 0.7)
	add_landmark("bike_path", Vector3(0.0, 0.02, 15.5), 90.0, 0.6)
	add_landmark("will_rogers_beach", Vector3(-24.0, -0.4, 22.0), 15.0, 0.45)
	# CC0 Watercraft Harbor Boats moored off Santa Monica Pier (gentle Pacific swell bobbing)
	WorldPropAnimator.attach(add_landmark("boat_tugboat", Vector3(-26.5, -1.1, -14.0), 35.0, 2.2), WorldPropAnimator.Mode.WAVE_BOB, 1.0, 0.18)
	WorldPropAnimator.attach(add_landmark("boat_fishing", Vector3(25.5, -1.1, -8.0), -110.0, 2.0), WorldPropAnimator.Mode.WAVE_BOB, 1.15, 0.20)
	WorldPropAnimator.attach(add_landmark("boat_sailboat", Vector3(-29.0, -1.1, -24.0), 15.0, 2.4), WorldPropAnimator.Mode.WAVE_BOB, 0.9, 0.22)
	WorldPropAnimator.attach(add_landmark("boat_cargo_ship", Vector3(34.0, -1.1, -30.0), -35.0, 2.8), WorldPropAnimator.Mode.WAVE_BOB, 0.7, 0.14)
	add_zone_sign(Vector3(6.5, 0, -19.0), "SANTA MONICA PIER & BOARDWALK", Palette.ACCENT)
	add_landmark_zone("lm_sm_pier", Vector3(6.5, 0, -17.5), "Santa Monica Pier", "titanium_plate", 2)
	add_landmark_zone("lm_sm_ferris", Vector3(-6.5, 0, -17.5), "Pacific Ferris Wheel", "ceramic_turbine", 1)

	# West Pier Salvage Cache (Tier 3-4 coastal route)
	add_breakable(27, "crate_large", Vector3(-19.0, 0, -5.0), 4, 150.0, "electronic_board", 2, 4, Vector3(1.4, 1.4, 1.4), 1.3, "titanium_plate", 1)
	add_breakable(28, "crate_small", Vector3(-19.5, 0, -2.0), 3, 90.0, "scrap_metal", 3, 5, Vector3(1.0, 1.0, 1.0), 1.1)
	add_breakable(29, "vehicle_hatchback", Vector3(-3.5, 0, -14.5), 3, 125.0, "scrap_metal", 4, 6, Vector3(2.0, 1.5, 3.8), 1.35, "copper_wire", 2)
	add_breakable(30, "urban_awning_wide", Vector3(8.0, 0, 15.5), 2, 70.0, "scrap_cloth", 3, 5, Vector3(2.4, 1.6, 1.2), 1.4)
	add_landmark("urban_traffic_light", Vector3(-3.2, 0, -16.0), 0.0, 1.4)
	add_landmark("urban_bench", Vector3(6.5, 0, 6.0), -90.0, 1.4)
	add_enemy("Pier Stalker", Vector3(-18.0, 0.2, -7.5), 145.0, 4.1, 18.0, Palette.INFO, "electronic_board", 2)
	WorldBatcher.apply_distance_lod(self, 95.0, 145.0)
