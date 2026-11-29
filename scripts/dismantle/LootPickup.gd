class_name LootPickup
extends Area3D

@export var item_id: String = "scrap_metal"
@export var amount: int = 1
@export var magnet_radius: float = 3.5
@export var vacuum_speed: float = 8.0

var _target: Node3D = null
var _collected: bool = false

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 # Player layer
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	if _collected:
		return
	
	rotate_y(2.0 * delta)
	
	if _target == null:
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			var p = players[0] as Node3D
			if global_position.distance_to(p.global_position) <= magnet_radius:
				_target = p
	else:
		var dir = (_target.global_position + Vector3(0, 0.8, 0)) - global_position
		var dist = dir.length()
		if dist < 0.6:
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
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null:
		inv.add_item(item_id, amount)
	queue_free()
