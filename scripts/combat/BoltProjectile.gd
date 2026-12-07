class_name BoltProjectile
extends Node3D

var _dir: Vector3 = Vector3.FORWARD
var _speed: float = 24.0
var _damage: float = 38.0
var _traveled: float = 0.0
var _max_range: float = 16.0
var _shock_duration: float = 0.0

static var _bolt_mesh_cache: BoxMesh = null

static func get_cached_bolt_mesh() -> BoxMesh:
	if _bolt_mesh_cache != null:
		return _bolt_mesh_cache
	var bm := BoxMesh.new()
	bm.size = Vector3(0.14, 0.14, 0.55)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Palette.INFO
	mat.emission_enabled = true
	mat.emission = Palette.INFO
	mat.emission_energy_multiplier = 0.85
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.material = mat
	_bolt_mesh_cache = bm
	return _bolt_mesh_cache

static func clear_caches() -> void:
	_bolt_mesh_cache = null

func get_pierce_hardness() -> int:
	var inv = get_node_or_null("/root/InventoryManager") if is_inside_tree() else null
	var tool_tier: int = int(inv.equipped_tool_tier) if inv != null else 1
	return maxi(2, tool_tier - 1)

static func spawn(parent: Node, origin: Vector3, direction: Vector3, damage: float = 38.0, shock_duration: float = 0.0) -> BoltProjectile:
	if parent == null:
		return null
	var b = BoltProjectile.new()
	b._dir = Vector3(direction.x, 0.0, direction.z).normalized()
	if b._dir.length_squared() < 0.001:
		b._dir = Vector3.FORWARD
	b._damage = damage
	b._shock_duration = shock_duration
	parent.add_child(b)
	b.global_position = origin + Vector3(0, 0.95, 0) + b._dir * 0.65
	b.rotation.y = atan2(b._dir.x, b._dir.z)
	
	var mi = MeshInstance3D.new()
	mi.mesh = get_cached_bolt_mesh()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 70.0
	b.add_child(mi)
	return b

func _process(delta: float) -> void:
	var step = _speed * delta
	global_position += _dir * step
	_traveled += step
	
	if is_inside_tree():
		for e in get_tree().get_nodes_in_group("enemy"):
			if e is EnemyUnit and is_instance_valid(e) and e.current_health > 0.0:
				var d = Vector2(global_position.x - e.global_position.x, global_position.z - e.global_position.z).length()
				if d <= 0.95:
					e.hit(_damage, get_pierce_hardness())
					if _shock_duration > 0.0 and e.has_method("apply_shock"):
						e.apply_shock(_shock_duration)
					DebrisBurst.spawn(get_parent(), global_position, Palette.INFO, 4, 2.5, 0.35)
					queue_free()
					return
		for b in get_tree().get_nodes_in_group("breakable"):
			if b is BreakableObject and is_instance_valid(b):
				var bd = Vector2(global_position.x - b.global_position.x, global_position.z - b.global_position.z).length()
				if bd <= 0.85:
					b.hit(_damage * 0.65, get_pierce_hardness())
					DebrisBurst.spawn(get_parent(), global_position, Palette.INFO, 4, 2.2, 0.30)
					queue_free()
					return
	
	if _traveled >= _max_range:
		queue_free()
