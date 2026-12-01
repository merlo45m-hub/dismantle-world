extends Node

## SensorySystem - Manages sound propagation, smell tracking, and stealth mechanics
## Singleton autoload for sensory simulation

class_name SensorySystem

signal sound_detected(listener_id: int, source: String, position: Vector3, volume: float)
signal smell_detected(listener_id: int, smell_type: String, position: Vector3, intensity: float)
signal player_detected(zombie_id: int, detection_type: String, confidence: float)

## Sound Event Definitions
const SOUND_EVENTS: Dictionary = {
	"footstep_walk": {"volume": 0.2, "range": 5.0, "frequency": "low"},
	"footstep_run": {"volume": 0.5, "range": 15.0, "frequency": "low"},
	"footstep_sprint": {"volume": 0.8, "range": 25.0, "frequency": "low"},
	"footstep_crouch_walk": {"volume": 0.05, "range": 2.0, "frequency": "low"},
	"footstep_crouch_run": {"volume": 0.15, "range": 5.0, "frequency": "low"},
	"jump_land": {"volume": 0.3, "range": 8.0, "frequency": "mid"},
	"gunshot_pistol": {"volume": 1.0, "range": 50.0, "frequency": "high"},
	"gunshot_rifle": {"volume": 1.0, "range": 100.0, "frequency": "high"},
	"explosion": {"volume": 1.0, "range": 200.0, "frequency": "low"},
	"breaking_object": {"volume": 0.6, "range": 30.0, "frequency": "mid"},
	"crafting": {"volume": 0.3, "range": 10.0, "frequency": "mid"},
	"door_open": {"volume": 0.4, "range": 15.0, "frequency": "mid"},
	"door_close": {"volume": 0.4, "range": 15.0, "frequency": "mid"},
	"vocalization": {"volume": 0.5, "range": 20.0, "frequency": "mid"},
	"glass_break": {"volume": 0.7, "range": 25.0, "frequency": "high"},
	"metal_impact": {"volume": 0.8, "range": 40.0, "frequency": "high"},
	"wood_break": {"volume": 0.5, "range": 20.0, "frequency": "low"},
	"vehicle_engine": {"volume": 0.6, "range": 60.0, "frequency": "low"},
	"generator": {"volume": 0.5, "range": 40.0, "frequency": "low"}
}

## Smell Definitions
const SMELL_TYPES: Dictionary = {
	"fresh_blood": {"intensity": 1.0, "base_range": 30.0, "duration": 600.0, "wind_factor": 1.5},
	"old_blood": {"intensity": 0.5, "base_range": 15.0, "duration": 3600.0, "wind_factor": 1.2},
	"fresh_corpse": {"intensity": 0.8, "base_range": 25.0, "duration": 1800.0, "wind_factor": 1.3},
	"rotting_corpse": {"intensity": 1.0, "base_range": 50.0, "duration": 7200.0, "wind_factor": 1.5},
	"cooking_food": {"intensity": 0.6, "base_range": 20.0, "duration": 300.0, "wind_factor": 1.2},
	"chemical_fire": {"intensity": 0.9, "base_range": 100.0, "duration": 1800.0, "wind_factor": 2.0},
	"radiation": {"intensity": 0.5, "base_range": 10.0, "duration": -1.0, "wind_factor": 1.0},
	"spoiled_food": {"intensity": 0.7, "base_range": 15.0, "duration": 3600.0, "wind_factor": 1.1},
	"chemical_spill": {"intensity": 0.9, "base_range": 30.0, "duration": 3600.0, "wind_factor": 1.5}
}

