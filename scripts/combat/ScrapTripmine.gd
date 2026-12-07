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
var _warn_timer: float = 0.0
var _scan_timer: float = 0.0
var _diode_mat: StandardMaterial3D = null
var _ring_mat: StandardMaterial3D = null
var _mesh_node: MeshInstance3D = null

static var _base_mesh_cache: CylinderMesh = null
static var _diode_mesh_cache: SphereMesh = null
static var _ring_mesh_cache: CylinderMesh = null

static func get_cached_base_mesh() -> CylinderMesh:
	if _base_mesh_cache != null:
		return _base_mesh_cache
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.32
	cyl.bottom_radius = 0.36
	cyl.height = 0.10
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Palette.BORDER
	bmat.metallic = 0.65
	bmat.roughness = 0.38
	bmat.rim_enabled = true
	bmat.rim = 0.3
	bmat.rim_tint = 0.5
	cyl.material = bmat
	_base_mesh_cache = cyl
	return _base_mesh_cache

static func _get_diode_mesh() -> SphereMesh:
	if _diode_mesh_cache == null:
		_diode_mesh_cache = SphereMesh.new()
		_diode_mesh_cache.radius = 0.12
		_diode_mesh_cache.height = 0.18
	return _diode_mesh_cache

static func _get_ring_mesh() -> CylinderMesh:
	if _ring_mesh_cache == null:
		_ring_mesh_cache = CylinderMesh.new()
		_ring_mesh_cache.top_radius = 2.2
		_ring_mesh_cache.bottom_radius = 2.2
		_ring_mesh_cache.height = 0.02
	return _ring_mesh_cache

static func clear_caches() -> void:
	_base_mesh_cache = null
	_diode_mesh_cache = null
	_ring_mesh_cache = null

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
	base_mi.mesh = get_cached_base_mesh()
	base_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base_mi.visibility_range_end = 65.0
	mine.add_child(base_mi)
	
	# Glowing diode (shared geometry, lightweight per-mine material override)
	var diode_mi = MeshInstance3D.new()
	var dmat = StandardMaterial3D.new()
	dmat.albedo_color = Palette.WARNING
	dmat.emission_enabled = true
	dmat.emission = Palette.WARNING
	dmat.emission_energy_multiplier = 0.85
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	diode_mi.mesh = _get_diode_mesh()
	diode_mi.material_override = dmat
	diode_mi.position = Vector3(0, 0.08, 0)
	mine.add_child(diode_mi)
	mine._diode_mat = dmat
	mine._mesh_node = diode_mi
	
	# Proximity radius disc (shared geometry)
	var ring_mi = MeshInstance3D.new()
	var rmat = StandardMaterial3D.new()
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.albedo_color = Color(Palette.WARNING.r, Palette.WARNING.g, Palette.WARNING.b, 0.12)
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mi.mesh = _get_ring_mesh()
	ring_mi.material_override = rmat
	ring_mi.position = Vector3(0, 0.01, 0)
	mine.add_child(ring_mi)
	mine._ring_mat = rmat
	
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
	
	_scan_timer -= delta
	if _scan_timer > 0.0:
		return
	_scan_timer = 0.066
	var enemy_near: bool = false
	var enemy_detonate: bool = false
	if is_inside_tree():
		for e in get_tree().get_nodes_in_group("enemy"):
			if e is EnemyUnit and is_instance_valid(e) and e.current_health > 0:
				var dist = global_position.distance_to(e.global_position)
				if dist <= 2.2:
					enemy_detonate = true
					break
				elif dist <= 3.8:
					enemy_near = true
	
	if enemy_detonate:
		trigger()
		return
	
	# Proximity audio & haptic pulse warning
	if enemy_near:
		_warn_timer -= delta
		if _warn_timer <= 0.0:
			_warn_timer = 0.32
			var audio = get_node_or_null("/root/AudioManager")
			if audio != null:
				audio.play("deflect", 0.04, 1.8)
			var save = get_node_or_null("/root/SaveSystem")
			if save == null or save.saved_haptics:
				var players = get_tree().get_nodes_in_group("player")
				if not players.is_empty() and players[0] is Node3D:
					if global_position.distance_to(players[0].global_position) <= 6.0:
						Input.vibrate_handheld(30)
	else:
		_warn_timer = 0.0
	
	# Visual pulse & proximity warning state
	if _mesh_node != null:
		var speed_mult = 0.024 if enemy_near else 0.008
		var pulse = 1.0 + 0.18 * sin(Time.get_ticks_msec() * speed_mult)
		_mesh_node.scale = Vector3(pulse, pulse, pulse)
	
	if _diode_mat != null:
		var c = Palette.DANGER if enemy_near else Palette.WARNING
		_diode_mat.albedo_color = c
		_diode_mat.emission = c
	
	if _ring_mat != null:
		var rc = Palette.DANGER if enemy_near else Palette.WARNING
		var alpha = 0.28 if enemy_near else 0.12
		_ring_mat.albedo_color = Color(rc.r, rc.g, rc.b, alpha)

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
			if e is EnemyUnit and is_instance_valid(e) and e.current_health > 0.0:
				if pos.distance_to(e.global_position) <= _blast_radius:
					e.hit(_damage, _hardness)
					if e.current_health > 0.0 and e.has_method("apply_corrosion"):
						e.apply_corrosion(4.0)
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
