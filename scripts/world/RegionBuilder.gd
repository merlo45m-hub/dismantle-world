class_name RegionBuilder
extends Node3D

const MODELS: Dictionary = {
	"crate_small": "res://assets/models/props/crate_small.glb",
	"crate_large": "res://assets/models/props/crate_large.glb",
	"fence": "res://assets/models/props/fence_industrial.glb",
	"chimney": "res://assets/models/props/chimney_brick.glb",
	"tank": "res://assets/models/props/tank_industrial.glb",
	"truck": "res://assets/models/props/truck_abandoned.glb",
	"tire": "res://assets/models/props/debris_tire.glb",
	"catwalk": "res://assets/models/props/catwalk_straight.glb",
	"catwalk_cross": "res://assets/models/props/catwalk_cross.glb",
	"conveyor": "res://assets/models/props/conveyor_unit.glb",
	"depot": "res://assets/models/props/building_depot.glb",
	"reactor": "res://assets/models/props/building_reactor.glb",
	"tower": "res://assets/models/props/building_tower.glb",
	"dumpster": "res://assets/models/props/dumpster.glb",
	"barrier_hazard": "res://assets/models/props/barrier_hazard.glb",
	"cone_hazard": "res://assets/models/props/cone_hazard.glb",
	"engine_block": "res://assets/models/props/engine_block.glb",
	"palm_tree": "res://assets/models/custom/palm_tree.glb",
	"lifeguard_tower": "res://assets/models/custom/lifeguard_tower.glb",
	"beach_house_pink": "res://assets/models/custom/beach_house_pink.glb",
	"beach_house_yellow": "res://assets/models/custom/beach_house_yellow.glb",
	"beach_house_dark": "res://assets/models/custom/beach_house_dark.glb",
	"ferris_wheel": "res://assets/models/custom/ferris_wheel.glb",
	"beach_umbrella": "res://assets/models/custom/beach_umbrella.glb",
	"surfboard": "res://assets/models/custom/surfboard.glb",
	"pier_piling": "res://assets/models/custom/pier_piling.glb",
	"breakable_beach_umbrella": "res://assets/models/custom/breakable_beach_umbrella.glb",
	"breakable_surfboard": "res://assets/models/custom/breakable_surfboard.glb",
	"breakable_pier_piling": "res://assets/models/custom/breakable_pier_piling.glb"
}

const CUSTOM_MODEL_KEYS: Array = [
	"palm_tree", "lifeguard_tower", "beach_house_pink", "beach_house_yellow",
	"beach_house_dark", "ferris_wheel", "beach_umbrella", "surfboard", "pier_piling",
	"breakable_beach_umbrella", "breakable_surfboard", "breakable_pier_piling"
]

const PROP_PALETTE: Dictionary = {
	"crate_small": Palette.METAL_MID,
	"crate_large": Palette.BORDER,
	"fence": Palette.METAL_MID,
	"chimney": Palette.TEXT_MUTED,
	"tank": Palette.METAL_MID,
	"truck": Palette.METAL_MID,
	"tire": Palette.SURFACE_RAISED,
	"catwalk": Palette.METAL_MID,
	"catwalk_cross": Palette.METAL_MID,
	"conveyor": Palette.BORDER,
	"depot": Palette.BORDER,
	"reactor": Palette.TEXT_MUTED,
	"tower": Palette.TEXT_MUTED,
	"dumpster": Palette.METAL_MID,
	"barrier_hazard": Palette.WARNING,
	"cone_hazard": Palette.PRIMARY,
	"engine_block": Palette.BORDER,
	"palm_tree": Palette.SECONDARY,
	"lifeguard_tower": Palette.PRIMARY
}

var _mat_cache: Dictionary = {}

func _get_prop_material(model_key: String, metallic_override: float = -1.0) -> StandardMaterial3D:
	var cache_key = "%s_%.2f" % [model_key, metallic_override]
	if _mat_cache.has(cache_key):
		return _mat_cache[cache_key]
	var mat = StandardMaterial3D.new()
	mat.albedo_color = PROP_PALETTE.get(model_key, Palette.METAL_MID)
	mat.roughness = 0.58
	if metallic_override >= 0.0:
		mat.metallic = metallic_override
	elif model_key in ["tank", "fence", "conveyor", "catwalk", "catwalk_cross", "dumpster", "engine_block"]:
		mat.metallic = 0.38
	else:
		mat.metallic = 0.08
	_mat_cache[cache_key] = mat
	return mat

func _apply_prop_palette(root_node: Node, model_key: String) -> void:
	if model_key in CUSTOM_MODEL_KEYS:
		return
	var mat = _get_prop_material(model_key)
	for child in root_node.find_children("*", "MeshInstance3D", true, false):
		var mi = child as MeshInstance3D
		if mi != null:
			mi.material_override = mat

func add_floor(size: Vector3, pos: Vector3, color: Color) -> StaticBody3D:
	var body = StaticBody3D.new()
	body.position = pos
	var col = CollisionShape3D.new()
	var box_s = BoxShape3D.new()
	box_s.size = size
	col.shape = box_s
	body.add_child(col)
	
	var mi = MeshInstance3D.new()
	var box_m = BoxMesh.new()
	box_m.size = size
	
	if ResourceLoader.exists("res://assets/shaders/ground_grid.gdshader"):
		var smat = ShaderMaterial.new()
		smat.shader = load("res://assets/shaders/ground_grid.gdshader")
		smat.set_shader_parameter("base_color", color)
		smat.set_shader_parameter("alt_color", color.lightened(0.08))
		smat.set_shader_parameter("line_color", Palette.BORDER)
		smat.set_shader_parameter("tile_size", 3.5)
		box_m.material = smat
	else:
		var mat = StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.75
		box_m.material = mat
	mi.mesh = box_m
	body.add_child(mi)
	add_child(body)
	return body

func add_water_plane(size: Vector2, y_level: float, color: Color) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	mi.position = Vector3(0, y_level, 0)
	var plane = PlaneMesh.new()
	plane.size = size
	if ResourceLoader.exists("res://assets/shaders/water_shimmer.gdshader"):
		var smat = ShaderMaterial.new()
		smat.shader = load("res://assets/shaders/water_shimmer.gdshader")
		smat.set_shader_parameter("deep_color", color.darkened(0.18))
		smat.set_shader_parameter("foam_color", color.lightened(0.28))
		plane.material = smat
	else:
		var mat = StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.22
		mat.metallic = 0.18
		plane.material = mat
	mi.mesh = plane
	add_child(mi)
	return mi

func add_road_strip(pos: Vector3, size: Vector2, color: Color = Palette.SURFACE) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	mi.position = Vector3(pos.x, 0.02, pos.z)
	var plane = PlaneMesh.new()
	plane.size = size
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.92
	plane.material = mat
	mi.mesh = plane
	var stripe_mat = StandardMaterial3D.new()
	stripe_mat.albedo_color = Palette.ACCENT
	var stripe_mesh = BoxMesh.new()
	stripe_mesh.size = Vector3(0.20, 0.02, 1.4)
	stripe_mesh.material = stripe_mat
	var z_pos: float = -size.y * 0.42
	while z_pos <= size.y * 0.42:
		var sm = MeshInstance3D.new()
		sm.mesh = stripe_mesh
		sm.position = Vector3(0, 0.015, z_pos)
		mi.add_child(sm)
		z_pos += 3.2
	add_child(mi)
	return mi

