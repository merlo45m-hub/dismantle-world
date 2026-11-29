class_name PlayerController
extends CharacterBody3D

signal attack_performed(hit_result: Dictionary)

@export var move_speed: float = 6.0
@export var rotation_speed: float = 12.0
@export var attack_range: float = 2.2

var move_input: Vector2 = Vector2.ZERO
var _is_attacking: bool = false
var _attack_cooldown: float = 0.0

@onready var interact_ray: RayCast3D = $InteractRay

func _ready() -> void:
	add_to_group("player")

func _physics_process(delta: float) -> void:
	if _attack_cooldown > 0.0:
		_attack_cooldown = max(0.0, _attack_cooldown - delta)
	
	# Movement calculation
	var input_dir = Vector3(move_input.x, 0, move_input.y)
	if input_dir.length() > 0.1:
		velocity.x = input_dir.x * move_speed
		velocity.z = input_dir.z * move_speed
		
		# Rotate toward movement direction
		var target_angle = atan2(input_dir.x, input_dir.z)
		rotation.y = lerp_angle(rotation.y, target_angle, rotation_speed * delta)
	else:
		velocity.x = move_toward(velocity.x, 0, move_speed)
		velocity.z = move_toward(velocity.z, 0, move_speed)
	
	# Gravity
	if not is_on_floor():
		velocity.y -= 9.8 * delta
	else:
		velocity.y = 0.0
	
	move_and_slide()

func attack() -> Dictionary:
	if _attack_cooldown > 0.0:
		return {"success": false, "reason": "cooldown"}
	
	_attack_cooldown = 0.35
	
	var inv = get_node_or_null("/root/InventoryManager")
	var tier = inv.equipped_tool_tier if inv != null else 1
	var damage = inv.equipped_tool_damage if inv != null else 25.0
	
	# Raycast check forward
	if interact_ray != null and interact_ray.is_colliding():
		var collider = interact_ray.get_collider()
		if collider is BreakableObject:
			var res = collider.hit(damage, tier)
			attack_performed.emit(res)
			return res
	
	# Sphere/radius fallback check for closest breakable in front
	var closest_target: BreakableObject = null
	var closest_dist: float = attack_range
	var breakables = get_tree().get_nodes_in_group("breakable")
	
	for b in breakables:
		if b is BreakableObject and is_instance_valid(b):
			var to_obj = b.global_position - global_position
			var dist = to_obj.length()
			if dist <= attack_range:
				var forward = -transform.basis.z
				var dot = forward.dot(to_obj.normalized())
				if dot > 0.2 and dist < closest_dist:
					closest_dist = dist
					closest_target = b
	
	if closest_target != null:
		var res = closest_target.hit(damage, tier)
		attack_performed.emit(res)
		return res
	
	return {"success": false, "reason": "no_target"}