## Zombie Sensory Profiles
const ZOMBIE_SENSORY_PROFILES: Dictionary = {
	"shambler": {"hearing_range": 15.0, "smell_range": 20.0, "vision_range": 15.0, "alertness": 0.5},
	"runner": {"hearing_range": 25.0, "smell_range": 15.0, "vision_range": 20.0, "alertness": 0.8},
	"bloater": {"hearing_range": 10.0, "smell_range": 40.0, "vision_range": 10.0, "alertness": 0.4},
	"screamer": {"hearing_range": 50.0, "smell_range": 20.0, "vision_range": 30.0, "alertness": 0.9},
	"tank": {"hearing_range": 20.0, "smell_range": 30.0, "vision_range": 20.0, "alertness": 0.6},
	"stalker": {"hearing_range": 30.0, "smell_range": 30.0, "vision_range": 25.0, "alertness": 0.7},
	"spitter": {"hearing_range": 25.0, "smell_range": 20.0, "vision_range": 25.0, "alertness": 0.6},
	"charger": {"hearing_range": 20.0, "smell_range": 25.0, "vision_range": 20.0, "alertness": 0.7},
	"hulk": {"hearing_range": 30.0, "smell_range": 35.0, "vision_range": 25.0, "alertness": 0.8},
	"urban_civilian": {"hearing_range": 15.0, "smell_range": 15.0, "vision_range": 15.0, "alertness": 0.5},
	"office_worker": {"hearing_range": 15.0, "smell_range": 15.0, "vision_range": 15.0, "alertness": 0.5},
	"commuter_zombie": {"hearing_range": 20.0, "smell_range": 15.0, "vision_range": 20.0, "alertness": 0.6},
	"riot_police": {"hearing_range": 20.0, "smell_range": 20.0, "vision_range": 20.0, "alertness": 0.7},
	"gang_member": {"hearing_range": 20.0, "smell_range": 20.0, "vision_range": 20.0, "alertness": 0.6}
}

## Alert States
enum AlertState {
	UNAWARE = 0,
	SUSPICIOUS = 1,
	ALERT = 2,
	COMBAT = 3
}

## Listener Registry
var _listeners: Dictionary = {}
var _sound_sources: Array = []
var _smell_sources: Array = []
var _wind_direction: Vector2 = Vector2(1, 0).normalized()
var _wind_speed: float = 2.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	_update_wind()
	print("SensorySystem initialized")

func _process(delta: float) -> void:
	_update_sound_propagation(delta)
	_update_smell_propagation(delta)
	_update_wind(delta)

## Sound System

func emit_sound(position: Vector3, event_name: String, source: String = "unknown", volume_multiplier: float = 1.0) -> void:
	if not SOUND_EVENTS.has(event_name):
		return
	
	var event = SOUND_EVENTS[event_name]
	var volume = event["volume"] * volume_multiplier
	var range = event["range"]
	
	var sound_data = {
		"position": position,
		"volume": volume,
		"range": range,
		"frequency": event["frequency"],
		"source": source,
		"timestamp": Time.get_ticks_msec(),
		"event_name": event_name
	}
	
	_sound_sources.append(sound_data)
	
	# Check listeners immediately for nearby zombies
	_check_listeners_for_sound(sound_data)

func emit_sound_raw(position: Vector3, volume: float, range: float, frequency: String = "mid", source: String = "unknown") -> void:
	var sound_data = {
		"position": position,
		"volume": volume,
		"range": range,
		"frequency": frequency,
		"source": source,
		"timestamp": Time.get_ticks_msec()
	}
	_sound_sources.append(sound_data)
	_check_listeners_for_sound(sound_data)

func _check_listeners_for_sound(sound_data: Dictionary) -> void:
	for listener_id in _listeners:
		var listener = _listeners[listener_id]
		if not listener["active"]:
			continue
		
		var dist = listener["position"].distance_to(sound_data["position"])
		var effective_range = sound_data["range"] * listener["hearing_multiplier"]
		
		if dist <= sound_data["range"] + effective_range:
			# Calculate heard volume with distance falloff and occlusion
			var heard_volume = _calculate_heard_volume(sound_data, listener, dist)
			
			if heard_volume > listener["hearing_threshold"]:
				sound_detected.emit(listener_id, sound_data["source"], sound_data["position"], heard_volume)
				# Update listener alert state
				_update_listener_alert(listener_id, sound_data)

func _calculate_heard_volume(sound_data: Dictionary, listener: Dictionary, distance: float) -> float:
	var base_volume = sound_data["volume"]
	var dist_factor = max(0.0, 1.0 - distance / sound_data["range"])
	
	# Occlusion check (simplified - would need raycast in full implementation)
	var occlusion = _check_occlusion(sound_data["position"], _listeners[sound_data["listener_id"]]["position"])
	
	# Frequency sensitivity
	var freq_mult = 1.0
	if sound_data["frequency"] == "high":
		freq_mult = 1.2
	elif sound_data["frequency"] == "low":
		freq_mult = 0.8
	
	return base_volume * dist_factor * (1.0 - occlusion) * freq_mult * listener["hearing_sensitivity"]

func _check_occlusion(from: Vector3, to: Vector3) -> float:
	# Simplified occlusion - would need physics raycast in full implementation
	# Returns 0.0 (no occlusion) to 1.0 (fully occluded)
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(from, to)
	var result = space_state.intersect_ray(query)
	if result:
		return 0.7  # Partial occlusion
	return 0.0

