extends Node3D

@onready var player: PlayerController = $Player
@onready var hud: HUD = $HUD
@onready var camera: Camera3D = $Camera3D

var camera_offset: Vector3 = Vector3(0, 12.5, 9.5)
var _look_ahead: Vector3 = Vector3.ZERO
var _shake_intensity: float = 0.0
var _shake_timer: float = 0.0
var _needs_tick_timer: float = 0.0

func _ready() -> void:
	add_to_group("camera_host")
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

func shake_camera(intensity: float = 0.22, duration: float = 0.16) -> void:
	var save = get_node_or_null("/root/SaveSystem")
	if save != null and not save.saved_shake:
		return
	_shake_intensity = max(_shake_intensity, intensity)
	_shake_timer = max(_shake_timer, duration)

func _process(delta: float) -> void:
	if player != null and camera != null:
		var vel_ahead: Vector3 = Vector3(player.velocity.x, 0.0, player.velocity.z) * 0.24
		_look_ahead = _look_ahead.lerp(vel_ahead, 4.5 * delta)
		var target_pos = player.global_position + camera_offset + _look_ahead
		var base_pos = camera.global_position.lerp(target_pos, 7.0 * delta)
		if _shake_timer > 0.0:
			_shake_timer = max(0.0, _shake_timer - delta)
			var jitter = Vector3(
				randf_range(-_shake_intensity, _shake_intensity),
				randf_range(-_shake_intensity * 0.6, _shake_intensity * 0.6),
				randf_range(-_shake_intensity, _shake_intensity)
			)
			camera.global_position = base_pos + jitter
			if _shake_timer <= 0.0:
				_shake_intensity = 0.0
		else:
			camera.global_position = base_pos
	_needs_tick_timer += delta
	if _needs_tick_timer >= 10.0:
		_needs_tick_timer = 0.0
		var needs = get_node_or_null("/root/NeedsSystem")
		if needs != null:
			var dnc = get_node_or_null("/root/DayNightCycle")
			var is_night: bool = (dnc != null and str(dnc.get("current_phase")) == "night")
			needs.tick(0.05, 22.0, false, is_night)
