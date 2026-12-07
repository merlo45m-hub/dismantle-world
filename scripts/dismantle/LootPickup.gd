class_name LootPickup
extends Area3D

@export var item_id: String = "scrap_metal"
@export var amount: int = 1
@export var magnet_radius: float = 3.8
@export var vacuum_speed: float = 9.0

var _target: Node3D = null
var _cached_player: Node3D = null
var _scan_timer: float = 0.0
var _collected: bool = false
var _bob_time: float = 0.0
var _trail: CPUParticles3D = null
var _current_vel: Vector3 = Vector3.ZERO

static var _sphere_shape_cache: SphereShape3D = null
static var _loot_mesh_cache: Dictionary = {}
static var _beam_mesh_cache: Dictionary = {}
static var _trail_mesh_cache: Dictionary = {}

static func _get_shared_sphere_shape() -> SphereShape3D:
	if _sphere_shape_cache == null:
		_sphere_shape_cache = SphereShape3D.new()
		_sphere_shape_cache.radius = 0.45
	return _sphere_shape_cache

static func get_cached_loot_mesh(id: String) -> BoxMesh:
	if _loot_mesh_cache.has(id):
		return _loot_mesh_cache[id] as BoxMesh
	var box := BoxMesh.new()
	var is_rare: bool = ItemCatalog.is_rare(id) or id == "overcharge" or id == "medkit"
	box.size = Vector3(0.42, 0.42, 0.42) if is_rare else Vector3(0.28, 0.28, 0.28)
	var mat := StandardMaterial3D.new()
	var c: Color = ItemCatalog.get_color(id)
	mat.albedo_color = c
	mat.roughness = 0.35
	mat.metallic = 0.45 if id in ["scrap_metal", "copper_wire", "electronic_board", "steel_plate"] else 0.12
	mat.rim_enabled = true
	mat.rim = 0.35
	mat.rim_tint = 0.6
	mat.emission_enabled = true
	mat.emission = c
	mat.emission_energy_multiplier = 0.85 if is_rare else 0.25
	box.material = mat
	_loot_mesh_cache[id] = box
	return box

static func _get_cached_beam_mesh(id: String) -> CylinderMesh:
	if _beam_mesh_cache.has(id):
		return _beam_mesh_cache[id] as CylinderMesh
	var c: Color = ItemCatalog.get_color(id)
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.04
	cyl.bottom_radius = 0.12
	cyl.height = 2.8
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.albedo_color = Color(c.r, c.g, c.b, 0.65)
	bmat.emission_enabled = true
	bmat.emission = c
	bmat.emission_energy_multiplier = 0.9
	cyl.material = bmat
	_beam_mesh_cache[id] = cyl
	return cyl

static func _get_cached_trail_mesh(id: String) -> BoxMesh:
	if _trail_mesh_cache.has(id):
		return _trail_mesh_cache[id] as BoxMesh
	var mat := StandardMaterial3D.new()
	var c: Color = ItemCatalog.get_color(id)
	mat.albedo_color = c
	mat.emission_enabled = true
	mat.emission = c
	mat.emission_energy_multiplier = 0.85
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.09, 0.09, 0.09)
	mesh.material = mat
	_trail_mesh_cache[id] = mesh
	return mesh

static func clear_caches() -> void:
	_sphere_shape_cache = null
	_loot_mesh_cache.clear()
	_beam_mesh_cache.clear()
	_trail_mesh_cache.clear()

static func spawn_loot(parent: Node, pos: Vector3, id: String, qty: int = 1) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var pickup = LootPickup.new()
	pickup.item_id = id
	pickup.amount = qty
	pickup.add_to_group("loot_pickup")
	parent.add_child(pickup)
	pickup.global_position = pos
	
	var col = CollisionShape3D.new()
	col.shape = _get_shared_sphere_shape()
	pickup.add_child(col)
	
	var mesh_inst = MeshInstance3D.new()
	var is_rare = ItemCatalog.is_rare(id) or id == "overcharge" or id == "medkit"
	mesh_inst.mesh = get_cached_loot_mesh(id)
	mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh_inst.visibility_range_end = 65.0
	mesh_inst.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	pickup.add_child(mesh_inst)

	if is_rare:
		var beam = MeshInstance3D.new()
		beam.name = "BeamPillar"
		beam.mesh = _get_cached_beam_mesh(id)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.position = Vector3(0, 1.4, 0)
		pickup.add_child(beam)

