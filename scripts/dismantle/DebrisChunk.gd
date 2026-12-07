class_name DebrisChunk
extends Node3D

static var _active_chunks: Array[DebrisChunk] = []
static var _unit_box_cache: BoxMesh = null
static var _mat_cache: Dictionary = {}
const MAX_ACTIVE_CHUNKS: int = 24

var velocity: Vector3 = Vector3.ZERO
var angular_velocity: Vector3 = Vector3.ZERO
var _age: float = 0.0
var _lifetime: float = 2.4
var _fade_duration: float = 0.7
var _base_scale: Vector3 = Vector3.ONE
var _mesh_inst: MeshInstance3D = null
var _settled: bool = false

static func _get_unit_box() -> BoxMesh:
	if _unit_box_cache == null:
		_unit_box_cache = BoxMesh.new()
		_unit_box_cache.size = Vector3.ONE
	return _unit_box_cache

static func _get_cached_mat(key: String, col: Color, rough: float, metal: float, emissive: bool) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key] as StandardMaterial3D
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat.albedo_color = col
	mat.roughness = rough
	mat.metallic = metal
	if emissive:
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 0.75
	mat.rim_enabled = true
	mat.rim = 0.18
	mat.rim_tint = 0.5
	_mat_cache[key] = mat
	return mat

static func clear_all() -> void:
	for chunk in _active_chunks:
		if is_instance_valid(chunk):
			chunk.queue_free()
	_active_chunks.clear()

static func clear_caches() -> void:
	_unit_box_cache = null
	_mat_cache.clear()

static func get_active_count() -> int:
	return _active_chunks.size()

static func spawn_burst(parent: Node, origin: Vector3, tier: int, item_id: String = "scrap_metal", count: int = 3) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	
	count = mini(count, MAX_ACTIVE_CHUNKS)
	
	# Despawn oldest chunks if exceeding budget
	while _active_chunks.size() + count > MAX_ACTIVE_CHUNKS and not _active_chunks.is_empty():
		var oldest = _active_chunks.pop_front()
		if is_instance_valid(oldest):
			oldest.queue_free()
	
	for i in range(count):
		var chunk = DebrisChunk.new()
		parent.add_child(chunk)
		chunk.global_position = origin + Vector3(randf_range(-0.25, 0.25), randf_range(0.2, 0.6), randf_range(-0.25, 0.25))
		chunk._configure(tier, item_id)
		_active_chunks.append(chunk)

func _configure(tier: int, item_id: String) -> void:
	var color: Color = ItemCatalog.get_color(item_id)
	var mat: StandardMaterial3D = null
	var dims: Vector3 = Vector3(0.24, 0.06, 0.24)
	
	if item_id == "scrap_wood" or (tier <= 1 and item_id != "scrap_plastic" and item_id != "scrap_resin" and item_id != "scrap_cloth"):
		dims = Vector3(randf_range(0.08, 0.14), randf_range(0.06, 0.10), randf_range(0.32, 0.46))
		mat = _get_cached_mat("wood", Palette.BORDER, 0.65, 0.0, false)
	elif item_id == "scrap_plastic" or item_id == "scrap_resin":
		dims = Vector3(randf_range(0.12, 0.22), randf_range(0.03, 0.07), randf_range(0.14, 0.24))
		mat = _get_cached_mat("poly_" + item_id, color, 0.32, 0.0, false)
	elif item_id == "scrap_cloth":
		dims = Vector3(randf_range(0.16, 0.28), 0.02, randf_range(0.16, 0.28))
		mat = _get_cached_mat("cloth", color, 0.88, 0.0, false)
	elif item_id == "stone_chunk" or item_id == "brick_fragment" or tier == 3:
		dims = Vector3(randf_range(0.18, 0.26), randf_range(0.16, 0.22), randf_range(0.18, 0.26))
		var scol: Color = Palette.SURFACE_RAISED if item_id == "stone_chunk" else Palette.BORDER
		mat = _get_cached_mat("stone_" + item_id, scol, 0.72, 0.0, false)
	elif tier >= 5 or item_id == "superconductor" or item_id == "fusion_cell" or item_id == "titanium_plate":
		dims = Vector3(randf_range(0.20, 0.34), randf_range(0.04, 0.08), randf_range(0.18, 0.28))
		mat = _get_cached_mat("rare_" + item_id, color, 0.45, 0.8, true)
	else:
		dims = Vector3(randf_range(0.22, 0.36), randf_range(0.04, 0.09), randf_range(0.18, 0.30))
		mat = _get_cached_mat("metal", Palette.METAL_MID, 0.55, 0.75, false)
	
	_base_scale = dims
	_mesh_inst = MeshInstance3D.new()
	_mesh_inst.mesh = _get_unit_box()
	_mesh_inst.material_override = mat
	_mesh_inst.scale = _base_scale
	_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh_inst.visibility_range_end = 55.0
	_mesh_inst.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(_mesh_inst)
	
	var spread: float = 3.6
	velocity = Vector3(randf_range(-spread, spread), randf_range(3.2, 5.6), randf_range(-spread, spread))
	angular_velocity = Vector3(randf_range(-9.0, 9.0), randf_range(-9.0, 9.0), randf_range(-9.0, 9.0))
	rotation = Vector3(randf_range(0, TAU), randf_range(0, TAU), randf_range(0, TAU))

func _process(delta: float) -> void:
	_age += delta
	if _age >= _lifetime:
		_cleanup()
		return
	
	if not _settled:
		velocity.y -= 14.0 * delta
		global_position += velocity * delta
		
		rotate_x(angular_velocity.x * delta)
		rotate_y(angular_velocity.y * delta)
		rotate_z(angular_velocity.z * delta)
		
		# Ground bounce check (terrain level at y = 0.06)
		if global_position.y <= 0.06:
			global_position.y = 0.06
			if abs(velocity.y) > 0.8:
				velocity.y = -velocity.y * 0.40
				velocity.x *= 0.65
				velocity.z *= 0.65
				angular_velocity *= 0.55
			else:
				velocity = Vector3.ZERO
				angular_velocity = Vector3.ZERO
				_settled = true
	
	# Smooth shrink-out during the last fraction of lifetime (reuses shared material without allocation)
	var fade_start = _lifetime - _fade_duration
	if _age >= fade_start and _mesh_inst != null:
		var t = clampf((_lifetime - _age) / _fade_duration, 0.02, 1.0)
		_mesh_inst.scale = _base_scale * t

func _cleanup() -> void:
	_active_chunks.erase(self)
	queue_free()

func _exit_tree() -> void:
	_active_chunks.erase(self)
