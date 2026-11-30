class_name LootPickup
extends Area3D

@export var item_id: String = "scrap_metal"
@export var amount: int = 1
@export var magnet_radius: float = 3.8
@export var vacuum_speed: float = 9.0

const ITEM_COLORS: Dictionary = {
	"scrap_wood": Color(0.68, 0.45, 0.22),
	"scrap_metal": Color(0.62, 0.68, 0.75),
	"stone_chunk": Color(0.50, 0.50, 0.52),
	"copper_wire": Color(0.85, 0.45, 0.18),
	"induction_motor": Color(1.0, 0.82, 0.15),
	"titanium_plate": Color(0.75, 0.85, 0.92),
	"hydraulic_pump": Color(0.20, 0.72, 0.90),
	"ceramic_turbine": Color(1.0, 0.55, 0.10),
	"superconductor": Color(0.55, 0.25, 0.95),
	"fusion_cell": Color(0.0, 0.95, 0.88),
	"medkit": Color(0.22, 0.96, 0.44),
	"overcharge": Color(1.0, 0.78, 0.08)
}

var _target: Node3D = null
var _collected: bool = false
var _bob_time: float = 0.0
var _trail: CPUParticles3D = null

static func spawn_loot(parent: Node, pos: Vector3, id: String, qty: int = 1) -> void:
	if parent == null:
		return
	var pickup = LootPickup.new()
	pickup.item_id = id
	pickup.amount = qty
	parent.add_child(pickup)
	pickup.global_position = pos
	
	var col = CollisionShape3D.new()
	var sphere = SphereShape3D.new()
	sphere.radius = 0.45
	col.shape = sphere
	pickup.add_child(col)
	
	var mesh_inst = MeshInstance3D.new()
	var box = BoxMesh.new()
	var is_rare = ItemCatalog.is_rare(id)
	box.size = Vector3(0.42, 0.42, 0.42) if is_rare else Vector3(0.28, 0.28, 0.28)
	var mat = StandardMaterial3D.new()
	var c = ItemCatalog.get_color(id)
	mat.albedo_color = c
	mat.roughness = 0.35
	if is_rare:
		mat.emission_enabled = true
		mat.emission = c
		mat.emission_energy_multiplier = 1.6
	box.material = mat
	mesh_inst.mesh = box
	pickup.add_child(mesh_inst)

func _ready() -> void:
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
	
	var mat = StandardMaterial3D.new()
	var c = ItemCatalog.get_color(item_id)
	mat.albedo_color = c
	mat.emission_enabled = true
	mat.emission = c
	mat.emission_energy_multiplier = 1.8
	
	var mesh = BoxMesh.new()
	mesh.size = Vector3(0.09, 0.09, 0.09)
	mesh.material = mat
	_trail.mesh = mesh
	add_child(_trail)

func _physics_process(delta: float) -> void:
	if _collected:
		return
	
	_bob_time += delta
	rotate_y(2.4 * delta)
	
	if _target == null:
		var inv = get_node_or_null("/root/InventoryManager")
		var eff_radius = 7.5 if (inv != null and inv.has_perk("magnet_coil")) else magnet_radius
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			var p = players[0] as Node3D
			if global_position.distance_to(p.global_position) <= eff_radius:
				_target = p
				if _trail != null:
					_trail.emitting = true
	else:
		if _trail != null and not _trail.emitting:
			_trail.emitting = true
		var dir = (_target.global_position + Vector3(0, 0.8, 0)) - global_position
		var dist = dir.length()
		if dist < 0.65:
			_collect()
		else:
			global_position += dir.normalized() * (vacuum_speed * delta * (1.0 + (magnet_radius - dist)))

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
		FloatingText.spawn(get_parent(), global_position + Vector3(0, 1.1, 0), "+%d HP" % int(heal_amt), Color(0.28, 0.98, 0.48), 36)
	elif item_id == "overcharge":
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0 and players[0].has_method("activate_overcharge"):
			players[0].activate_overcharge(8.0)
		FloatingText.spawn(get_parent(), global_position + Vector3(0, 1.2, 0), "OVERCHARGE! 8s", Color(1.0, 0.82, 0.12), 40)
	else:
		var inv = get_node_or_null("/root/InventoryManager")
		if inv != null:
			inv.add_item(item_id, amount)
		var c = ItemCatalog.get_color(item_id)
		FloatingText.spawn(get_parent(), global_position + Vector3(0, 1.0, 0), "+%d %s" % [amount, ItemCatalog.get_display_name(item_id)], c.lightened(0.25), 32)
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("pickup", 0.10, -6.0)
	queue_free()
