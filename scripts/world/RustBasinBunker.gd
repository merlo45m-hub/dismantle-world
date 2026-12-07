extends RegionBuilder

func _ready() -> void:
	setup_post_processing()

	# Enclosed subterranean industrial bunker atmosphere (GLES3 shadowless strips)
	set_region_atmosphere(
		Color(0.05, 0.055, 0.068),
		Color(0.11, 0.10, 0.095),
		Color(0.08, 0.085, 0.095),
		0.012
	)

	# 24m x 20m bunker slab + enclosed 3.8m walls + structural ceiling beams
	add_floor(Vector3(24.0, 1.0, 20.0), Vector3(0, -0.5, 0), Palette.SURFACE)
	add_perimeter_walls(12.0, 10.0, 0.0, Palette.SURFACE_RAISED, 3.8)
	for bz in [-6.0, 0.0, 6.0]:
		var beam := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(23.6, 0.35, 0.6)
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Palette.BORDER
		bmat.metallic = 0.55
		bmat.roughness = 0.5
		bm.material = bmat
		beam.mesh = bm
		beam.position = Vector3(0, 3.65, bz)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(beam)

	# Two shadowless warm ceiling strips (within GLES3 light budget)
	for lz in [-3.5, 3.5]:
		var strip := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(4.5, 0.12, 0.35)
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Palette.ACCENT
		smat.emission_enabled = true
		smat.emission = Palette.ACCENT
		smat.emission_energy_multiplier = 1.6
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.material = smat
		strip.mesh = sm
		strip.position = Vector3(0, 3.45, lz)
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(strip)

		var light := OmniLight3D.new()
		light.light_color = Palette.ACCENT
		light.light_energy = 1.15
		light.omni_range = 12.0
		light.shadow_enabled = false
		light.position = Vector3(0, 3.1, lz)
		add_child(light)

	# Exit hatch back to Rust Basin East Salvage Annex
	add_subzone_portal(
		Vector3(0.0, 0.0, 7.8),
		"rust_basin_bunker",
		"res://scenes/world/rust_basin.tscn",
		"EXIT HATCH -> RUST BASIN",
		true,
		1
	)

	# Interior Bunker Breakables (IDs 1-6, scoped to sub_rust_basin_bunker_* bitset)
	add_breakable(1, "crate_large", Vector3(-6.5, 0, 2.5), 2, 70.0, "scrap_metal", 4, 6, Vector3(1.4, 1.4, 1.4), 1.35, "rubber_scrap", 2)
	add_breakable(2, "crate_large", Vector3(6.5, 0, 2.5), 2, 70.0, "copper_wire", 3, 5, Vector3(1.4, 1.4, 1.4), 1.35)
	add_breakable(3, "dumpster", Vector3(-7.5, 0, -2.5), 3, 110.0, "scrap_metal", 5, 7, Vector3(2.0, 1.5, 1.3), 1.35, "electronic_board", 2)
	add_breakable(4, "engine_block", Vector3(7.0, 0, -3.0), 4, 165.0, "copper_wire", 4, 6, Vector3(2.0, 1.6, 2.0), 1.45, "alloy_shard", 1)
	add_breakable(5, "tank", Vector3(0.0, 0, -6.5), 4, 185.0, "electronic_board", 3, 5, Vector3(2.2, 2.8, 2.2), 1.5, "induction_motor", 1)
	add_explosive_barrel(6, Vector3(-2.8, 0, -2.0))

	# High-value bunker blueprint cache + medkit
	add_poi("rust_bunker_core", Vector3(0.0, 0, -8.2), "Sub-Level Core Cache", "electronic_board", 3)
	add_medkit(Vector3(8.5, 0, 5.5))

	# Close-quarters bunker security
	add_enemy("Bunker Turret", Vector3(-5.5, 0.2, -5.5), 110.0, 2.4, 13.0, Palette.INFO, "electronic_board", 2, "", 0, false, true, false)
	add_enemy("Hazmat Lurker", Vector3(5.0, 0.2, -1.5), 105.0, 3.4, 14.0, Palette.WARNING, "copper_wire", 3)

	add_zone_sign(Vector3(0.0, 0, -9.2), "SUB-LEVEL 01: MAINTENANCE BUNKER", Palette.ACCENT)
	WorldBatcher.apply_distance_lod(self, 65.0, 100.0)