func add_streetlamp(pos: Vector3, glow_color: Color = Palette.ACCENT) -> Node3D:
	var root = Node3D.new()
	root.position = pos
	
	var pole = MeshInstance3D.new()
	var pm = CylinderMesh.new()
	pm.top_radius = 0.07
	pm.bottom_radius = 0.12
	pm.height = 4.0
	var pmat = StandardMaterial3D.new()
	pmat.albedo_color = Palette.BORDER
	pmat.metallic = 0.5
	pm.material = pmat
	pole.mesh = pm
	pole.position = Vector3(0, 2.0, 0)
	root.add_child(pole)
	
	var bulb = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = Vector3(0.55, 0.16, 0.30)
	var bmat = StandardMaterial3D.new()
	bmat.albedo_color = glow_color
	bmat.emission_enabled = true
	bmat.emission = glow_color
	bmat.emission_energy_multiplier = 0.85
	bm.material = bmat
	bulb.mesh = bm
	bulb.position = Vector3(0, 4.05, 0)
	root.add_child(bulb)
	
	var light = OmniLight3D.new()
	light.name = "OmniLight3D"
	light.light_color = glow_color
	light.light_energy = 0.85
	light.omni_range = 4.2
	light.omni_attenuation = 1.4
	light.shadow_enabled = false
	light.position = Vector3(0, 3.8, 0)
	root.add_child(light)
	
	add_child(root)
	return root

func add_landmark(model_key: String, pos: Vector3, rot_y_deg: float = 0.0, scale_f: float = 2.5) -> Node3D:
	var path: String = MODELS.get(model_key, "")
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var packed = load(path) as PackedScene
	if packed == null:
		return null
	var inst = packed.instantiate() as Node3D
	inst.position = pos
	inst.rotation_degrees.y = rot_y_deg
	inst.scale = Vector3.ONE * scale_f
	_apply_prop_palette(inst, model_key)
	add_child(inst)
	return inst

func add_breakable(
	obj_id: int,
	model_key: String,
	pos: Vector3,
	tier: int,
	hp: float,
	drop_id: String,
	min_amt: int,
	max_amt: int,
	col_size: Vector3 = Vector3(1.2, 1.2, 1.2),
	model_scale: float = 1.2,
	bonus_id: String = "",
	bonus_amt: int = 0,
	medkit_drop: bool = false
) -> BreakableObject:
	var b = BreakableObject.new()
	b.name = "Breakable_%d" % obj_id
	b.object_id = obj_id
	b.hardness_tier = tier
	b.max_health = hp
	b.drop_item_id = drop_id
	b.drop_amount_min = min_amt
	b.drop_amount_max = max_amt
	b.bonus_drop_item_id = bonus_id
	b.bonus_drop_amount = bonus_amt
	b.drops_medkit_on_break = medkit_drop
	b.position = pos
	
	var col = CollisionShape3D.new()
	var box_s = BoxShape3D.new()
	box_s.size = col_size
	col.shape = box_s
	col.position = Vector3(0, col_size.y * 0.5, 0)
	b.add_child(col)
	
	var holder = Node3D.new()
	holder.name = "Model"
	var path: String = MODELS.get(model_key, "")
	if not path.is_empty() and ResourceLoader.exists(path):
		var packed = load(path) as PackedScene
		if packed != null:
			var inst = packed.instantiate() as Node3D
			inst.scale = Vector3.ONE * model_scale
			_apply_prop_palette(inst, model_key)
			holder.add_child(inst)
	b.add_child(holder)
	b.mesh_path = NodePath("Model")
	
	add_child(b)
	return b

