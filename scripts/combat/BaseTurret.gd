class_name BaseTurret
extends Node3D

@export var attack_range: float = 10.0
@export var fire_interval: float = 0.85
@export var bolt_damage: float = 24.0
@export var is_tesla: bool = false

var _fire_timer: float = 0.25
var _head_node: Node3D = null

static func spawn(parent: Node, pos: Vector3, tesla: bool = false) -> Node3D:
	if parent == null or not parent.is_inside_tree():
		return null
	var script = load("res://scripts/combat/BaseTurret.gd")
	var turret: Node3D = script.new()
	turret.is_tesla = tesla
	turret.bolt_damage = 38.0 if tesla else 24.0
	turret.fire_interval = 0.65 if tesla else 0.85
	turret.add_to_group("base_turret")
	parent.add_child(turret)
	turret.global_position = pos
	turret._build_visual()
	return turret

func _build_visual() -> void:
	var base_mi := MeshInstance3D.new()
	var base_cyl := CylinderMesh.new()
	base_cyl.top_radius = 0.34
	base_cyl.bottom_radius = 0.44
	base_cyl.height = 0.55
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Palette.METAL_MID
	bmat.metallic = 0.65
	bmat.roughness = 0.38
	base_cyl.material = bmat
	base_mi.mesh = base_cyl
	base_mi.position = Vector3(0, 0.275, 0)
	base_mi.visibility_range_end = 75.0
	add_child(base_mi)

	_head_node = Node3D.new()
	_head_node.position = Vector3(0, 0.68, 0)
	add_child(_head_node)

	var head_mi := MeshInstance3D.new()
	var hbox := BoxMesh.new()
	hbox.size = Vector3(0.46, 0.32, 0.52)
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Palette.INFO if is_tesla else Palette.PRIMARY
	hmat.metallic = 0.55
	hmat.roughness = 0.35
	hmat.emission_enabled = true
	hmat.emission = hmat.albedo_color
	hmat.emission_energy_multiplier = 0.45
	hbox.material = hmat
	head_mi.mesh = hbox
	head_mi.visibility_range_end = 75.0
	_head_node.add_child(head_mi)

	var barrel_mi := MeshInstance3D.new()
	var bmesh := CylinderMesh.new()
	bmesh.top_radius = 0.06
	bmesh.bottom_radius = 0.08
	bmesh.height = 0.65
	bmesh.material = bmat
	barrel_mi.mesh = bmesh
	barrel_mi.rotation_degrees.x = 90.0
	barrel_mi.position = Vector3(0, 0.0, 0.48)
	barrel_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	barrel_mi.visibility_range_end = 75.0
	_head_node.add_child(barrel_mi)

func _process(delta: float) -> void:
	if not is_inside_tree():
		return
	_fire_timer -= delta
	if _fire_timer > 0.0:
		return

	var best_enemy: EnemyUnit = null
	var best_dist: float = attack_range
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is EnemyUnit and is_instance_valid(e) and e.current_health > 0.0:
			var d: float = global_position.distance_to(e.global_position)
			if d <= best_dist:
				best_dist = d
				best_enemy = e

	if best_enemy == null:
		_fire_timer = 0.2
		return

	_fire_timer = fire_interval
	var dir: Vector3 = (best_enemy.global_position - global_position)
	dir.y = 0.0
	if dir.length_squared() > 0.001:
		dir = dir.normalized()
		if _head_node != null:
			_head_node.rotation.y = atan2(dir.x, dir.z)
		BoltProjectile.spawn(get_parent(), global_position, dir, bolt_damage, 0.9 if is_tesla else 0.0)
		var audio = get_node_or_null("/root/AudioManager")
		if audio != null:
			audio.play_cue("laser")
