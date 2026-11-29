extends RegionBuilder

func _ready() -> void:
	# Concrete industrial yard floor + compound perimeter walls + access road & lamps
	add_floor(Vector3(70, 1, 70), Vector3(0, -0.5, 0), Color(0.22, 0.23, 0.24))
	add_perimeter_walls(26.0, 24.0, -2.0, Color(0.32, 0.30, 0.28), 1.8)
	add_road_strip(Vector3(0, 0, -4.0), Vector2(4.2, 34.0), Color(0.14, 0.14, 0.16))
	add_streetlamp(Vector3(-3.2, 0, -7.5), Color(1.0, 0.80, 0.38))
	add_streetlamp(Vector3(3.2, 0, -7.5), Color(1.0, 0.80, 0.38))
	add_streetlamp(Vector3(-3.2, 0, 5.5), Color(1.0, 0.80, 0.38))
	add_streetlamp(Vector3(3.2, 0, 5.5), Color(1.0, 0.80, 0.38))
	
	# Framing landmarks (non-breakable scenery scaled proportionally to 1.8m player)
	add_landmark("depot", Vector3(-18, 0, -16), 0.0, 4.2)
	add_landmark("depot", Vector3(18, 0, -16), 180.0, 4.2)
	add_landmark("tower", Vector3(-20, 0, 12), 90.0, 3.8)
	add_landmark("tower", Vector3(20, 0, 12), -90.0, 3.8)
	
	# Salvage Workbench right near spawn
	add_crafting_bench(Vector3(4.5, 0, 2.5), "Rust Basin Workbench")
	
	# Regional Link Tower (clears radar fog + rewards grenades)
	add_link_tower(Vector3(-12.5, 0, 5.5), 1, "Rust Basin Link Tower")
	
	# Armored Rail Tram to Region 2 (Drowned Sector)
	add_transport_hub(Vector3(0, 0, -18), 2, "Armored Rail Tram -> Drowned Sector", Color(0.95, 0.72, 0.10))
	
	# Tier 1: Wooden Crates (scrap_wood) - yields ~20 wood
	add_breakable(1, "crate_small", Vector3(-3.5, 0, 1.5), 1, 40.0, "scrap_wood", 3, 4, Vector3(1.1, 1.1, 1.1), 1.3)
	add_breakable(2, "crate_large", Vector3(-5.5, 0, -0.5), 1, 55.0, "scrap_wood", 4, 5, Vector3(1.4, 1.4, 1.4), 1.4)
	add_breakable(3, "crate_small", Vector3(-2.5, 0, -4.0), 1, 40.0, "scrap_wood", 3, 4, Vector3(1.1, 1.1, 1.1), 1.3, "", 0, true)
	add_breakable(4, "crate_large", Vector3(3.5, 0, -4.5), 1, 55.0, "scrap_wood", 4, 5, Vector3(1.4, 1.4, 1.4), 1.4)
	add_breakable(5, "crate_small", Vector3(-7.5, 0, 4.5), 1, 40.0, "scrap_wood", 3, 4, Vector3(1.1, 1.1, 1.1), 1.3)
	add_breakable(6, "crate_large", Vector3(7.0, 0, 5.5), 1, 55.0, "scrap_wood", 4, 5, Vector3(1.4, 1.4, 1.4), 1.4)
	
	# Tier 2: Fences & Tires (scrap_metal + rubber_scrap)
	add_breakable(7, "fence", Vector3(-8.5, 0, -4.0), 2, 75.0, "scrap_metal", 4, 6, Vector3(2.2, 1.4, 0.7), 1.45)
	add_breakable(8, "fence", Vector3(8.5, 0, -4.0), 2, 75.0, "scrap_metal", 4, 6, Vector3(2.2, 1.4, 0.7), 1.45)
	add_breakable(9, "tire", Vector3(-9.0, 0, 1.0), 2, 65.0, "scrap_metal", 4, 5, Vector3(1.2, 1.2, 1.2), 1.25, "rubber_scrap", 2)
	add_breakable(10, "tire", Vector3(9.5, 0, 1.5), 2, 65.0, "scrap_metal", 4, 5, Vector3(1.2, 1.2, 1.2), 1.25, "rubber_scrap", 2)
	add_breakable(11, "conveyor", Vector3(-4.5, 0, -9.5), 2, 80.0, "scrap_metal", 5, 7, Vector3(1.8, 1.2, 1.8), 1.35)
	add_breakable(12, "conveyor", Vector3(4.5, 0, -9.5), 2, 80.0, "scrap_metal", 5, 7, Vector3(1.8, 1.2, 1.8), 1.35)
	
	# Tier 3: Brick Chimneys (stone_chunk + brick_fragment)
	add_breakable(13, "chimney", Vector3(-11.0, 0, -8.0), 3, 110.0, "stone_chunk", 3, 5, Vector3(1.6, 3.2, 1.6), 1.7, "brick_fragment", 2)
	add_breakable(14, "chimney", Vector3(11.0, 0, -8.0), 3, 110.0, "stone_chunk", 3, 5, Vector3(1.6, 3.2, 1.6), 1.7, "brick_fragment", 2)
	add_breakable(15, "chimney", Vector3(-12.0, 0, 7.5), 3, 110.0, "stone_chunk", 3, 5, Vector3(1.6, 3.2, 1.6), 1.7, "brick_fragment", 2)
	add_breakable(16, "chimney", Vector3(12.0, 0, 7.5), 3, 110.0, "stone_chunk", 3, 5, Vector3(1.6, 3.2, 1.6), 1.7, "brick_fragment", 2)
	
	# Tier 4: Industrial Tanks & Abandoned Trucks (copper_wire + electronic_board + induction_motor)
	add_breakable(17, "truck", Vector3(-10.5, 0, -13.0), 4, 150.0, "copper_wire", 4, 5, Vector3(3.2, 2.2, 5.4), 1.6, "electronic_board", 2)
	add_breakable(18, "truck", Vector3(10.5, 0, -13.0), 4, 150.0, "copper_wire", 4, 5, Vector3(3.2, 2.2, 5.4), 1.6, "electronic_board", 2)
	add_breakable(19, "tank", Vector3(-6.0, 0, -14.5), 4, 180.0, "copper_wire", 4, 6, Vector3(2.4, 3.2, 2.4), 1.65, "induction_motor", 1)
	add_breakable(20, "tank", Vector3(6.0, 0, -14.5), 4, 180.0, "scrap_metal", 6, 8, Vector3(2.4, 3.2, 2.4), 1.65, "alloy_shard", 1)
	
	# Hidden Points of Interest
	add_poi("rust_annex", Vector3(18.5, 0, -7.5), "Rail Yard Cache", "electronic_board", 2)
	add_poi("rust_west", Vector3(-16.5, 0, -10.5), "Depot Stash", "rubber_scrap", 3)
	
	# Hostile Patrol Drones
	add_enemy("Rusted Scrap Drone", Vector3(-6.5, 0.2, -11.5), 75.0, 3.1, 10.0, Color(0.85, 0.25, 0.18), "scrap_metal", 4)
	add_enemy("Heavy Tram Warden", Vector3(6.5, 0.2, -12.5), 140.0, 2.8, 14.0, Color(0.95, 0.45, 0.12), "copper_wire", 3, "induction_motor", 1, true)
	
	# Regional Medkits, Regrowing Scrap Piles & Rust Dust Atmosphere
	add_medkit(Vector3(-9.5, 0, -6.0))
	add_medkit(Vector3(9.5, 0, -6.0))
	add_scrap_pile(Vector3(-5.0, 0, 5.5), "scrap_wood")
	add_scrap_pile(Vector3(5.0, 0, 5.5), "scrap_metal")
	add_ambient_particles(Color(0.85, 0.56, 0.30), 0.7)
	set_region_atmosphere(Color(0.32, 0.24, 0.18), Color(0.68, 0.48, 0.32), Color(0.58, 0.42, 0.28), 0.010)
	add_zone_sign(Vector3(-4.2, 0, -16.5), "Rail Loading Dock", Color(1.0, 0.78, 0.25))
	add_jersey_barrier(Vector3(-15.5, 0, -1.5), 90.0)
	add_jersey_barrier(Vector3(15.5, 0, -1.5), 90.0)
	add_boulder(Vector3(-19.5, 0, 4.5), 1.5, Color(0.38, 0.32, 0.28))
	add_boulder(Vector3(19.5, 0, 4.5), 1.5, Color(0.38, 0.32, 0.28))
	
	# East Salvage Annex (gated by Tier 3 Barricade)
	add_breakable(21, "fence", Vector3(16.0, 0, -2.0), 3, 105.0, "scrap_metal", 4, 6, Vector3(0.8, 1.4, 2.4), 1.4)
	add_breakable(22, "crate_large", Vector3(20.5, 0, -4.5), 2, 70.0, "copper_wire", 3, 5, Vector3(1.4, 1.4, 1.4), 1.4)
	add_breakable(23, "tank", Vector3(21.5, 0, 0.5), 4, 160.0, "copper_wire", 4, 6, Vector3(2.0, 2.8, 2.0), 1.4, "induction_motor", 1)
	add_medkit(Vector3(19.5, 0, 2.5))
	add_enemy("Salvage Marauder", Vector3(19.0, 0.2, -2.0), 95.0, 3.3, 12.0, Color(0.92, 0.32, 0.16), "copper_wire", 3)
	
	# Explosive Red Barrels near enemy patrols
	add_explosive_barrel(24, Vector3(-5.0, 0, -11.5))
	add_explosive_barrel(25, Vector3(5.0, 0, -11.5))
