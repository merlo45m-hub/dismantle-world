extends Node

## DayNightCycle - Manages time of day, phases, and time progression
## Singleton autoload for time management

class_name DayNightCycle

signal phase_changed(new_phase: String, old_phase: String)
signal time_changed(hour: float)
signal time_scale_changed(scale: float)

## Time Configuration
const DAY_DURATION_SECONDS: float = 1440.0  # 24 minutes = 1 hour real time
const HOUR_DURATION_SECONDS: float = DAY_DURATION_SECONDS / 24.0

## Phase Definitions
const PHASES: Array[Dictionary] = [
	{"name": "dawn", "start_hour": 5.0, "end_hour": 8.0, "color": Color(0.4, 0.5, 0.7)},
	{"name": "day", "start_hour": 8.0, "end_hour": 18.0, "color": Color(1.0, 0.9, 0.7)},
	{"name": "dusk", "start_hour": 18.0, "end_hour": 21.0, "color": Color(1.0, 0.5, 0.3)},
	{"name": "night", "start_hour": 21.0, "end_hour": 24.0, "color": Color(0.1, 0.1, 0.2)},
	{"name": "night", "start_hour": 0.0, "end_hour": 5.0, "color": Color(0.05, 0.05, 0.15)}
]

var current_time: float = 12.0  # Start at noon (12:00)
var current_phase: String = "day"
var time_scale: float = 1.0
var _paused: bool = false
var _last_phase: String = "day"

func _ready() -> void:
	_update_phase()
	print("DayNightCycle initialized - Time: ", _format_time(current_time))

func _process(delta: float) -> void:
	if _paused:
		return
	
	var time_delta = delta * time_scale * (24.0 / DAY_DURATION_SECONDS)
	current_time = fmod(current_time + time_delta, 24.0)
	time_changed.emit(current_time)
	_update_phase()

func _update_phase() -> void:
	var new_phase = _get_phase_from_hour(current_time)
	if new_phase != current_phase:
		var old_phase = current_phase
		current_phase = new_phase
		phase_changed.emit(current_phase, old_phase)
		_on_phase_changed(current_phase, old_phase)

func _get_phase_from_hour(hour: float) -> String:
	for phase in PHASES:
		if hour >= phase["start_hour"] and hour < phase["end_hour"]:
			return phase["name"]
	return "night"

func _on_phase_changed(new_phase: String, old_phase: String) -> void:
	# Emit signals for other systems
	_last_phase = old_phase
	
	# Emit specific signals for other systems
	match current_phase:
		"dawn":
			# Morning fog, dew, cooler temps
			pass
		"day":
			# Full visibility, normal activity
			pass
		"dusk":
			# Warning - night approaching
			pass
		"night":
			# Increased danger, reduced visibility
			pass

func _format_time(hour: float) -> String:
	var h = int(hour)
	var m = int(fract(hour) * 60.0)
	return "%02d:%02d" % [h, m]

## Public API

func get_time_of_day() -> float:
	return current_time

func get_formatted_time() -> String:
	return _format_time(current_time)

func get_phase() -> String:
	return current_phase

func get_phase_color() -> Color:
	for phase in PHASES:
		if phase["name"] == current_phase:
			return phase["color"]
	return Color(0.1, 0.1, 0.15)

func get_time_scale() -> float:
	return time_scale

func set_time_scale(scale: float) -> void:
	time_scale = clamp(scale, 0.0, 10.0)
	time_scale_changed.emit(time_scale)

func pause(paused: bool) -> void:
	_paused = paused

func is_paused() -> bool:
	return _paused

func get_hour() -> float:
	return current_time

func set_time(hour: float) -> void:
	current_time = fmod(hour, 24.0)
	_update_phase()

func get_phase_progress() -> float:
	# Returns 0.0-1.0 progress through current phase
	for phase in PHASES:
		if phase["name"] == current_phase:
			var start = phase["start_hour"]
			var end = phase["end_hour"]
			if end < start:
				end += 24.0
			var current = current_time
			if current_time < start:
				current += 24.0
			return clamp((current - start) / (end - start), 0.0, 1.0)
	return 0.0

func get_time_until_phase(target_phase: String) -> float:
	var target_phase_data: Dictionary = {}
	for p in PHASES:
		if p["name"] == target_phase:
			target_phase_data = p
			break
	if target_phase_data.is_empty():
		return -1.0
	
	var target_hour = target_phase_data["start_hour"]
	var current = current_time
	if current > target_hour:
		current += 24.0
	return (target_hour - current) * HOUR_DURATION_SECONDS / time_scale

func set_time_scale(scale: float) -> void:
	time_scale = clamp(scale, 0.0, 10.0)
	time_scale_changed.emit(time_scale)

func get_time_until_dawn() -> float:
	return get_time_until_phase("dawn")

func get_time_until_dusk() -> float:
	return get_time_until_phase("dusk")

func get_time_until_night() -> float:
	return get_time_until_phase("night")

func is_day() -> bool:
	return current_phase == "day"

func is_night() -> bool:
	return current_phase == "night"

func is_dawn() -> bool:
	return current_phase == "dawn"

func is_dusk() -> bool:
	return current_phase == "dusk"

func get_ambient_light_multiplier() -> float:
	match current_phase:
		"dawn": return 0.5
		"day": return 1.0
		"dusk": return 0.6
		"night": return 0.2
	return 0.5

func get_zombie_spawn_multiplier() -> float:
	match current_phase:
		"dawn": return 0.8
		"day": return 1.0
		"dusk": return 1.2
		"night": return 2.0
	return 1.0

func get_visibility_multiplier() -> float:
	match current_phase:
		"dawn": return 0.7
		"day": return 1.0
		"dusk": return 0.6
		"night": return 0.3
	return 0.5

func serialize() -> Dictionary:
	return {
		"current_time": current_time,
		"current_phase": current_phase,
		"time_scale": time_scale,
		"paused": _paused
	}

func deserialize(data: Dictionary) -> void:
	current_time = data.get("current_time", 12.0)
	current_phase = data.get("current_phase", "day")
	time_scale = data.get("time_scale", 1.0)
	_paused = data.get("paused", false)
	_update_phase()

func advance_time(hours: float) -> void:
	current_time = fmod(current_time + hours, 24.0)
	_update_phase()

func skip_to_phase(target_phase: String) -> void:
	for phase in PHASES:
		if phase["name"] == target_phase:
			set_time(phase["start_hour"])
			break

func get_phase_duration(phase_name: String) -> float:
	for phase in PHASES:
		if phase["name"] == phase_name:
			var start = phase["start_hour"]
			var end = phase["end_hour"]
			if end < start:
				end += 24.0
			return (end - start) * HOUR_DURATION_SECONDS
	return 0.0

func get_time_until_next_phase() -> float:
	var phase_data: Dictionary = {}
	for p in PHASES:
		if p["name"] == current_phase:
			phase_data = p
			break
	if phase_data.is_empty():
		return 0.0
	
	var end_hour = phase_data["end_hour"]
	var current = current_time
	if end_hour < phase_data["start_hour"]:
		end_hour += 24.0
	if current_time < phase_data["start_hour"]:
		current += 24.0
	
	var hours_remaining = end_hour - current
	return hours_remaining * HOUR_DURATION_SECONDS / time_scale
