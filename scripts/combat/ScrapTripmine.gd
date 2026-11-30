class_name ScrapTripmine
extends Node3D

signal tripmine_detonated()

var _arm_timer: float = 0.50
var _armed: bool = false
var _triggered: bool = false
var _trigger_timer: float = 0.20
var _hardness: int = 2
var _damage: float = 180.0
var _blast_radius: float = 4.2
var _diode_mat: StandardMaterial3D = null
var _mesh_node: MeshInstance3D = null

static func deploy(parent: Node, origin: Vector3, hardness_tier: int) -> Node3D:
	if parent == null:
		return null
	var script = load("res://scripts/combat/ScrapTripmine.gd")
	var mine = script.new()
	mine.name = "ScrapTripmine"
	mine._hardness = hardness_tier
	parent.add_child(mine)
	mine.global_position = Vector3(origin.x, 0.08, origin.z)
	
	# Base disc
	var base_mi = MeshInstance3D.new()
	var cyl = CylinderMesh.new()
	cyl.top_radius = 0.32
	cyl.bottom_radius = 0.36
	cyl.height = 0.10
	var bmat = StandardMaterial3D.new()
	bmat.albedo_color = Palette.BORDER
	bmat.metallic = 0.6
	cyl.material = bmat
	base_mi.mesh = cyl
	mine.add_child(base_mi)
	
	# Glowing diode
	var diode_mi = MeshInstance3D.new()
	var sphere = SphereMesh.new()
	sphere.radius = 0.12
	sphere.height = 0.18
	var dmat = StandardMaterial3D.new()
	dmat.albedo_color = Palette.WARNING
	dmat.emission_enabled = true
	dmat.emission = Palette.WARNING
	dmat.emission_energy_multiplier = 0.85
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sphere.material = dmat
	diode_mi.mesh = sphere
	diode_mi.position = Vector3(0, 0.08, 0)
	mine.add_child(diode_mi)
	mine._diode_mat = dmat
	mine._mesh_node = diode_mi
	
	mine.add_to_group("tripmine")
	return mine

func _process(delta: float) -> void:
	if _triggered:
		_trigger_timer -= delta
		if _diode_mat != null:
			_diode_mat.emission = Palette.DANGER
			_diode_mat.albedo_color = Palette.DANGER
		if _trigger_timer <= 0.0:
			_detonate()
		return
	
	if not _armed:
		_arm_timer -= delta
		if _arm_timer <= 0.0:
			_armed = true
			if _diode_mat != null:
				_diode_mat.emission_energy_multiplier = 0.85
		return
	
	# Slow pulse when armed
	if _mesh_node != null:
		var pulse = 1.0 + 0.15 * sin(Time.get_ticks_msec() * 0.008)
		_mesh_node.scale = Vector3(pulse, pulse, pulse)
	
	# Scan for nearby enemies within proximity
	if is_inside_tree():
		for e in get_tree().get_nodes_in_group("enemy"):
			if e is EnemyUnit and is_instance_valid(e) and e.current_health > 0:
				if global_position.distance_to(e.global_position) <= 2.2:
					trigger()
					break

func trigger() -> void:
	if _triggered:
		return
	_triggered = true
	_trigger_timer = 0.18
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("deflect", 0.04, -8.0)

func _detonate() -> void:
	var parent = get_parent()
	var pos = global_position
	
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("break", 0.05, 0.0)
	
	DebrisBurst.spawn(parent, pos + Vector3(0, 0.4, 0), Palette.PRIMARY, 16, 6.5, 0.95)
	FloatingText.spawn(parent, pos + Vector3(0, 1.6, 0), "TRIPMINE BOOM!", Palette.PRIMARY, 46)
	
	if is_inside_tree():
		for host in get_tree().get_nodes_in_group("camera_host"):
			if host.has_method("shake_camera"):
				host.shake_camera(0.42, 0.25)
				break
		
		# Damage enemies in blast radius
		for e in get_tree().get_nodes_in_group("enemy"):
			if e is EnemyUnit and is_instance_valid(e):
				if pos.distance_to(e.global_position) <= _blast_radius:
					e.hit(_damage, _hardness)
					var push = e.global_position - pos
					push.y = 0.0
					if push.length_squared() > 0.001:
						e.apply_knockback(push.normalized() * 5.5)
		
		# Damage breakables in blast radius
		for b in get_tree().get_nodes_in_group("breakable"):
			if b is BreakableObject and is_instance_valid(b):
				if pos.distance_to(b.global_position) <= _blast_radius:
					b.hit(_damage, _hardness)
	
	tripmine_detonated.emit()
	queue_free()
