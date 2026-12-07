class_name EnemyBolt
extends Node3D

var _dir: Vector3 = Vector3.FORWARD
var _speed: float = 11.5
var _damage: float = 12.0
var _life: float = 2.2

static var _bolt_mesh_cache: SphereMesh = null
static var _bolt_mat_cache: Dictionary = {}

static func _get_bolt_mesh() -> SphereMesh:
	if _bolt_mesh_cache == null:
		var sm: SphereMesh = SphereMesh.new()
		sm.radius = 0.18
		sm.height = 0.36
		sm.material = _get_bolt_mat(Palette.DANGER)
		_bolt_mesh_cache = sm
	return _bolt_mesh_cache

static func _get_bolt_mat(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html(true)
	if _bolt_mat_cache.has(key):
		return _bolt_mat_cache[key] as StandardMaterial3D
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.95
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bolt_mat_cache[key] = mat
	return mat

static func clear_caches() -> void:
	_bolt_mesh_cache = null
	_bolt_mat_cache.clear()

static func spawn(parent: Node, origin: Vector3, dir: Vector3, dmg: float = 12.0, speed: float = 11.5, color: Color = Color(-1.0, 0.0, 0.0)) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var b: EnemyBolt = EnemyBolt.new()
	b.add_to_group("enemy_bolt")
	var flat_dir: Vector3 = Vector3(dir.x, 0.0, dir.z)
	b._dir = flat_dir.normalized() if flat_dir.length_squared() > 0.0001 else Vector3.FORWARD
	b._damage = dmg
	b._speed = speed
	parent.add_child(b)
	b.global_position = Vector3(origin.x, 1.0, origin.z) + b._dir * 0.7
	
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = _get_bolt_mesh()
	if color.r >= 0.0:
		mi.material_override = _get_bolt_mat(color)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 70.0
	b.add_child(mi)

func _process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	global_position += _dir * (_speed * delta)
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if players.size() > 0 and is_instance_valid(players[0]):
		var p: Node3D = players[0] as Node3D
		if p != null and Vector2(global_position.x - p.global_position.x, global_position.z - p.global_position.z).length() <= 0.9:
			if p.get("_invuln_timer") != null and float(p.get("_invuln_timer")) > 0.0:
				FloatingText.spawn(get_parent(), p.global_position + Vector3(0, 1.9, 0), "EVADED!", Palette.SECONDARY, 34)
				if p.has_method("refund_stamina"):
					p.refund_stamina(12.0)
			elif p.has_method("take_damage"):
				p.take_damage(_damage)
			queue_free()
			return
	for b in get_tree().get_nodes_in_group("breakable"):
		if b is BreakableObject and is_instance_valid(b) and Vector2(global_position.x - b.global_position.x, global_position.z - b.global_position.z).length() <= 0.85:
			DebrisBurst.spawn(get_parent(), global_position, Palette.DANGER, 4, 2.0, 0.3)
			queue_free()
			return
