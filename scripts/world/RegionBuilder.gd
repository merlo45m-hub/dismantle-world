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
	"tower": "res://assets/models/props/building_tower.glb"
}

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
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.88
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
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.25
	mat.metallic = 0.15
	plane.material = mat
	mi.mesh = plane
	add_child(mi)
	return mi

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
	bonus_amt: int = 0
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
			holder.add_child(inst)
	b.add_child(holder)
	b.mesh_path = NodePath("Model")
	
	add_child(b)
	return b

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
	
	# Visual workbench table + glowing amber forge beacon
	var base_m = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(1.8, 0.9, 1.1)
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.28, 0.24, 0.20)
	box.material = mat
	base_m.mesh = box
	base_m.position = Vector3(0, 0.45, 0)
	bench.add_child(base_m)
	
	var beacon = MeshInstance3D.new()
	var orb = SphereMesh.new()
	orb.radius = 0.28
	var bmat = StandardMaterial3D.new()
	bmat.albedo_color = Color(1.0, 0.72, 0.15)
	bmat.emission_enabled = true
	bmat.emission = Color(1.0, 0.65, 0.1)
	bmat.emission_energy_multiplier = 2.0
	orb.material = bmat
	beacon.mesh = orb
	beacon.position = Vector3(0, 1.35, 0)
	bench.add_child(beacon)
	
	add_child(bench)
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
	
	# Pad visual
	var pad = MeshInstance3D.new()
	var pmesh = CylinderMesh.new()
	pmesh.top_radius = 2.8
	pmesh.bottom_radius = 3.0
	pmesh.height = 0.25
	var pmat = StandardMaterial3D.new()
	pmat.albedo_color = Color(0.22, 0.25, 0.28)
	pmesh.material = pmat
	pad.mesh = pmesh
	pad.position = Vector3(0, 0.12, 0)
	hub.add_child(pad)
	
	# Glowing pillar beacon
	var pillar = MeshInstance3D.new()
	var cmesh = CylinderMesh.new()
	cmesh.top_radius = 0.25
	cmesh.bottom_radius = 0.35
	cmesh.height = 3.2
	var bmat = StandardMaterial3D.new()
	bmat.albedo_color = beacon_color
	bmat.emission_enabled = true
	bmat.emission = beacon_color
	bmat.emission_energy_multiplier = 2.2
	cmesh.material = bmat
	pillar.mesh = cmesh
	pillar.position = Vector3(0, 1.6, 0)
	hub.add_child(pillar)
	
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
	bonus_amt: int = 0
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
	e.position = pos
	
	var col = CollisionShape3D.new()
	var cap = CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 1.5
	col.shape = cap
	col.position = Vector3(0, 0.75, 0)
	e.add_child(col)
	
	var mi = MeshInstance3D.new()
	mi.name = "MeshInstance3D"
	var mesh = BoxMesh.new()
	mesh.size = Vector3(0.95, 1.2, 0.95)
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.4
	mat.emission_enabled = true
	mat.emission = color * 0.4
	mesh.material = mat
	mi.mesh = mesh
	mi.position = Vector3(0, 0.85, 0)
	e.add_child(mi)
	
	add_child(e)
	return e