func _update_listener_alert(listener_id: int, sound_data: Dictionary) -> void:
	var listener = _listeners[listener_id]
	var old_state = listener["alert_state"]
	
	# Increase alertness based on sound volume and proximity
	var alert_increase = sound_data["volume"] * 0.5
	listener["suspicion_level"] = min(1.0, listener["suspicion_level"] + alert_increase)
	
	# State transitions
	if listener["suspicion_level"] > 0.7 and listener["alert_state"] < 3:
		listener["alert_state"] = 3  # COMBAT
	elif listener["suspicion_level"] > 0.4 and listener["alert_state"] < 2:
		listener["alert_state"] = 2  # ALERT
	elif listener["suspicion_level"] > 0.15 and listener["alert_state"] < 1:
		listener["alert_state"] = 1  # SUSPICIOUS
	
	if listener["alert_state"] != old_state:
		listener["last_alert_change"] = Time.get_ticks_msec()
		listener["last_known_player_pos"] = sound_data["position"]

func get_listener_alert_state(listener_id: int) -> int:
	if _listeners.has(listener_id):
		return _listeners[listener_id]["alert_state"]
	return 0

## Smell System

func emit_smell(position: Vector3, smell_type: String, intensity: float = 1.0, duration: float = -1.0) -> void:
	if not SMELL_TYPES.has(smell_type):
		return
	
	var smell_data = SMELL_TYPES[smell_type]
	var intensity_mult = intensity
	var duration = duration if duration > 0.0 else smell_data["duration"]
	
	var smell_data_entry = {
		"position": position,
		"type": smell_type,
		"intensity": smell_data["intensity"] * intensity,
		"base_range": smell_data["base_range"],
		"duration": duration,
		"timestamp": Time.get_ticks_msec(),
		"wind_factor": smell_data["wind_factor"]
	}
	
	_smell_sources.append(smell_data_entry)
	_check_listeners_for_smell(smell_data_entry)

func _check_listeners_for_smell(smell_data: Dictionary) -> void:
	for listener_id in _listeners:
		var listener = _listeners[listener_id]
		if not listener["active"]:
			continue
		
		var dist = listener["position"].distance_to(smell_data["position"])
		var effective_range = smell_data["base_range"] * listener["smell_multiplier"] * smell_data["wind_factor"]
		
		# Wind direction affects smell propagation
		var wind_effect = _calculate_wind_effect(smell_data["position"], listener["position"])
		effective_range *= wind_effect
		
		if dist <= smell_data["base_range"] + effective_range:
			var smell_strength = _calculate_smell_strength(smell_data, listener, dist)
			
			if smell_strength > listener["smell_threshold"]:
				smell_detected.emit(listener_id, smell_data["type"], smell_data["position"], smell_strength)
				_update_listener_alert_from_smell(listener_id, smell_data)

func _calculate_wind_effect(smell_pos: Vector3, listener_pos: Vector3) -> float:
	var to_listener = (listener_pos - smell_pos).normalized()
	var wind_dot = _wind_direction.dot(to_listener)
	# Wind blowing from source to listener = 1.5x, against = 0.3x
	return lerp(0.3, 1.5, (wind_dot + 1.0) * 0.5)

func _calculate_smell_strength(smell_data: Dictionary, listener: Dictionary, distance: float) -> float:
	var base_intensity = smell_data["intensity"]
	var dist_factor = max(0.0, 1.0 - distance / (smell_data["base_range"] * listener["smell_multiplier"]))
	var wind_effect = _calculate_wind_effect(smell_data["position"], listener["position"])
	return base_intensity * dist_factor * wind_effect * listener["smell_sensitivity"]

func _update_listener_alert_from_smell(listener_id: int, smell_data: Dictionary) -> void:
	var listener = _listeners[listener_id]
	var old_state = listener["alert_state"]
	
	# Smell increases suspicion more gradually than sound
	listener["suspicion_level"] = min(1.0, listener["suspicion_level"] + 0.15)
	
	if listener["suspicion_level"] > 0.5 and listener["alert_state"] < 2:
		listener["alert_state"] = 2  # ALERT
	elif listener["suspicion_level"] > 0.2 and listener["alert_state"] < 1:
		listener["alert_state"] = 1  # SUSPICIOUS
	
	if listener["alert_state"] != old_state:
		listener["last_alert_change"] = Time.get_ticks_msec()
		listener["last_known_smell_pos"] = smell_data["position"]