func _ready() -> void:
	add_to_group("loot_pickup")
	collision_layer = 0
	collision_mask = 2 # Player layer
	body_entered.connect(_on_body_entered)
	_setup_trail()

func _setup_trail() -> void:
	_trail = CPUParticles3D.new()
	_trail.emitting = false
	_trail.amount = 6
	_trail.lifetime = 0.20
	_trail.explosiveness = 0.0
	_trail.randomness = 0.2
	_trail.gravity = Vector3(0, 0.4, 0)
	_trail.mesh = _get_cached_trail_mesh(item_id)
	add_child(_trail)

func _physics_process(delta: float) -> void:
	if _collected:
		return
	
	_bob_time += delta
	rotate_y(2.4 * delta)
	
	var inv = get_node_or_null("/root/InventoryManager")
	var has_drone = (inv != null and inv.has_perk("salvage_drone"))
	var has_coil = (inv != null and inv.has_perk("magnet_coil"))
	var eff_radius = 12.0 if has_drone else (7.5 if has_coil else magnet_radius)
	
	if _target == null:
		_scan_timer -= delta
		if _scan_timer > 0.0:
			return
		_scan_timer = 0.1
		if _cached_player == null or not is_instance_valid(_cached_player):
			var players = get_tree().get_nodes_in_group("player")
			if players.size() > 0 and players[0] is Node3D:
				_cached_player = players[0] as Node3D
		if _cached_player != null:
			if global_position.distance_to(_cached_player.global_position) <= eff_radius:
				_target = _cached_player
				if _trail != null:
					_trail.emitting = true
				if (has_coil or has_drone) and _cached_player.has_method("pulse_magnet"):
					_cached_player.pulse_magnet()
	else:
		if _trail != null and not _trail.emitting:
			_trail.emitting = true
		var to_target = (_target.global_position + Vector3(0, 0.85, 0)) - global_position
		var dist = to_target.length()
		if dist < 0.70:
			_collect()
		else:
			var pull_accel = 38.0 if has_drone else (26.0 if has_coil else 16.0)
			var boost_factor = 5.0 if has_drone else 3.5
			var max_spd = 32.0 if has_drone else 24.0
			var speed_boost = clampf(vacuum_speed * (1.0 + boost_factor / max(dist, 0.4)), 8.0, max_spd)
			var target_vel = to_target.normalized() * speed_boost
			_current_vel = _current_vel.move_toward(target_vel, pull_accel * delta)
			global_position += _current_vel * delta

func pull_to_target(target: Node3D, boost_spd: float = 18.0) -> void:
	if _collected or target == null:
		return
	_target = target
	vacuum_speed = max(vacuum_speed, boost_spd)
	if _trail != null:
		_trail.emitting = true

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_collect()

func _collect() -> void:
	if _collected:
		return
	_collected = true
	if _trail != null:
		_trail.emitting = false
	if item_id == "medkit":
		var heal_amt = 35.0 * float(max(1, amount))
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0 and players[0].has_method("heal"):
			players[0].heal(heal_amt)
		FloatingText.spawn(get_parent(), global_position + Vector3(0, 1.1, 0), "+%d HP" % int(heal_amt), Palette.SUCCESS, 36)
	elif item_id == "overcharge":
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0 and players[0].has_method("activate_overcharge"):
			players[0].activate_overcharge(8.0)
		FloatingText.spawn(get_parent(), global_position + Vector3(0, 1.2, 0), "OVERCHARGE! 8s", Palette.ACCENT, 40)
	else:
		var inv = get_node_or_null("/root/InventoryManager")
		if inv != null:
			inv.add_item(item_id, amount)
		var c = ItemCatalog.get_color(item_id)
		FloatingText.spawn(get_parent(), global_position + Vector3(0, 1.0, 0), "+%d %s" % [amount, ItemCatalog.get_display_name(item_id)], Palette.TEXT, 32)
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("pickup", 0.10, -6.0)
	queue_free()
