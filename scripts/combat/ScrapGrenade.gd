class_name ScrapGrenade
extends Node3D

var _vel: Vector3 = Vector3.ZERO
var _fuse: float = 0.60
var _blast_radius: float = 4.8
var _damage: float = 145.0
var _hardness: int = 2

static var _grenade_mesh_cache: SphereMesh = null
static var _blast_ring_mesh_cache: TorusMesh = null

static func get_cached_grenade_mesh() -> SphereMesh:
	if _grenade_mesh_cache != null:
		return _grenade_mesh_cache
	var sphere := SphereMesh.new()
	sphere.radius = 0.22
	sphere.height = 0.44
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Palette.PRIMARY
	mat.metallic = 0.65
	mat.roughness = 0.32
	mat.rim_enabled = true
	mat.rim = 0.35
	mat.rim_tint = 0.6
	mat.emission_enabled = true
	mat.emission = Palette.PRIMARY
	mat.emission_energy_multiplier = 0.85
	sphere.material = mat
	_grenade_mesh_cache = sphere
	return _grenade_mesh_cache

static func get_cached_blast_ring_mesh() -> TorusMesh:
	if _blast_ring_mesh_cache != null:
		return _blast_ring_mesh_cache
	var torus := TorusMesh.new()
	torus.inner_radius = 0.75
	torus.outer_radius = 1.0
	torus.rings = 18
	torus.ring_segments = 6
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(Palette.PRIMARY.r, Palette.PRIMARY.g, Palette.PRIMARY.b, 0.85)
	rmat.emission_enabled = true
	rmat.emission = Palette.PRIMARY
	rmat.emission_energy_multiplier = 0.85
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	torus.material = rmat
	_blast_ring_mesh_cache = torus
	return _blast_ring_mesh_cache

static func clear_caches() -> void:
	_grenade_mesh_cache = null
	_blast_ring_mesh_cache = null

static func launch(parent: Node, origin: Vector3, forward_dir: Vector3, hardness_tier: int) -> ScrapGrenade:
	if parent == null:
		return null
	var g = ScrapGrenade.new()
	g.add_to_group("grenade")
	g._vel = forward_dir.normalized() * 10.5 + Vector3(0, 5.2, 0)
	g._hardness = hardness_tier
	parent.add_child(g)
	g.global_position = origin + Vector3(0, 1.1, 0)
	
	var mi = MeshInstance3D.new()
	mi.mesh = get_cached_grenade_mesh()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 70.0
	g.add_child(mi)
	return g

func _process(delta: float) -> void:
	_fuse -= delta
	_vel.y -= 14.5 * delta
	global_position += _vel * delta
	if global_position.y < 0.25:
		global_position.y = 0.25
		_vel.y = abs(_vel.y) * 0.35
		_vel.x *= 0.7
		_vel.z *= 0.7
	
	if _fuse <= 0.0:
		_detonate()

func _detonate() -> void:
	var parent = get_parent()
	var pos = global_position
	
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("break", 0.05, 0.0)
	
	DebrisBurst.spawn(parent, pos + Vector3(0, 0.4, 0), Palette.PRIMARY, 14, 6.0, 0.95)
	FloatingText.spawn(parent, pos + Vector3(0, 1.5, 0), "BOOM!", Palette.PRIMARY, 48)
	if parent != null:
		var ring = MeshInstance3D.new()
		ring.mesh = get_cached_blast_ring_mesh()
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(ring)
		ring.global_position = Vector3(pos.x, 0.15, pos.z)
		var rt = ring.create_tween()
		rt.tween_property(ring, "scale", Vector3(4.8, 1.0, 4.8), 0.24)
		rt.tween_callback(ring.queue_free)
	if is_inside_tree():
		for host in get_tree().get_nodes_in_group("camera_host"):
			if host.has_method("shake_camera"):
				host.shake_camera(0.38, 0.24)
				break

		# Damage enemies in blast radius + radial blast knockback
		for e in get_tree().get_nodes_in_group("enemy"):
			if e is EnemyUnit and is_instance_valid(e) and e.current_health > 0.0:
				if pos.distance_to(e.global_position) <= _blast_radius:
					e.hit(_damage, _hardness)
					if e.current_health > 0.0:
						if e.has_method("apply_burn"):
							e.apply_burn(12.0, 3.0)
						var push: Vector3 = e.global_position - pos
						push.y = 0.0
						if push.length_squared() > 0.001 and e.has_method("apply_knockback"):
							e.apply_knockback(push.normalized() * 7.5)

		# Damage breakables in blast radius
		for b in get_tree().get_nodes_in_group("breakable"):
			if b is BreakableObject and is_instance_valid(b):
				if pos.distance_to(b.global_position) <= _blast_radius:
					b.hit(_damage, _hardness)
	
	queue_free()
