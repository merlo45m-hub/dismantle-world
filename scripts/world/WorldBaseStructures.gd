class_name WorldBaseStructures
extends RefCounted

static func spawn_mesh(parent: Node3D, sid: String, gpos: Vector3, turret_script: Script) -> void:
	if sid == "auto_turret" or sid == "tesla_turret":
		if turret_script != null:
			turret_script.spawn(parent, gpos, sid == "tesla_turret")
	elif sid in ["generator", "storage_crate", "solar_panel", "water_purifier", "greenhouse", "steel_wall", "auto_smelter"]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var mat := StandardMaterial3D.new()
		match sid:
			"auto_smelter":
				bm.size = Vector3(1.2, 1.3, 1.1)
				mat.albedo_color = Palette.PRIMARY
				mat.metallic = 0.68
			"generator":
				bm.size = Vector3(1.1, 0.9, 0.8)
				mat.albedo_color = Palette.WARNING
				mat.metallic = 0.55
			"solar_panel":
				bm.size = Vector3(1.3, 0.25, 1.1)
				mat.albedo_color = Palette.INFO
				mat.metallic = 0.72
			"water_purifier":
				bm.size = Vector3(0.95, 1.1, 0.95)
				mat.albedo_color = Palette.SECONDARY
				mat.metallic = 0.45
			"greenhouse":
				bm.size = Vector3(1.5, 1.2, 1.5)
				mat.albedo_color = Palette.SUCCESS
				mat.metallic = 0.15
			"steel_wall":
				bm.size = Vector3(1.9, 1.5, 0.45)
				mat.albedo_color = Palette.BORDER
				mat.metallic = 0.65
			_:
				bm.size = Vector3(0.95, 0.7, 0.95)
				mat.albedo_color = Palette.METAL_MID
				mat.metallic = 0.35
		mat.roughness = 0.42
		bm.material = mat
		var body := StaticBody3D.new()
		body.name = "BaseStruct_%s" % sid
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = Vector3(gpos.x, bm.size.y * 0.5, gpos.z)
		mi.mesh = bm
		mi.visibility_range_end = 75.0
		body.add_child(mi)
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = bm.size
		col.shape = shape
		body.add_child(col)
		parent.add_child(body)

static func bind_region(region: Node3D) -> void:
	var bs = region.get_node_or_null("/root/BaseSystem")
	var wp = region.get_node_or_null("/root/WorldProgression")
	if bs == null:
		return
	var reg: int = int(wp.current_region) if wp != null else 1
	var bid: String = "base_r%d" % reg
	var turret_script = load("res://scripts/combat/BaseTurret.gd")
	if bs.bases.has(bid):
		for s in bs.bases[bid].get("structures", []):
			var sid: String = str(s.get("id", ""))
			var p_arr: Array = s.get("pos", [0.0, 0.0, 0.0])
			spawn_mesh(region, sid, Vector3(float(p_arr[0]), float(p_arr[1]), float(p_arr[2])), turret_script)
	var on_placed := func(placed_bid: String, sid: String, gpos: Vector3):
		if not is_instance_valid(region) or not region.is_inside_tree() or placed_bid != bid:
			return
		spawn_mesh(region, sid, gpos, turret_script)
	bs.structure_placed.connect(on_placed)
	region.tree_exiting.connect(func():
		if is_instance_valid(bs) and bs.structure_placed.is_connected(on_placed):
			bs.structure_placed.disconnect(on_placed)
	)
