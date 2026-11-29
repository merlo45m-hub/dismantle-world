class_name BreakableObject
extends StaticBody3D

signal hit_received(damage: float, remaining_health: float)
signal deflected(required_tier: int)
signal broken()

@export var object_id: int = 0
@export var hardness_tier: int = HardnessData.Tier.FRAGILE
@export var max_health: float = 50.0
@export var drop_item_id: String = "scrap_metal"
@export var drop_amount_min: int = 1
@export var drop_amount_max: int = 3
@export var mesh_path: NodePath

var current_health: float = 50.0
var chunk_coord: Vector2i = Vector2i.ZERO
var _mesh_node: Node3D = null

func _ready() -> void:
	current_health = max_health
	add_to_group("breakable")
	
	if not mesh_path.is_empty():
		_mesh_node = get_node_or_null(mesh_path)
	
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		chunk_coord = save.get_chunk_coord(global_position)
		if save.is_object_destroyed(chunk_coord, object_id):
			queue_free()

func hit(damage: float, attacker_hardness: int) -> Dictionary:
	if attacker_hardness < hardness_tier:
		deflected.emit(hardness_tier)
		_play_deflect_effect()
		return {
			"success": false,
			"deflected": true,
			"required_tier": hardness_tier
		}
	
	current_health = max(0.0, current_health - damage)
	hit_received.emit(damage, current_health)
	_play_hit_shake()
	
	if current_health <= 0.0:
		_break_down()
		return {
			"success": true,
			"destroyed": true
		}
	
	return {
		"success": true,
		"destroyed": false,
		"health": current_health
	}

func _play_hit_shake() -> void:
	if _mesh_node == null:
		return
	var orig_pos = _mesh_node.position
	var tween = create_tween()
	var offset = Vector3(randf_range(-0.06, 0.06), 0.0, randf_range(-0.06, 0.06))
	tween.tween_property(_mesh_node, "position", orig_pos + offset, 0.04)
	tween.tween_property(_mesh_node, "position", orig_pos, 0.04)

func _play_deflect_effect() -> void:
	if _mesh_node == null:
		return
	var orig_pos = _mesh_node.position
	var tween = create_tween()
	tween.tween_property(_mesh_node, "position", orig_pos + Vector3(0, 0.04, 0), 0.03)
	tween.tween_property(_mesh_node, "position", orig_pos, 0.03)

func _break_down() -> void:
	broken.emit()
	
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.mark_object_destroyed(chunk_coord, object_id)
	
	_spawn_drops()
	queue_free()

func _spawn_drops() -> void:
	var count = randi_range(drop_amount_min, drop_amount_max)
	for i in range(count):
		var pickup = LootPickup.new()
		pickup.item_id = drop_item_id
		pickup.amount = 1
		get_parent().add_child(pickup)
		var jitter = Vector3(randf_range(-0.8, 0.8), 0.5, randf_range(-0.8, 0.8))
		pickup.global_position = global_position + jitter
		
		# Simple visual representation for the pickup
		var mesh_inst = MeshInstance3D.new()
		var box = BoxMesh.new()
		box.size = Vector3(0.3, 0.3, 0.3)
		mesh_inst.mesh = box
		pickup.add_child(mesh_inst)
