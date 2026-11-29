extends RegionBuilder

func _ready() -> void:
	# Deep ocean teal water surface beneath platforms
	add_water_plane(Vector2(180, 180), -1.1, Color(0.08, 0.28, 0.34))
	
	# Main raised rusted steel dock platforms + perimeter safety curb
	add_floor(Vector3(46, 1, 50), Vector3(0, -0.5, -2), Color(0.16, 0.22, 0.27))
	add_perimeter_walls(22.5, 24.5, -2.0, Color(0.28, 0.34, 0.38), 1.1)
	add_road_strip(Vector3(0, 0, -4.0), Vector2(3.8, 34.0), Color(0.11, 0.17, 0.22))
	add_streetlamp(Vector3(-3.0, 0, 2.0), Color(0.25, 0.92, 0.78))
	add_streetlamp(Vector3(3.0, 0, 2.0), Color(0.25, 0.92, 0.78))
	add_streetlamp(Vector3(-3.0, 0, -10.0), Color(0.25, 0.92, 0.78))
	add_streetlamp(Vector3(3.0, 0, -10.0), Color(0.25, 0.92, 0.78))
	
	# Submerged corporate towers & cranes
	add_landmark("tower", Vector3(-24, -4.0, -18), 30.0, 4.2)
	add_landmark("tower", Vector3(24, -5.0, -14), -45.0, 4.5)
	add_landmark("depot", Vector3(-26, -3.5, 10), 90.0, 3.8)
	add_landmark("catwalk_cross", Vector3(-14, 0, -6), 0.0, 2.2)
	add_landmark("catwalk_cross", Vector3(14, 0, -6), 0.0, 2.2)
	
	# Salvage Workbench near dock arrival
	add_crafting_bench(Vector3(5.0, 0, 8.0), "Drydock Salvage Bench")
	
	# Regional Link Tower
	add_link_tower(Vector3(-12.0, 0, 5.0), 2, "Drydock Relay Tower")
	
	# Return Tram -> Region 1 (Rust Basin)
	add_transport_hub(Vector3(-8.0, 0, 13.0), 1, "Return Rail Tram -> Rust Basin", Color(0.95, 0.72, 0.10))
	
	# Sealed Cargo Submersible -> Region 3 (Crater Colony)
	add_transport_hub(Vector3(0, 0, -19.0), 3, "Cargo Submersible -> Crater Colony", Color(1.0, 0.38, 0.08))
	
	# Tier 4 Breakables: Submerged Cargo, Pumps, Tanks (titanium_plate, copper_wire, hydraulic_pump)
	add_breakable(1, "conveyor", Vector3(-5.0, 0, 2.0), 4, 130.0, "titanium_plate", 3, 5, Vector3(1.8, 1.2, 1.8), 1.4)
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
	add_enemy("Flooded Stalker", Vector3(-7.0, 0.2, -5.0), 135.0, 3.6, 15.0, Color(0.18, 0.85, 0.65), "titanium_plate", 4)
	add_enemy("Drydock Sentinel", Vector3(7.0, 0.2, -13.0), 210.0, 3.2, 18.0, Color(0.15, 0.65, 0.95), "hydraulic_pump", 2, "ceramic_turbine", 1, true)
	
	# Regional Medkits & Sea Mist Atmosphere
	add_medkit(Vector3(-8.0, 0, 1.0))
	add_medkit(Vector3(8.5, 0, -9.0))
	add_ambient_particles(Color(0.35, 0.88, 0.92), 0.9)
	
	# West Drydock Vault (gated by Tier 5 Bulkhead Fence)
	add_breakable(10, "fence", Vector3(-14.5, 0, -2.0), 5, 190.0, "titanium_plate", 4, 6, Vector3(0.8, 1.4, 2.4), 1.4)
	add_breakable(11, "conveyor", Vector3(-18.5, 0, -5.0), 4, 150.0, "hydraulic_pump", 3, 4, Vector3(1.8, 1.2, 1.8), 1.4)
	add_breakable(12, "tank", Vector3(-18.5, 0, 1.0), 5, 240.0, "titanium_plate", 5, 7, Vector3(2.0, 2.8, 2.0), 1.4, "ceramic_turbine", 1)
	add_explosive_barrel(13, Vector3(-4.0, 0, -5.0))
	add_medkit(Vector3(-17.5, 0, 3.5))
	add_enemy("Drydock Bruiser", Vector3(-17.5, 0.2, -2.0), 165.0, 3.4, 16.0, Color(0.12, 0.78, 0.88), "hydraulic_pump", 2)
	add_enemy("Plasma Watcher", Vector3(14.5, 0.2, -8.5), 110.0, 2.4, 12.0, Color(1.0, 0.35, 0.25), "electronic_board", 2, "", 0, false, true)
	add_enemy("Rust Exploder", Vector3(6.5, 0.2, -5.0), 45.0, 3.6, 22.0, Color(1.0, 0.45, 0.12), "scrap_metal", 3, "", 0, false, false, true)
	add_scrap_pile(Vector3(-4.0, 0, 5.0), "scrap_metal")
	add_scrap_pile(Vector3(4.0, 0, 5.0), "scrap_wood")
	set_region_atmosphere(Color(0.14, 0.26, 0.34), Color(0.30, 0.52, 0.58), Color(0.22, 0.42, 0.48), 0.014)
	add_zone_sign(Vector3(-4.5, 0, -17.0), "Flooded Pumpyard", Color(0.32, 0.92, 1.0))
	add_jersey_barrier(Vector3(-14.5, 0, 1.5), 90.0)
	add_boulder(Vector3(-20.0, 0, -12.0), 1.6, Color(0.24, 0.32, 0.36))
	add_boulder(Vector3(20.0, 0, -12.0), 1.6, Color(0.24, 0.32, 0.36))