func _update_sound_propagation(delta: float) -> void:
	# Remove old sound sources (older than 5 seconds)
	var current_time = Time.get_ticks_msec()
	var to_remove = []
	for i in range(_sound_sources.size()):
		var sound = _sound_sources[i]
		if current_time - sound["timestamp"] > 5000:  # 5 seconds
			to_remove.append(i)
	
	for i in to_remove.reverse():
		_sound_sources.remove_at(i)

func _update_smell_propagation(delta: float) -> void:
	var current_time = Time.get_ticks_msec()
	var to_remove = []
	
	for i in range(_smell_sources.size()):
		var smell = _smell_sources[i]
		if smell["duration"] > 0 and current_time - smell["timestamp"] > smell["duration"] * 1000:
			to_remove.append(i)
	
	for i in to_remove.reverse():
		_smell_sources.remove_at(i)

func _update_wind(delta: float) -> void:
	# Slowly changing wind direction
	var time = Time.get_ticks_msec() * 0.0001
	_wind_direction = Vector2(cos(time * 0.5), sin(time * 0.5)).normalized()
	_wind_speed = 2.0 + sin(time * 0.1) * 1.5

func _update_wind() -> void:
	var time = Time.get_ticks_msec() * 0.0001
	_wind_direction = Vector2(cos(time * 0.5), sin(time * 0.5)).normalized()
	_wind_speed = 2.0 + sin(time * 0.1) * 1.5

func get_wind_direction() -> Vector2:
	return _wind_direction

func get_wind_speed() -> float:
	return _wind_speed

## Listener Management

func register_listener(listener_id: int, position: Vector3, hearing_range: float = 20.0, smell_range: float = 20.0, 
		hearing_sensitivity: float = 1.0, smell_sensitivity: float = 1.0,
		hearing_threshold: float = 0.1, smell_threshold: float = 0.1,
		hearing_multiplier: float = 1.0, smell_multiplier: float = 1.0,
		zombie_type: String = "generic") -> void:
	
	var profile = ZOMBIE_SENSORY_PROFILES.get(zombie_type, {
		"hearing_range": 15.0, "smell_range": 20.0, 
		"alertness": 0.5
	})
	
	_listeners[listener_id] = {
		"id": listener_id,
		"position": position,
		"hearing_range": hearing_range,
		"smell_range": smell_range,
		"hearing_sensitivity": hearing_sensitivity,
		"smell_sensitivity": smell_sensitivity,
		"hearing_threshold": hearing_threshold,
		"smell_threshold": smell_threshold,
		"hearing_multiplier": hearing_multiplier,
		"smell_multiplier": smell_multiplier,
		"hearing_sensitivity": profile["hearing_range"] / 15.0,
		"smell_sensitivity": profile["smell_range"] / 20.0,
		"alert_state": 0,  # UNAWARE
		"suspicion_level": 0.0,
		"last_known_player_pos": Vector3.ZERO,
		"last_known_smell_pos": Vector3.ZERO,
		"last_alert_change": 0,
		"active": true,
		"zombie_type": zombie_type,
		"hearing_range": profile["hearing_range"],
		"smell_range": profile["smell_range"],
		"vision_range": profile["vision_range"]
	}

func update_listener(listener_id: int, position: Vector3 = null, alertness: float = -1.0) -> void:
	if not _listeners.has(listener_id):
		return
	
	var listener = _listeners[listener_id]
	if position != null:
		listener["position"] = position
	if alertness >= 0.0:
		listener["suspicion_level"] = clamp(alertness, 0.0, 1.0)

func unregister_listener(listener_id: int) -> void:
	_listeners.erase(listener_id)

func update_listener_position(listener_id: int, position: Vector3) -> void:
	if _listeners.has(listener_id):
		_listeners[listener_id]["position"] = position

func update_listener_alertness(listener_id: int, alertness: float) -> void:
	if _listeners.has(listener_id):
		_listeners[listener_id]["suspicion_level"] = clamp(alertness, 0.0, 1.0)

func get_listener_state(listener_id: int) -> Dictionary:
	if _listeners.has(listener_id):
		return _listeners[listener_id].duplicate()
	return {}

func get_alert_state(listener_id: int) -> int:
	if _listeners.has(listener_id):
		return _listeners[listener_id]["alert_state"]
	return 0

func get_suspicion_level(listener_id: int) -> float:
	if _listeners.has(listener_id):
		return _listeners[listener_id]["suspicion_level"]
	return 0.0

## Player Stealth Integration

func emit_player_sound(event_name: String, volume_multiplier: float = 1.0) -> void:
	var player = get_tree().get_first_node_in_group("player")
	if player != null and player is Node3D:
		emit_sound((player as Node3D).global_position, event_name, "player", volume_multiplier)

