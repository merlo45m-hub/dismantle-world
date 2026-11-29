extends Node3D

@onready var player: PlayerController = $Player
@onready var hud: HUD = $HUD
@onready var camera: Camera3D = $Camera3D
@onready var transport_hub: TransportHub = $TransportHub

var camera_offset: Vector3 = Vector3(0, 10, 8)

func _ready() -> void:
	if hud != null and player != null:
		hud.setup_player(player)
	
	if transport_hub != null and hud != null:
		transport_hub.interact_available.connect(hud.show_transport_hub)
		transport_hub.interact_unavailable.connect(hud.hide_transport_hub)
	
	if player != null and camera != null:
		camera.global_position = player.global_position + camera_offset
		camera.look_at(player.global_position + Vector3(0, 1.0, 0), Vector3.UP)

func _process(delta: float) -> void:
	if player != null and camera != null:
		var target_pos = player.global_position + camera_offset
		camera.global_position = camera.global_position.lerp(target_pos, 6.0 * delta)