func _make_world_label(text: String, y_offset: float, color: Color) -> Label3D:
	var lbl = Label3D.new()
	lbl.text = text
	lbl.position = Vector3(0, y_offset, 0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 36
	lbl.outline_size = 10
	lbl.modulate = color
	lbl.no_depth_test = true
	return lbl

func add_crafting_bench(pos: Vector3, title: String) -> CraftingBench:
	var bench = CraftingBench.new()
	bench.name = "CraftingBench"
	bench.bench_title = title
	bench.position = pos
	
	var col = CollisionShape3D.new()
	var cyl = CylinderShape3D.new()
	cyl.radius = 2.6
	cyl.height = 2.0
	col.shape = cyl
	col.position = Vector3(0, 1.0, 0)
	bench.add_child(col)
	
	# Ground safety pad
	var pad = MeshInstance3D.new()
	var pmesh = CylinderMesh.new()
	pmesh.top_radius = 2.1
	pmesh.bottom_radius = 2.2
	pmesh.height = 0.12
	var pmat = StandardMaterial3D.new()
	pmat.albedo_color = Palette.BORDER
	pmesh.material = pmat
	pad.mesh = pmesh
	pad.position = Vector3(0, 0.06, 0)
	bench.add_child(pad)
	
	# Workbench table + anvil top
	var base_m = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(1.8, 0.9, 1.1)
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Palette.METAL_MID
	box.material = mat
	base_m.mesh = box
	base_m.position = Vector3(0, 0.45, 0)
	bench.add_child(base_m)
	
	var beacon = MeshInstance3D.new()
	var orb = SphereMesh.new()
	orb.radius = 0.28
	var bmat = StandardMaterial3D.new()
	bmat.albedo_color = Palette.ACCENT
	bmat.emission_enabled = true
	bmat.emission = Palette.ACCENT
	bmat.emission_energy_multiplier = 0.85
	orb.material = bmat
	beacon.mesh = orb
	beacon.position = Vector3(0, 1.35, 0)
	bench.add_child(beacon)
	
	bench.add_child(_make_world_label("WORKBENCH\n[UPGRADE / REST]", 2.4, Palette.TEXT))
	add_child(bench)
	add_campfire(pos + Vector3(-1.8, 0.0, 0.85))
	return bench

func add_transport_hub(pos: Vector3, target_region: int, title: String, beacon_color: Color) -> TransportHub:
	var hub = TransportHub.new()
	hub.name = "TransportHub_%d" % target_region
	hub.target_region = target_region
	hub.hub_title = title
	hub.position = pos
	hub.collision_layer = 4
	hub.collision_mask = 2
	
	var col = CollisionShape3D.new()
	var cyl = CylinderShape3D.new()
	cyl.radius = 3.5
	cyl.height = 2.2
	col.shape = cyl
	col.position = Vector3(0, 1.1, 0)
	hub.add_child(col)
	
	var pad = MeshInstance3D.new()
	var pmesh = CylinderMesh.new()
	pmesh.top_radius = 2.8
	pmesh.bottom_radius = 3.1
	pmesh.height = 0.28
	var pmat = StandardMaterial3D.new()
	pmat.albedo_color = Palette.BORDER
	pmat.metallic = 0.3
	pmesh.material = pmat
	pad.mesh = pmesh
	pad.position = Vector3(0, 0.14, 0)
	hub.add_child(pad)
	
	var pillar = MeshInstance3D.new()
	var cmesh = CylinderMesh.new()
	cmesh.top_radius = 0.24
	cmesh.bottom_radius = 0.38
	cmesh.height = 3.4
	var bmat = StandardMaterial3D.new()
	bmat.albedo_color = beacon_color
	bmat.emission_enabled = true
	bmat.emission = beacon_color
	bmat.emission_energy_multiplier = 0.85
	cmesh.material = bmat
	pillar.mesh = cmesh
	pillar.position = Vector3(0, 1.7, 0)
	hub.add_child(pillar)
	
	hub.add_child(_make_world_label(title.to_upper(), 4.1, Palette.TEXT))
	add_child(hub)
	return hub

func add_enemy(
	e_name: String,
	pos: Vector3,
	hp: float,
	speed: float,
	dmg: float,
	color: Color,
	drop_id: String,
	drop_amt: int,
	bonus_id: String = "",
	bonus_amt: int = 0,
	is_boss: bool = false,
	is_ranged: bool = false,
	is_exploder: bool = false
) -> EnemyUnit:
	var e = EnemyUnit.new()
	e.name = e_name.replace(" ", "_")
	e.enemy_name = e_name
	e.max_health = hp
	e.move_speed = speed
	e.attack_damage = dmg
	e.drop_item_id = drop_id
	e.drop_amount = drop_amt
	e.bonus_drop_item_id = bonus_id
	e.bonus_drop_amount = bonus_amt
	e.is_boss = is_boss
	e.is_ranged = is_ranged
	e.is_exploder = is_exploder
	e.position = pos
	if is_boss:
		e.scale = Vector3(1.28, 1.28, 1.28)
	
	var col = CollisionShape3D.new()
	var cap = CapsuleShape3D.new()
	cap.radius = 0.48
	cap.height = 1.5
	col.shape = cap
	col.position = Vector3(0, 0.75, 0)
	e.add_child(col)
	
	# Stylized multi-part Scrap Bot chassis + glowing visor
	var body_root = MeshInstance3D.new()
	body_root.name = "MeshInstance3D"
	var hull = BoxMesh.new()
	hull.size = Vector3(0.95, 0.85, 0.85)
	var hull_mat = StandardMaterial3D.new()
	hull_mat.albedo_color = color.darkened(0.25)
	hull_mat.metallic = 0.5
	hull_mat.roughness = 0.45
	hull.material = hull_mat
	body_root.mesh = hull
	body_root.position = Vector3(0, 0.95, 0)
	e.add_child(body_root)
	
	var visor = MeshInstance3D.new()
	var vmesh = BoxMesh.new()
	vmesh.size = Vector3(0.72, 0.22, 0.14)
	var vmat = StandardMaterial3D.new()
	vmat.albedo_color = color.lightened(0.3)
	vmat.emission_enabled = true
	vmat.emission = color
	vmat.emission_energy_multiplier = 0.85
	vmesh.material = vmat
	visor.mesh = vmesh
	visor.position = Vector3(0, 0.15, 0.42)
	body_root.add_child(visor)
	
	# Legs
	for x_off in [-0.28, 0.28]:
		var leg = MeshInstance3D.new()
		var lmesh = CylinderMesh.new()
		lmesh.top_radius = 0.12
		lmesh.bottom_radius = 0.14
		lmesh.height = 0.55
		lmesh.material = hull_mat
		leg.mesh = lmesh
		leg.position = Vector3(x_off, -0.62, 0)
		body_root.add_child(leg)
	
	# Distinct 3D Archetype Silhouettes
	if is_exploder:
		var drum = MeshInstance3D.new()
		var dmesh = CylinderMesh.new()
		dmesh.top_radius = 0.26
		dmesh.bottom_radius = 0.26
		dmesh.height = 0.62
		var dmat = StandardMaterial3D.new()
		dmat.albedo_color = Palette.PRIMARY
		dmat.emission_enabled = true
		dmat.emission = Palette.PRIMARY
		dmat.emission_energy_multiplier = 0.85
		dmesh.material = dmat
		drum.mesh = dmesh
		drum.position = Vector3(0, 0.15, -0.45)
		body_root.add_child(drum)
	if is_ranged:
		for sx in [-0.56, 0.56]:
			var wing = MeshInstance3D.new()
			var wmesh = BoxMesh.new()
			wmesh.size = Vector3(0.20, 0.52, 0.45)
			wmesh.material = hull_mat
			wing.mesh = wmesh
			wing.position = Vector3(sx, 0.12, -0.08)
			body_root.add_child(wing)
	if is_boss:
		for px in [-0.62, 0.62]:
			var pauldron = MeshInstance3D.new()
			var pmesh = BoxMesh.new()
			pmesh.size = Vector3(0.32, 0.36, 0.65)
			pmesh.material = vmat
			pauldron.mesh = pmesh
			pauldron.position = Vector3(px, 0.40, 0.0)
			body_root.add_child(pauldron)
	
	add_child(e)
	return e

func add_link_tower(pos: Vector3, region_id: int, title: String) -> LinkTower:
	var tower = LinkTower.new()
	tower.name = "LinkTower"
	tower.region_id = region_id
	tower.tower_name = title
	tower.position = pos
	
	var col = CollisionShape3D.new()
	var cyl = CylinderShape3D.new()
	cyl.radius = 2.8
	cyl.height = 2.4
	col.shape = cyl
	col.position = Vector3(0, 1.2, 0)
	tower.add_child(col)
	
	# Steel antenna spire
	var spire = MeshInstance3D.new()
	var smesh = CylinderMesh.new()
	smesh.top_radius = 0.14
	smesh.bottom_radius = 0.45
	smesh.height = 4.6
	var smat = StandardMaterial3D.new()
	smat.albedo_color = Palette.BORDER
	smat.metallic = 0.55
	smesh.material = smat
	spire.mesh = smesh
	spire.position = Vector3(0, 2.3, 0)
	tower.add_child(spire)
	
	# Signal orb beacon
	var orb = MeshInstance3D.new()
	var omesh = SphereMesh.new()
	omesh.radius = 0.42
	var bmat = StandardMaterial3D.new()
	bmat.albedo_color = Palette.DANGER
	bmat.emission_enabled = true
	bmat.emission = Palette.DANGER
	bmat.emission_energy_multiplier = 0.85
	omesh.material = bmat
	orb.mesh = omesh
	orb.position = Vector3(0, 4.8, 0)
	tower.add_child(orb)
	
	var lbl = _make_world_label(title.to_upper(), 5.8, Palette.TEXT)
	tower.add_child(lbl)
	
	var light = OmniLight3D.new()
	light.name = "OmniLight3D"
	light.light_color = Palette.DANGER
	light.light_energy = 0.85
	light.omni_range = 4.5
	light.omni_attenuation = 1.3
	light.shadow_enabled = false
	light.position = Vector3(0, 4.8, 0)
	tower.add_child(light)
	
	tower.setup_visual_refs(bmat, lbl, light)
	
	add_child(tower)
	return tower

func add_perimeter_walls(half_w: float, half_d: float, center_z: float, wall_color: Color, height: float = 1.6) -> void:
	var mat = StandardMaterial3D.new()
	mat.albedo_color = wall_color
	mat.roughness = 0.85
	mat.metallic = 0.2
	
	var segments = [
		{"pos": Vector3(0, height * 0.5, center_z - half_d), "size": Vector3(half_w * 2.0, height, 0.8)},
		{"pos": Vector3(0, height * 0.5, center_z + half_d), "size": Vector3(half_w * 2.0, height, 0.8)},
		{"pos": Vector3(-half_w, height * 0.5, center_z), "size": Vector3(0.8, height, half_d * 2.0)},
		{"pos": Vector3(half_w, height * 0.5, center_z), "size": Vector3(0.8, height, half_d * 2.0)}
	]
	for seg in segments:
		var body = StaticBody3D.new()
		body.position = seg["pos"]
		var col = CollisionShape3D.new()
		var bs = BoxShape3D.new()
		bs.size = seg["size"]
		col.shape = bs
		body.add_child(col)
		var mi = MeshInstance3D.new()
		var bm = BoxMesh.new()
		bm.size = seg["size"]
		bm.material = mat
		mi.mesh = bm
		body.add_child(mi)
		add_child(body)

func add_medkit(pos: Vector3) -> void:
	LootPickup.spawn_loot(self, Vector3(pos.x, 0.55, pos.z), "medkit", 1)

func add_scrap_pile(pos: Vector3, drop_id: String = "scrap_metal") -> BreakableObject:
	var b = BreakableObject.new()
	b.name = "ScrapPile"
	b.hardness_tier = 1
	b.max_health = 18.0
	b.drop_item_id = drop_id
	b.drop_amount_min = 2
	b.drop_amount_max = 3
	b.regrow_on_hop = true
	b.position = pos
	
	var col = CollisionShape3D.new()
	var bs = BoxShape3D.new()
	bs.size = Vector3(1.1, 0.7, 1.1)
	col.shape = bs
	col.position = Vector3(0, 0.35, 0)
	b.add_child(col)
	
	var holder = Node3D.new()
	holder.name = "Model"
	var mi = MeshInstance3D.new()
	var pm = PrismMesh.new()
	pm.size = Vector3(1.0, 0.6, 1.0)
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Palette.METAL_MID
	mat.roughness = 0.85
	pm.material = mat
	mi.mesh = pm
	mi.position = Vector3(0, 0.3, 0)
	holder.add_child(mi)
	b.add_child(holder)
	b.mesh_path = NodePath("Model")
	
	add_child(b)
	return b

func add_poi(poi_id: String, pos: Vector3, title: String, reward_id: String, reward_amt: int) -> PointOfInterest:
	var poi = PointOfInterest.new()
	poi.name = "POI_%s" % poi_id
	poi.poi_id = poi_id
	poi.poi_title = title
	poi.reward_item_id = reward_id
	poi.reward_amount = reward_amt
	poi.position = pos
	
	var col = CollisionShape3D.new()
	var cyl = CylinderShape3D.new()
	cyl.radius = 2.4
	cyl.height = 2.0
	col.shape = cyl
	col.position = Vector3(0, 1.0, 0)
	poi.add_child(col)
	
	var lockbox = MeshInstance3D.new()
	var lb_mesh = BoxMesh.new()
	lb_mesh.size = Vector3(1.1, 0.65, 0.85)
	var lb_mat = StandardMaterial3D.new()
	lb_mat.albedo_color = Palette.SURFACE_RAISED
	lb_mat.metallic = 0.55
	lb_mat.roughness = 0.4
	lb_mesh.material = lb_mat
	lockbox.mesh = lb_mesh
	lockbox.position = Vector3(0, 0.32, 0)
	poi.add_child(lockbox)
	
	var mast = MeshInstance3D.new()
	var mm = CylinderMesh.new()
	mm.top_radius = 0.04
	mm.bottom_radius = 0.05
	mm.height = 0.85
	mm.material = lb_mat
	mast.mesh = mm
	mast.position = Vector3(0.32, 1.0, -0.22)
	poi.add_child(mast)
	
	var orb = MeshInstance3D.new()
	var sm = SphereMesh.new()
	sm.radius = 0.22
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Palette.ACCENT
	mat.emission_enabled = true
	mat.emission = Palette.ACCENT
	mat.emission_energy_multiplier = 0.85
	sm.material = mat
	orb.mesh = sm
	orb.position = Vector3(0.32, 1.50, -0.22)
	poi.add_child(orb)
	poi.set_beacon(orb)
	
	add_child(poi)
	return poi

func set_region_atmosphere(sky_top: Color, horizon: Color, fog_color: Color, fog_density: float = 0.005) -> WorldEnvironment:
	var we: WorldEnvironment = WorldEnvironment.new()
	we.name = "RegionAtmosphere"
	var env: Environment = Environment.new()
	var sky: Sky = Sky.new()
	var mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	mat.sky_top_color = sky_top
	mat.sky_horizon_color = horizon
	mat.ground_bottom_color = sky_top
	mat.ground_horizon_color = horizon
	sky.sky_material = mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Palette.METAL_MID
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_light_color = fog_color
	env.fog_density = min(fog_density, 0.005)
	we.environment = env
	add_child(we)
	return we

func add_explosive_barrel(obj_id: int, pos: Vector3) -> BreakableObject:
	var b = BreakableObject.new()
	b.name = "ExplosiveBarrel_%d" % obj_id
	b.object_id = obj_id
	b.hardness_tier = 1
	b.max_health = 25.0
	b.drop_item_id = "scrap_metal"
	b.drop_amount_min = 1
	b.drop_amount_max = 2
	b.explosive_on_break = true
	b.position = pos
	
	var col = CollisionShape3D.new()
	var cyl = CylinderShape3D.new()
	cyl.radius = 0.55
	cyl.height = 1.3
	col.shape = cyl
	col.position = Vector3(0, 0.65, 0)
	b.add_child(col)
	
	var holder = Node3D.new()
	holder.name = "Model"
	var mi = MeshInstance3D.new()
	var cm = CylinderMesh.new()
	cm.top_radius = 0.45
	cm.bottom_radius = 0.45
	cm.height = 1.2
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Palette.DANGER
	mat.roughness = 0.45
	mat.metallic = 0.35
	cm.material = mat
	mi.mesh = cm
	mi.position = Vector3(0, 0.6, 0)
	holder.add_child(mi)
	b.add_child(holder)
	b.mesh_path = NodePath("Model")
	
	add_child(b)
	return b

func add_ambient_particles(color: Color, speed: float = 0.8) -> CPUParticles3D:
	var p = CPUParticles3D.new()
	p.name = "AmbientParticles"
	p.add_to_group("ambient_particles")
	p.position = Vector3(0, 3.2, -3.0)
	p.amount = 28
	p.lifetime = 4.5
	p.preprocess = 2.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(22.0, 2.2, 22.0)
	p.gravity = Vector3(0.15, -0.12, 0.08)
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	
	var mesh = BoxMesh.new()
	mesh.size = Vector3(0.10, 0.10, 0.10)
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.85
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	p.mesh = mesh
	
	add_child(p)
	return p

static func apply_weather_to_particles(tree: SceneTree, weather: String) -> void:
	if tree == null:
		return
	var nodes = tree.get_nodes_in_group("ambient_particles")
	for n in nodes:
		if is_instance_valid(n) and n is CPUParticles3D:
			var p = n as CPUParticles3D
			var target_color: Color = Palette.TEXT_MUTED
			var target_grav: Vector3 = Vector3(0.15, -0.12, 0.08)
			var target_speed: float = 0.8
			var target_amount: int = 28
			match weather:
				"DUST_STORM":
					target_color = Palette.WARNING
					target_grav = Vector3(0.6, -0.25, 0.4)
					target_speed = 1.8
					target_amount = 48
				"HIGH_TIDE":
					target_color = Palette.INFO
					target_grav = Vector3(0.1, -0.6, 0.1)
					target_speed = 2.4
					target_amount = 50
				"RAD_FLARE":
					target_color = Palette.DANGER
					target_grav = Vector3(0.05, 0.35, 0.05)
					target_speed = 1.2
					target_amount = 40
				_:
					target_color = Palette.TEXT_MUTED
					target_grav = Vector3(0.15, -0.12, 0.08)
					target_speed = 0.8
					target_amount = 28
			
			p.gravity = target_grav
			p.initial_velocity_min = target_speed * 0.4
			p.initial_velocity_max = target_speed
			p.amount = target_amount
			if p.mesh != null and p.mesh.material is StandardMaterial3D:
				var mat = p.mesh.material as StandardMaterial3D
				mat.albedo_color = target_color
				mat.emission = target_color

func add_campfire(pos: Vector3) -> Node3D:
	var cf: Node3D = Node3D.new()
	cf.name = "Campfire"
	cf.position = pos
	var log_mat: StandardMaterial3D = StandardMaterial3D.new()
	log_mat.albedo_color = Palette.BORDER
	log_mat.roughness = 0.9
	for rot_y in [-0.6, 0.6]:
		var lg: MeshInstance3D = MeshInstance3D.new()
		var cm: CylinderMesh = CylinderMesh.new()
		cm.top_radius = 0.10
		cm.bottom_radius = 0.12
		cm.height = 0.95
		cm.material = log_mat
		lg.mesh = cm
		lg.rotation_degrees = Vector3(78, rad_to_deg(rot_y), 0)
		lg.position = Vector3(0, 0.14, 0)
		cf.add_child(lg)
	var ember: MeshInstance3D = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.24
	var emat: StandardMaterial3D = StandardMaterial3D.new()
	emat.albedo_color = Palette.WARNING
	emat.emission_enabled = true
	emat.emission = Palette.WARNING
	emat.emission_energy_multiplier = 0.85
	sm.material = emat
	ember.mesh = sm
	ember.position = Vector3(0, 0.22, 0)
	cf.add_child(ember)
	
	var light = OmniLight3D.new()
	light.name = "OmniLight3D"
	light.light_color = Palette.WARNING
	light.light_energy = 0.90
	light.omni_range = 3.8
	light.omni_attenuation = 1.5
	light.shadow_enabled = false
	light.position = Vector3(0, 0.45, 0)
	cf.add_child(light)
	
	add_child(cf)
	return cf

func add_boulder(pos: Vector3, scale_f: float = 1.4, col: Color = Palette.BORDER) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.position = pos
	var cs: CollisionShape3D = CollisionShape3D.new()
	var ss: SphereShape3D = SphereShape3D.new()
	ss.radius = 0.75 * scale_f
	cs.shape = ss
	cs.position = Vector3(0, 0.5 * scale_f, 0)
	body.add_child(cs)
	var mi: MeshInstance3D = MeshInstance3D.new()
	var sp: SphereMesh = SphereMesh.new()
	sp.radius = 0.8 * scale_f
	sp.height = 1.15 * scale_f
	sp.radial_segments = 7
	sp.rings = 4
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.92
	sp.material = mat
	mi.mesh = sp
	mi.position = Vector3(0, 0.45 * scale_f, 0)
	body.add_child(mi)
	add_child(body)
	return body

func add_jersey_barrier(pos: Vector3, rot_y_deg: float = 0.0) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.position = pos
	body.rotation_degrees.y = rot_y_deg
	var cs: CollisionShape3D = CollisionShape3D.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = Vector3(2.8, 0.95, 0.65)
	cs.shape = bs
	cs.position = Vector3(0, 0.47, 0)
	body.add_child(cs)
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(2.8, 0.95, 0.65)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Palette.METAL_MID
	mat.roughness = 0.88
	bm.material = mat
	mi.mesh = bm
	mi.position = Vector3(0, 0.47, 0)
	body.add_child(mi)
	add_child(body)
	return body

func add_crystal_cluster(pos: Vector3, col: Color = Palette.INFO) -> Node3D:
	var root_n: Node3D = Node3D.new()
	root_n.position = pos
	var cmat: StandardMaterial3D = StandardMaterial3D.new()
	cmat.albedo_color = col
	cmat.emission_enabled = true
	cmat.emission = col
	cmat.emission_energy_multiplier = 0.85
	cmat.roughness = 0.25
	for i in range(3):
		var spike: MeshInstance3D = MeshInstance3D.new()
		var pm: CylinderMesh = CylinderMesh.new()
		pm.top_radius = 0.02
		pm.bottom_radius = 0.24
		pm.height = 1.3 + float(i) * 0.35
		pm.material = cmat
		spike.mesh = pm
		spike.position = Vector3((float(i) - 1.0) * 0.32, 0.65, 0.0)
		spike.rotation_degrees.z = (float(i) - 1.0) * 16.0
		root_n.add_child(spike)
	add_child(root_n)
	return root_n

func add_zone_sign(pos: Vector3, title: String, col: Color = Palette.ACCENT) -> Node3D:
	var s: Node3D = Node3D.new()
	s.position = pos
	var post: MeshInstance3D = MeshInstance3D.new()
	var pm: CylinderMesh = CylinderMesh.new()
	pm.top_radius = 0.06
	pm.bottom_radius = 0.08
	pm.height = 2.0
	var pmat: StandardMaterial3D = StandardMaterial3D.new()
	pmat.albedo_color = Palette.BORDER
	pm.material = pmat
	post.mesh = pm
	post.position = Vector3(0, 1.0, 0)
	s.add_child(post)
	s.add_child(_make_world_label(title.to_upper(), 2.35, col))
	add_child(s)
	return s

func add_pier_timber_piling(pos: Vector3, height: float = 3.8) -> Node3D:
	var root_p = Node3D.new()
	root_p.name = "PierTimberPiling"
	root_p.position = pos
	
	var mi = MeshInstance3D.new()
	var cyl = CylinderMesh.new()
	cyl.top_radius = 0.22
	cyl.bottom_radius = 0.26
	cyl.height = height
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Palette.BORDER
	mat.roughness = 0.85
	cyl.material = mat
	mi.mesh = cyl
	mi.position = Vector3(0, height * 0.5, 0)
	root_p.add_child(mi)
	
	# Metal collar bracket
	var collar = MeshInstance3D.new()
	var collar_mesh = CylinderMesh.new()
	collar_mesh.top_radius = 0.28
	collar_mesh.bottom_radius = 0.28
	collar_mesh.height = 0.22
	var collar_mat = StandardMaterial3D.new()
	collar_mat.albedo_color = Palette.METAL_MID
	collar_mat.metallic = 0.75
	collar_mesh.material = collar_mat
	collar.mesh = collar_mesh
	collar.position = Vector3(0, height * 0.75, 0)
	root_p.add_child(collar)
	
	add_child(root_p)
	return root_p

func add_beach_umbrella(pos: Vector3, rot_y_deg: float = 0.0, canopy_col: Color = Palette.ACCENT) -> Node3D:
	var root_u = Node3D.new()
	root_u.name = "BeachUmbrella"
	root_u.position = pos
	root_u.rotation_degrees.y = rot_y_deg
	
	# Slender metal pole
	var pole = MeshInstance3D.new()
	var pole_mesh = CylinderMesh.new()
	pole_mesh.top_radius = 0.03
	pole_mesh.bottom_radius = 0.03
	pole_mesh.height = 2.4
	var pole_mat = StandardMaterial3D.new()
	pole_mat.albedo_color = Palette.METAL_MID
	pole_mat.metallic = 0.65
	pole_mesh.material = pole_mat
	pole.mesh = pole_mesh
	pole.position = Vector3(0, 1.2, 0)
	root_u.add_child(pole)
	
	# Slanted canopy cone
	var canopy = MeshInstance3D.new()
	var cone = CylinderMesh.new()
	cone.top_radius = 0.04
	cone.bottom_radius = 1.6
	cone.height = 0.65
	var cmat = StandardMaterial3D.new()
	cmat.albedo_color = canopy_col
	cmat.roughness = 0.8
	cone.material = cmat
	canopy.mesh = cone
	canopy.position = Vector3(0, 2.3, 0)
	canopy.rotation_degrees.z = 8.0
	root_u.add_child(canopy)
	
	add_child(root_u)
	return root_u

func add_surfboard(pos: Vector3, rot_y_deg: float = 0.0, board_col: Color = Palette.PRIMARY) -> Node3D:
	var root_s = Node3D.new()
	root_s.name = "Surfboard"
	root_s.position = pos
	root_s.rotation_degrees.y = rot_y_deg
	root_s.rotation_degrees.z = 12.0  # Leaning against scenery
	
	var board = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(0.38, 1.9, 0.07)
	var bmat = StandardMaterial3D.new()
	bmat.albedo_color = board_col
	bmat.roughness = 0.35
	box.material = bmat
	board.mesh = box
	board.position = Vector3(0, 0.95, 0)
	root_s.add_child(board)
	
	# Accent center stripe
	var stripe = MeshInstance3D.new()
	var sbox = BoxMesh.new()
	sbox.size = Vector3(0.08, 1.92, 0.08)
	var smat = StandardMaterial3D.new()
	smat.albedo_color = Palette.SECONDARY
	sbox.material = smat
	stripe.mesh = sbox
	stripe.position = Vector3(0, 0.95, 0)
	root_s.add_child(stripe)
	
	add_child(root_s)
	return root_s

func add_breakable_surfboard(obj_id: int, pos: Vector3, rot_y_deg: float = 0.0, board_col: Color = Palette.PRIMARY) -> BreakableObject:
	var b = BreakableObject.new()
	b.name = "Breakable_%d" % obj_id
	b.object_id = obj_id
	b.hardness_tier = HardnessData.Tier.FRAGILE
	b.max_health = 35.0
	b.drop_item_id = "scrap_resin"
	b.drop_amount_min = 1
	b.drop_amount_max = 2
	b.bonus_drop_item_id = "scrap_plastic"
	b.bonus_drop_amount = 2
	b.position = pos
	
	var col = CollisionShape3D.new()
	var box_s = BoxShape3D.new()
	box_s.size = Vector3(0.6, 1.9, 0.4)
	col.shape = box_s
	col.position = Vector3(0, 0.95, 0)
	b.add_child(col)
	
	var holder = Node3D.new()
	holder.name = "Model"
	holder.rotation_degrees.y = rot_y_deg
	holder.rotation_degrees.z = 12.0
	
	var board = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(0.38, 1.9, 0.07)
	var bmat = StandardMaterial3D.new()
	bmat.albedo_color = board_col
	bmat.roughness = 0.35
	box.material = bmat
	board.mesh = box
	board.position = Vector3(0, 0.95, 0)
	holder.add_child(board)
	
	var stripe = MeshInstance3D.new()
	var sbox = BoxMesh.new()
	sbox.size = Vector3(0.08, 1.92, 0.08)
	var smat = StandardMaterial3D.new()
	smat.albedo_color = Palette.SECONDARY
	sbox.material = smat
	stripe.mesh = sbox
	stripe.position = Vector3(0, 0.95, 0)
	holder.add_child(stripe)
	
	b.add_child(holder)
	b.mesh_path = NodePath("Model")
	add_child(b)
	return b

func add_breakable_beach_umbrella(obj_id: int, pos: Vector3, rot_y_deg: float = 0.0, canopy_col: Color = Palette.ACCENT) -> BreakableObject:
	var b = BreakableObject.new()
	b.name = "Breakable_%d" % obj_id
	b.object_id = obj_id
	b.hardness_tier = HardnessData.Tier.FRAGILE
	b.max_health = 45.0
	b.drop_item_id = "scrap_cloth"
	b.drop_amount_min = 2
	b.drop_amount_max = 3
	b.bonus_drop_item_id = "scrap_metal"
	b.bonus_drop_amount = 1
	b.position = pos
	
	var col = CollisionShape3D.new()
	var box_s = BoxShape3D.new()
	box_s.size = Vector3(1.6, 2.4, 1.6)
	col.shape = box_s
	col.position = Vector3(0, 1.2, 0)
	b.add_child(col)
	
	var holder = Node3D.new()
	holder.name = "Model"
	holder.rotation_degrees.y = rot_y_deg
	
	var pole = MeshInstance3D.new()
	var pole_mesh = CylinderMesh.new()
	pole_mesh.top_radius = 0.03
	pole_mesh.bottom_radius = 0.03
	pole_mesh.height = 2.4
	var pole_mat = StandardMaterial3D.new()
	pole_mat.albedo_color = Palette.METAL_MID
	pole_mat.metallic = 0.65
	pole_mesh.material = pole_mat
	pole.mesh = pole_mesh
	pole.position = Vector3(0, 1.2, 0)
	holder.add_child(pole)
	
	var canopy = MeshInstance3D.new()
	var cone = CylinderMesh.new()
	cone.top_radius = 0.04
	cone.bottom_radius = 1.6
	cone.height = 0.65
	var cmat = StandardMaterial3D.new()
	cmat.albedo_color = canopy_col
	cmat.roughness = 0.8
	cone.material = cmat
	canopy.mesh = cone
	canopy.position = Vector3(0, 2.3, 0)
	canopy.rotation_degrees.z = 8.0
	holder.add_child(canopy)
	
	b.add_child(holder)
	b.mesh_path = NodePath("Model")
	add_child(b)
	return b

func add_breakable_pier_piling(obj_id: int, pos: Vector3, height: float = 3.8) -> BreakableObject:
	var b = BreakableObject.new()
	b.name = "Breakable_%d" % obj_id
	b.object_id = obj_id
	b.hardness_tier = HardnessData.Tier.HEAVY_WOOD
	b.max_health = 140.0
	b.drop_item_id = "scrap_wood"
	b.drop_amount_min = 3
	b.drop_amount_max = 5
	b.bonus_drop_item_id = "industrial_nails"
	b.bonus_drop_amount = 2
	b.position = pos
	
	var col = CollisionShape3D.new()
	var cyl = CylinderShape3D.new()
	cyl.radius = 0.32
	cyl.height = height
	col.shape = cyl
	col.position = Vector3(0, height * 0.5, 0)
	b.add_child(col)
	
	var holder = Node3D.new()
	holder.name = "Model"
	
	var mi = MeshInstance3D.new()
	var cmesh = CylinderMesh.new()
	cmesh.top_radius = 0.22
	cmesh.bottom_radius = 0.26
	cmesh.height = height
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Palette.BORDER
	mat.roughness = 0.85
	cmesh.material = mat
	mi.mesh = cmesh
	mi.position = Vector3(0, height * 0.5, 0)
	holder.add_child(mi)
	
	var collar = MeshInstance3D.new()
	var collar_mesh = CylinderMesh.new()
	collar_mesh.top_radius = 0.28
	collar_mesh.bottom_radius = 0.28
	collar_mesh.height = 0.22
	var collar_mat = StandardMaterial3D.new()
	collar_mat.albedo_color = Palette.METAL_MID
	collar_mat.metallic = 0.75
	collar_mesh.material = collar_mat
	collar.mesh = collar_mesh
	collar.position = Vector3(0, height * 0.75, 0)
	holder.add_child(collar)
	
	b.add_child(holder)
	b.mesh_path = NodePath("Model")
	add_child(b)
	return b

func add_coastal_boulevard(pos: Vector3, length: float = 38.0, width: float = 6.4) -> Node3D:
	var root_b = Node3D.new()
	root_b.name = "CoastalBoulevard"
	root_b.position = pos
	
	# 1. Main dark asphalt roadbed
	var road_mi = MeshInstance3D.new()
	var road_mesh = BoxMesh.new()
	road_mesh.size = Vector3(width, 0.04, length)
	var road_mat = StandardMaterial3D.new()
	road_mat.albedo_color = Palette.SURFACE
	road_mat.roughness = 0.92
	road_mesh.material = road_mat
	road_mi.mesh = road_mesh
	road_mi.position = Vector3(0, 0.02, 0)
	root_b.add_child(road_mi)
	
	# 2. Yellow dashed center lane markings
	var stripe_mat = StandardMaterial3D.new()
	stripe_mat.albedo_color = Palette.ACCENT
	var stripe_mesh = BoxMesh.new()
	stripe_mesh.size = Vector3(0.22, 0.02, 1.8)
	stripe_mesh.material = stripe_mat
	
	var z_step: float = 3.6
	var z_pos: float = -length * 0.45
	while z_pos <= length * 0.45:
		var sm = MeshInstance3D.new()
		sm.mesh = stripe_mesh
		sm.position = Vector3(0, 0.045, z_pos)
		root_b.add_child(sm)
		z_pos += z_step
	
	# 3. Solid white shoulder lane boundaries
	var shoulder_mat = StandardMaterial3D.new()
	shoulder_mat.albedo_color = Palette.BORDER
	var shoulder_mesh = BoxMesh.new()
	shoulder_mesh.size = Vector3(0.14, 0.02, length)
	shoulder_mesh.material = shoulder_mat
	
	var left_shoulder = MeshInstance3D.new()
	left_shoulder.mesh = shoulder_mesh
	left_shoulder.position = Vector3(-width * 0.46, 0.045, 0)
	root_b.add_child(left_shoulder)
	
	var right_shoulder = MeshInstance3D.new()
	right_shoulder.mesh = shoulder_mesh
	right_shoulder.position = Vector3(width * 0.46, 0.045, 0)
	root_b.add_child(right_shoulder)
	
	# 4. Drainage storm grates along curb line
	var grate_mesh = BoxMesh.new()
	grate_mesh.size = Vector3(0.5, 0.02, 1.1)
	var grate_mat = StandardMaterial3D.new()
	grate_mat.albedo_color = Palette.METAL_MID
	grate_mat.metallic = 0.75
	grate_mat.roughness = 0.5
	grate_mesh.material = grate_mat
	
	var grate_left = MeshInstance3D.new()
	grate_left.mesh = grate_mesh
	grate_left.position = Vector3(-width * 0.44, 0.046, -length * 0.25)
	root_b.add_child(grate_left)
	
	var grate_right = MeshInstance3D.new()
	grate_right.mesh = grate_mesh
	grate_right.position = Vector3(width * 0.44, 0.046, length * 0.25)
	root_b.add_child(grate_right)
	
	add_child(root_b)
	return root_b

func add_coastal_palm_tree(pos: Vector3, rot_y: float = 0.0, scale_f: float = 1.0) -> Node3D:
	return add_landmark("palm_tree", pos, rot_y, scale_f)

func add_breakable_palm_tree(obj_id: int, pos: Vector3, rot_y: float = 0.0, scale_f: float = 1.0) -> BreakableObject:
	var b = add_breakable(
		obj_id,
		"palm_tree",
		pos,
		HardnessData.Tier.SOFT_METAL,
		75.0,
		"scrap_wood",
		2,
		4,
		Vector3(1.2, 5.8, 1.2) * scale_f,
		scale_f,
		"scrap_resin",
		2
	)
	if b != null:
		var model = b.get_node_or_null("Model")
		if model != null:
			model.rotation_degrees.y = rot_y
	return b

func add_coastal_lifeguard_tower(pos: Vector3, rot_y: float = 0.0, scale_f: float = 1.0) -> Node3D:
	return add_landmark("lifeguard_tower", pos, rot_y, scale_f)

func add_breakable_lifeguard_tower(obj_id: int, pos: Vector3, rot_y: float = 0.0, scale_f: float = 1.0) -> BreakableObject:
	var b = add_breakable(
		obj_id,
		"lifeguard_tower",
		pos,
		HardnessData.Tier.HEAVY_WOOD,
		160.0,
		"scrap_wood",
		4,
		6,
		Vector3(2.6, 4.8, 2.4) * scale_f,
		scale_f,
		"scrap_cloth",
		2
	)
	if b != null:
		var model = b.get_node_or_null("Model")
		if model != null:
			model.rotation_degrees.y = rot_y
	return b

func _apply_palette_shader(root_node: Node) -> void:
	var palette_shader = load("res://assets/shaders/palette_surface.gdshader")
	var palette_texture = load("res://assets/textures/coastal_palette.png")
	if palette_shader == null or palette_texture == null:
		return
	var mat = ShaderMaterial.new()
	mat.shader = palette_shader
	mat.set_shader_parameter("palette_texture", palette_texture)
	mat.set_shader_parameter("roughness_override", 0.6)
	mat.set_shader_parameter("metallic_override", 0.0)
	for child in root_node.find_children("*", "MeshInstance3D", true, false):
		var mi = child as MeshInstance3D
		if mi != null:
			mi.material_override = mat

func setup_post_processing() -> WorldEnvironment:
	var we = WorldEnvironment.new()
	we.name = "PostProcessing"
	var env = Environment.new()
	
	# Bloom (built-in)
	env.bloom_enabled = true
	env.bloom_intensity = 0.45
	env.bloom_threshold = 0.85
	env.bloom_scale = 1.0
	
	# Tonemap
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.exposure = 1.0
	
	# Color correction (via custom compositor effect)
	if ResourceLoader.exists("res://assets/shaders/bloom_color_grade.gdshader"):
		var comp_effect = CompositorEffect.new()
		comp_effect.shader = load("res://assets/shaders/bloom_color_grade.gdshader")
		comp_effect.set_uniform("bloom_threshold", 0.85)
		comp_effect.set_uniform("bloom_intensity", 0.45)
		comp_effect.set_uniform("bloom_radius", 6.0)
		comp_effect.set_uniform("bloom_iterations", 5)
		comp_effect.set_uniform("exposure", 1.0)
		comp_effect.set_uniform("contrast", 1.05)
		comp_effect.set_uniform("saturation", 1.1)
		comp_effect.set_uniform("color_grade_lift", Vector3(0.0, 0.0, 0.0))
		comp_effect.set_uniform("color_grade_gamma", Vector3(1.0, 1.0, 1.0))
		comp_effect.set_uniform("color_grade_gain", Vector3(1.0, 1.0, 1.0))
		comp_effect.set_uniform("vignette_strength", 0.15)
		comp_effect.set_uniform("vignette_radius", 0.85)
		comp_effect.set_uniform("vignette_softness", 0.35)
		env.compositor_effects.append(comp_effect)
	
	we.environment = env
	add_child(we)
	return we

func add_beach_umbrella(pos: Vector3, rot_y_deg: float = 0.0, canopy_col: Color = Palette.ACCENT) -> Node3D:
	var root_u = Node3D.new()
	root_u.name = "BeachUmbrella"
	root_u.position = pos
	root_u.rotation_degrees.y = rot_y_deg
	
	var path = MODELS.get("beach_umbrella", "")
	if not path.is_empty() and ResourceLoader.exists(path):
		var packed = load(path) as PackedScene
		if packed != null:
			var inst = packed.instantiate() as Node3D
			_apply_palette_shader(inst)
			root_u.add_child(inst)
			return root_u
	
	# Fallback procedural
	var pole = MeshInstance3D.new()
	var pole_mesh = CylinderMesh.new()
	pole_mesh.top_radius = 0.03
	pole_mesh.bottom_radius = 0.03
	pole_mesh.height = 2.4
	var pole_mat = StandardMaterial3D.new()
	pole_mat.albedo_color = Palette.METAL_MID
	pole_mat.metallic = 0.65
	pole_mesh.material = pole_mat
	pole.mesh = pole_mesh
	pole.position = Vector3(0, 1.2, 0)
	root_u.add_child(pole)
	
	var canopy = MeshInstance3D.new()
	var cone = CylinderMesh.new()
	cone.top_radius = 0.04
	cone.bottom_radius = 1.6
	cone.height = 0.65
	var cmat = StandardMaterial3D.new()
	cmat.albedo_color = canopy_col
	cmat.roughness = 0.8
	cone.material = cmat
	canopy.mesh = cone
	canopy.position = Vector3(0, 2.3, 0)
	canopy.rotation_degrees.z = 8.0
	root_u.add_child(canopy)
	
	add_child(root_u)
	return root_u

func add_surfboard(pos: Vector3, rot_y_deg: float = 0.0, board_col: Color = Palette.PRIMARY) -> Node3D:
	var root_s = Node3D.new()
	root_s.name = "Surfboard"
	root_s.position = pos
	root_s.rotation_degrees.y = rot_y_deg
	root_s.rotation_degrees.z = 12.0
	
	var path = MODELS.get("surfboard", "")
	if not path.is_empty() and ResourceLoader.exists(path):
		var packed = load(path) as PackedScene
		if packed != null:
			var inst = packed.instantiate() as Node3D
			_apply_palette_shader(inst)
			root_s.add_child(inst)
			return root_s
	
	# Fallback procedural
	var board = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(0.38, 1.9, 0.07)
	var bmat = StandardMaterial3D.new()
	bmat.albedo_color = board_col
	bmat.roughness = 0.35
	box.material = bmat
	board.mesh = box
	board.position = Vector3(0, 0.95, 0)
	root_s.add_child(board)
	
	var stripe = MeshInstance3D.new()
	var sbox = BoxMesh.new()
	sbox.size = Vector3(0.08, 1.92, 0.08)
	var smat = StandardMaterial3D.new()
	smat.albedo_color = Palette.SECONDARY
	sbox.material = smat
	stripe.mesh = sbox
	stripe.position = Vector3(0, 0.95, 0)
	root_s.add_child(stripe)
	
	add_child(root_s)
	return root_s

func add_pier_piling(pos: Vector3, height: float = 3.8) -> Node3D:
	var root_p = Node3D.new()
	root_p.name = "PierTimberPiling"
	root_p.position = pos
	
	var path = MODELS.get("pier_piling", "")
	if not path.is_empty() and ResourceLoader.exists(path):
		var packed = load(path) as PackedScene
		if packed != null:
			var inst = packed.instantiate() as Node3D
			_apply_palette_shader(inst)
			inst.position = Vector3(0, height * 0.5, 0)
			root_p.add_child(inst)
			
			var collar = MeshInstance3D.new()
			var collar_mesh = CylinderMesh.new()
			collar_mesh.top_radius = 0.28
			collar_mesh.bottom_radius = 0.28
			collar_mesh.height = 0.22
			var collar_mat = StandardMaterial3D.new()
			collar_mat.albedo_color = Palette.METAL_MID
			collar_mat.metallic = 0.75
			collar_mesh.material = collar_mat
			collar.mesh = collar_mesh
			collar.position = Vector3(0, height * 0.75, 0)
			root_p.add_child(collar)
			
			add_child(root_p)
			return root_p
	
	# Fallback procedural
	var mi = MeshInstance3D.new()
	var cyl = CylinderMesh.new()
	cyl.top_radius = 0.22
	cyl.bottom_radius = 0.26
	cyl.height = height
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Palette.BORDER
	mat.roughness = 0.85
	cyl.material = mat
	mi.mesh = cyl
	mi.position = Vector3(0, height * 0.5, 0)
	root_p.add_child(mi)
	
	var collar = MeshInstance3D.new()
	var collar_mesh = CylinderMesh.new()
	collar_mesh.top_radius = 0.28
	collar_mesh.bottom_radius = 0.28
	collar_mesh.height = 0.22
	var collar_mat = StandardMaterial3D.new()
	collar_mat.albedo_color = Palette.METAL_MID
	collar_mat.metallic = 0.75
	collar_mesh.material = collar_mat
	collar.mesh = collar_mesh
	collar.position = Vector3(0, height * 0.75, 0)
	root_p.add_child(collar)
	
	add_child(root_p)
	return root_p

func add_breakable_beach_umbrella(obj_id: int, pos: Vector3, rot_y_deg: float = 0.0, canopy_col: Color = Palette.ACCENT) -> BreakableObject:
	var b = BreakableObject.new()
	b.name = "Breakable_%d" % obj_id
	b.object_id = obj_id
	b.hardness_tier = HardnessData.Tier.FRAGILE
	b.max_health = 45.0
	b.drop_item_id = "scrap_cloth"
	b.drop_amount_min = 2
	b.drop_amount_max = 3
	b.bonus_drop_item_id = "scrap_metal"
	b.bonus_drop_amount = 1
	b.position = pos
	
	var col = CollisionShape3D.new()
	var box_s = BoxShape3D.new()
	box_s.size = Vector3(1.6, 2.4, 1.6)
	col.shape = box_s
	col.position = Vector3(0, 1.2, 0)
	b.add_child(col)
	
	var holder = Node3D.new()
	holder.name = "Model"
	holder.rotation_degrees.y = rot_y_deg
	
	var path = MODELS.get("breakable_beach_umbrella", "")
	if not path.is_empty() and ResourceLoader.exists(path):
		var packed = load(path) as PackedScene
		if packed != null:
			var inst = packed.instantiate() as Node3D
			_apply_palette_shader(inst)
			holder.add_child(inst)
	else:
		# Fallback procedural
		var pole = MeshInstance3D.new()
		var pole_mesh = CylinderMesh.new()
		pole_mesh.top_radius = 0.03
		pole_mesh.bottom_radius = 0.03
		pole_mesh.height = 2.4
		var pole_mat = StandardMaterial3D.new()
		pole_mat.albedo_color = Palette.METAL_MID
		pole_mat.metallic = 0.65
		pole_mesh.material = pole_mat
		pole.mesh = pole_mesh
		pole.position = Vector3(0, 1.2, 0)
		holder.add_child(pole)
		
		var canopy = MeshInstance3D.new()
		var cone = CylinderMesh.new()
		cone.top_radius = 0.04
		cone.bottom_radius = 1.6
		cone.height = 0.65
		var cmat = StandardMaterial3D.new()
		cmat.albedo_color = canopy_col
		cmat.roughness = 0.8
		cone.material = cmat
		canopy.mesh = cone
		canopy.position = Vector3(0, 2.3, 0)
		canopy.rotation_degrees.z = 8.0
		holder.add_child(canopy)
	
	b.add_child(holder)
	b.mesh_path = NodePath("Model")
	add_child(b)
	return b

func add_breakable_surfboard(obj_id: int, pos: Vector3, rot_y_deg: float = 0.0, board_col: Color = Palette.PRIMARY) -> BreakableObject:
	var b = BreakableObject.new()
	b.name = "Breakable_%d" % obj_id
	b.object_id = obj_id
	b.hardness_tier = HardnessData.Tier.FRAGILE
	b.max_health = 35.0
	b.drop_item_id = "scrap_resin"
	b.drop_amount_min = 1
	b.drop_amount_max = 2
	b.bonus_drop_item_id = "scrap_plastic"
	b.bonus_drop_amount = 2
	b.position = pos
	
	var col = CollisionShape3D.new()
	var box_s = BoxShape3D.new()
	box_s.size = Vector3(0.6, 1.9, 0.4)
	col.shape = box_s
	col.position = Vector3(0, 0.95, 0)
	b.add_child(col)
	
	var holder = Node3D.new()
	holder.name = "Model"
	holder.rotation_degrees.y = rot_y_deg
	holder.rotation_degrees.z = 12.0
	
	var path = MODELS.get("breakable_surfboard", "")
	if not path.is_empty() and ResourceLoader.exists(path):
		var packed = load(path) as PackedScene
		if packed != null:
			var inst = packed.instantiate() as Node3D
			_apply_palette_shader(inst)
			holder.add_child(inst)
	else:
		# Fallback procedural
		var board = MeshInstance3D.new()
		var box = BoxMesh.new()
		box.size = Vector3(0.38, 1.9, 0.07)
		var bmat = StandardMaterial3D.new()
		bmat.albedo_color = board_col
		bmat.roughness = 0.35
		box.material = bmat
		board.mesh = box
		board.position = Vector3(0, 0.95, 0)
		holder.add_child(board)
		
		var stripe = MeshInstance3D.new()
		var sbox = BoxMesh.new()
		sbox.size = Vector3(0.08, 1.92, 0.08)
		var smat = StandardMaterial3D.new()
		smat.albedo_color = Palette.SECONDARY
		sbox.material = smat
		stripe.mesh = sbox
		stripe.position = Vector3(0, 0.95, 0)
		holder.add_child(stripe)
	
	b.add_child(holder)
	b.mesh_path = NodePath("Model")
	add_child(b)
	return b

func add_breakable_pier_piling(obj_id: int, pos: Vector3, height: float = 3.8) -> BreakableObject:
	var b = BreakableObject.new()
	b.name = "Breakable_%d" % obj_id
	b.object_id = obj_id
	b.hardness_tier = HardnessData.Tier.HEAVY_WOOD
	b.max_health = 140.0
	b.drop_item_id = "scrap_wood"
	b.drop_amount_min = 3
	b.drop_amount_max = 5
	b.bonus_drop_item_id = "industrial_nails"
	b.bonus_drop_amount = 2
	b.position = pos
	
	var col = CollisionShape3D.new()
	var cyl = CylinderShape3D.new()
	cyl.radius = 0.32
	cyl.height = height
	col.shape = cyl
	col.position = Vector3(0, height * 0.5, 0)
	b.add_child(col)
	
	var holder = Node3D.new()
	holder.name = "Model"
	
	var path = MODELS.get("breakable_pier_piling", "")
	if not path.is_empty() and ResourceLoader.exists(path):
		var packed = load(path) as PackedScene
		if packed != null:
			var inst = packed.instantiate() as Node3D
			_apply_palette_shader(inst)
			holder.add_child(inst)
	else:
		# Fallback procedural
		var mi = MeshInstance3D.new()
		var cmesh = CylinderMesh.new()
		cmesh.top_radius = 0.22
		cmesh.bottom_radius = 0.26
		cmesh.height = height
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Palette.BORDER
		mat.roughness = 0.85
		cmesh.material = mat
		mi.mesh = cmesh
		mi.position = Vector3(0, height * 0.5, 0)
		holder.add_child(mi)
		
		var collar = MeshInstance3D.new()
		var collar_mesh = CylinderMesh.new()
		collar_mesh.top_radius = 0.28
		collar_mesh.bottom_radius = 0.28
		collar_mesh.height = 0.22
		var collar_mat = StandardMaterial3D.new()
		collar_mat.albedo_color = Palette.METAL_MID
		collar_mat.metallic = 0.75
		collar_mesh.material = collar_mat
		collar.mesh = collar_mesh
		collar.position = Vector3(0, height * 0.75, 0)
		holder.add_child(collar)
	
	b.add_child(holder)
	b.mesh_path = NodePath("Model")
	add_child(b)
	return b