func emit_player_smell(smell_type: String, intensity: float = 1.0) -> void:
	var player = get_tree().get_first_node_in_group("player")
	if player != null and player is Node3D:
		emit_smell((player as Node3D).global_position, smell_type, intensity)

func get_player_noise_level() -> float:
	var player = get_tree().get_first_node_in_group("player")
	if player == null or not player.has_method("get_noise_level"):
		return 0.0
	return player.get_noise_level()

func get_player_smell_level() -> float:
	var player = get_tree().get_first_node_in_group("player")
	if player == null or not player.has_method("get_smell_level"):
		return 0.0
	return player.get_smell_level()

## Distraction System

func create_distraction(position: Vector3, distraction_type: String = "noisemaker", duration: float = 10.0) -> void:
	var volumes = {
		"noisemaker": 0.8,
		"thrown_object": 0.6,
		"explosion": 1.0,
		"flare": 0.4,
		"radio": 0.5
	}
	
	var volume = volumes.get(distraction_type, 0.6)
	emit_sound_raw(position, volume, 30.0, "mid", "distraction_" + distraction_type)
	
	# Schedule removal
	var timer = get_tree().create_timer(duration)
	timer.timeout.connect(func(): pass)  # Distraction auto-expires

func create_smell_distraction(position: Vector3, smell_type: String = "chemical_fire", duration: float = 30.0) -> void:
	emit_smell(position, smell_type, 1.5, duration)

## Utility Functions

func get_sound_at(position: Vector3) -> float:
	var max_volume = 0.0
	for sound in _sound_sources:
		var dist = sound["position"].distance_to(position)
		if dist <= sound["range"]:
			var vol = sound["volume"] * max(0.0, 1.0 - dist / sound["range"])
			max_volume = max(max_volume, vol)
	return max_volume

func get_smell_at(position: Vector3) -> float:
	var max_intensity = 0.0
	var current_time = Time.get_ticks_msec()
	for smell in _smell_sources:
		if smell["duration"] > 0 and current_time - smell["timestamp"] > smell["duration"] * 1000:
			continue
		var dist = smell["position"].distance_to(position)
		if dist <= smell["base_range"]:
			var intensity = smell["intensity"] * max(0.0, 1.0 - dist / smell["base_range"])
			max_intensity = max(max_intensity, intensity)
	return max_intensity

func get_wind_direction() -> Vector2:
	var time = Time.get_ticks_msec() * 0.0001
	return Vector2(cos(time * 0.5), sin(time * 0.5)).normalized()

func get_wind_speed() -> float:
	var time = Time.get_ticks_msec() * 0.0001
	return 2.0 + sin(time * 0.1) * 1.5

func get_wind_direction_vector2() -> Vector2:
	return get_wind_direction()

## Utility Functions

func _calculate_wind_effect(from_pos: Vector3, to_pos: Vector2) -> float:
	# Simplified - would use actual wind direction
	return 1.0

func get_active_sound_count() -> int:
	return _sound_sources.size()

func get_active_smell_count() -> int:
	return _smell_sources.size()

func clear_all_sounds() -> void:
	_sound_sources.clear()

func clear_all_smells() -> void:
	_smell_sources.clear()

func clear_listener(listener_id: int) -> void:
	_listeners.erase(listener_id)

func get_all_listeners() -> Array[int]:
	return _listeners.keys()

func get_sound_sources() -> Array:
	return _sound_sources.duplicate()

func get_smell_sources() -> Array:
	return _smell_sources.duplicate()

func serialize() -> Dictionary:
	return {
		"listeners": _listeners,
		"wind_direction": [_wind_direction.x, _wind_direction.y],
		"wind_speed": _wind_speed
	}

func deserialize(data: Dictionary) -> void:
	_listeners = data.get("listeners", {})
	_wind_direction = Vector2(data["wind_direction"][0], data["wind_direction"][1])
	_wind_speed = data.get("wind_speed", 2.0)

func get_wind_direction_vector2() -> Vector2:
	var time = Time.get_ticks_msec() * 0.0001
	return Vector2(cos(time * 0.5), sin(time * 0.5)).normalized()

func get_wind_speed_value() -> float:
	var time = Time.get_ticks_msec() * 0.0001
	return 2.0 + sin(time * 0.1) * 1.5

func clear_all_sounds() -> void:
	_sound_sources.clear()

func clear_all_smells() -> void:
	_smell_sources.clear()

func clear_all_listeners() -> void:
	_listeners.clear()
