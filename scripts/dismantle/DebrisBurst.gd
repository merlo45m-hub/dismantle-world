class_name DebrisBurst
extends Node3D

static var _pool: Array[DebrisBurst] = []

var _chunks: Array[Dictionary] = []
var _age: float = 0.0
var _lifetime: float = 0.85

static func clear_pool() -> void:
	for b in _pool:
		if is_instance_valid(b):
			b.queue_free()
	_pool.clear()

static func spawn(parent: Node, origin: Vector3, color: Color, count: int = 8, spread: float = 3.5, lifetime: float = 0.85) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var burst: DebrisBurst = null
	for i in range(_pool.size() - 1, -1, -1):
		var candidate: DebrisBurst = _pool[i]
		if not is_instance_valid(candidate):
			_pool.remove_at(i)
		elif not candidate.visible:
			burst = candidate
			break
	if burst == null:
		burst = DebrisBurst.new()
		if _pool.size() < 12:
			_pool.append(burst)
		parent.add_child(burst)
		burst._init_chunks(color, count, spread)
	else:
		if burst.get_parent() != parent:
			burst.reparent(parent)
		burst._reset_chunks(color, count, spread)
	burst._age = 0.0
	burst._lifetime = lifetime
	burst.global_position = origin
	burst.visible = true
	burst.set_process(true)

func _reset_chunks(color: Color, _count: int, spread: float) -> void:
	for c in _chunks:
		var n: MeshInstance3D = c["node"]
		n.position = Vector3.ZERO
		n.rotation = Vector3.ZERO
		n.scale = Vector3.ONE
		if n.mesh is BoxMesh and (n.mesh as BoxMesh).material is StandardMaterial3D:
			((n.mesh as BoxMesh).material as StandardMaterial3D).albedo_color = color
		c["vel"] = Vector3(randf_range(-spread, spread), randf_range(2.2, 4.8), randf_range(-spread, spread))

func _init_chunks(color: Color, count: int, spread: float) -> void:
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.8
	
	var box = BoxMesh.new()
	box.size = Vector3(0.18, 0.18, 0.18)
	box.material = mat
	
	for i in range(count):
		var mi = MeshInstance3D.new()
		mi.mesh = box
		var scale_f = randf_range(0.55, 1.35)
		mi.scale = Vector3(scale_f, scale_f, scale_f)
		add_child(mi)
		
		var vel = Vector3(
			randf_range(-spread, spread),
			randf_range(2.2, 4.8),
			randf_range(-spread, spread)
		)
		var rot = Vector3(
			randf_range(-6.0, 6.0),
			randf_range(-6.0, 6.0),
			randf_range(-6.0, 6.0)
		)
		_chunks.append({"node": mi, "vel": vel, "rot": rot})

func _process(delta: float) -> void:
	_age += delta
	if _age >= _lifetime:
		if self in _pool:
			visible = false
			set_process(false)
		else:
			queue_free()
		return
	
	var fade = 1.0 - (_age / _lifetime)
	for c in _chunks:
		var n: MeshInstance3D = c["node"]
		var vel: Vector3 = c["vel"]
		vel.y -= 13.5 * delta
		c["vel"] = vel
		n.position += vel * delta
		n.rotation += c["rot"] * delta
		n.scale = Vector3.ONE * max(0.05, fade)
