extends Node3D

@onready var player: PlayerController = $Player
@onready var hud: HUD = $HUD
@onready var camera: Camera3D = $Camera3D

var camera_offset: Vector3 = Vector3(0, 12.5, 9.5)

func _ready() -> void:
	if hud != null and player != null:
		hud.setup_player(player)
	
	var wp = get_node_or_null("/root/WorldProgression")
	var whm = get_node_or_null("/root/WorldHopManager")
	var start_region = wp.current_region if wp != null else 1
	if whm != null:
		whm.register_host($WorldRoot, hud)
		whm.load_initial_region(start_region)
	
	if player != null and camera != null:
		camera.global_position = player.global_position + camera_offset
		camera.look_at(player.global_position + Vector3(0, 0.8, 0), Vector3.UP)

func _process(delta: float) -> void:
	if player != null and camera != null:
		var target_pos = player.global_position + camera_offset
		camera.global_position = camera.global_position.lerp(target_pos, 7.0 * delta)
