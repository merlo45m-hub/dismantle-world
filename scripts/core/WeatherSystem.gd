extends Node

## WeatherSystem - Manages weather states, transitions, and environmental effects
## Singleton autoload for dynamic weather management

class_name WeatherSystem

signal weather_changed(new_weather: String, old_weather: String, intensity: float)
signal intensity_changed(intensity: float)
signal weather_ended(weather: String)

## Weather States
const WEATHER_STATES: Array[Dictionary] = [
	{"name": "clear", "weight": 0.4, "min_duration": 600.0, "max_duration": 1800.0},
	{"name": "overcast", "weight": 0.2, "min_duration": 300.0, "max_duration": 900.0},
	{"name": "ash_storm", "weight": 0.1, "min_duration": 120.0, "max_duration": 480.0},
	{"name": "acid_rain", "weight": 0.1, "min_duration": 180.0, "max_duration": 600.0},
	{"name": "radiation_fog", "weight": 0.1, "min_duration": 240.0, "max_duration": 720.0},
	{"name": "nuclear_winter", "weight": 0.05, "min_duration": 600.0, "max_duration": 1800.0}
]

## Weather Properties
const WEATHER_PROPERTIES: Dictionary = {
	"clear": {
		"visibility": 1.0,
		"zombie_activity": 1.0,
		"player_visibility": 1.0,
		"movement_modifier": 1.0,
		"radiation": 0.0,
		"temperature": 20.0,
		"wetness": 0.0,
		"wind_speed": 2.0,
		"particle_density": 0.0,
		"fog_density": 0.0,
		"color_grade": Color(1.0, 1.0, 1.0),
		"fog_color": Color(0.5, 0.6, 0.7)
	},
	"overcast": {
		"visibility": 0.7,
		"zombie_activity": 1.1,
		"player_visibility": 0.8,
		"movement_modifier": 1.0,
		"radiation": 0.0,
		"temperature": 15.0,
		"wetness": 0.2,
		"wind_speed": 5.0,
		"particle_density": 0.1,
		"fog_density": 0.15,
		"color_grade": Color(0.8, 0.8, 0.85),
		"fog_color": Color(0.4, 0.45, 0.55)
	},
	"ash_storm": {
		"visibility": 0.3,
		"zombie_activity": 1.5,
		"player_visibility": 0.4,
		"movement_modifier": 0.8,
		"radiation": 0.05,
		"temperature": 10.0,
		"wetness": 0.0,
		"wind_speed": 15.0,
		"particle_density": 0.8,
		"fog_density": 0.6,
		"color_grade": Color(0.5, 0.4, 0.35),
		"fog_color": Color(0.3, 0.25, 0.2)
	},
	"acid_rain": {
		"visibility": 0.5,
		"zombie_activity": 0.7,
		"player_visibility": 0.6,
		"movement_modifier": 0.85,
		"radiation": 0.0,
		"temperature": 12.0,
		"wetness": 1.0,
		"wind_speed": 8.0,
		"particle_density": 0.6,
		"fog_density": 0.3,
		"color_grade": Color(0.6, 0.5, 0.4),
		"fog_color": Color(0.3, 0.25, 0.2)
	},
	"radiation_fog": {
		"visibility": 0.25,
		"zombie_activity": 1.3,
		"player_visibility": 0.3,
		"movement_modifier": 0.9,
		"radiation": 0.3,
		"temperature": 8.0,
		"wetness": 0.3,
		"wind_speed": 1.0,
		"particle_density": 0.3,
		"fog_density": 0.8,
		"color_grade": Color(0.3, 0.4, 0.5),
		"fog_color": Color(0.2, 0.3, 0.4)
	},
	"nuclear_winter": {
		"visibility": 0.15,
		"zombie_activity": 1.8,
		"player_visibility": 0.2,
		"movement_modifier": 0.6,
		"radiation": 0.5,
		"temperature": -15.0,
		"wetness": 0.1,
		"wind_speed": 20.0,
		"particle_density": 0.9,
		"fog_density": 0.9,
		"color_grade": Color(0.5, 0.5, 0.6),
		"fog_color": Color(0.4, 0.4, 0.5)
	}
}

var current_weather: String = "clear"
var weather_intensity: float = 1.0
var _weather_timer: float = 0.0
var _weather_duration: float = 600.0
var _transitioning: bool = false
var _transition_progress: float = 0.0
var _transition_from: String = ""
var _transition_to: String = ""
var _transition_duration: float = 10.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	_pick_next_weather()
	print("WeatherSystem initialized - Weather: ", current_weather)

func _process(delta: float) -> void:
	_update_weather_timer(delta)
	_update_transition(delta)

func _pick_next_weather() -> void:
	var total_weight = 0.0
	for w in WEATHER_STATES:
		total_weight += w["weight"]
	
	var roll = _rng.randf() * total_weight
	var accumulated = 0.0
	for weather in WEATHER_STATES:
		accumulated += weather["weight"]
		if roll <= accumulated:
			_set_weather(weather["name"])
			return
	
	_set_weather("clear")

func _set_weather(weather_name: String, intensity: float = 1.0, transition: bool = true) -> void:
	if current_weather == weather_name:
		weather_intensity = intensity
		return
	
	if transition:
		_transitioning = true
		_transition_from = current_weather
		_transition_to = weather_name
		_transition_progress = 0.0
		_transition_duration = 5.0
	else:
		var old = current_weather
		current_weather = weather_name
		weather_intensity = intensity
		_weather_timer = 0.0
		_weather_duration = _get_weather_duration(current_weather)
		weather_changed.emit(current_weather, old, intensity)

func _get_weather_duration(weather: String) -> float:
	for w in WEATHER_STATES:
		if w["name"] == weather:
			return _rng.randf_range(w["min_duration"], w["max_duration"])
	return 600.0

func _update_weather_timer(delta: float) -> void:
	_weather_timer += delta
	if _weather_timer >= _weather_duration:
		_pick_next_weather()

func _update_transition(delta: float) -> void:
	if not _transitioning:
		return
	
	_transition_progress += delta / _transition_duration
	if _transition_progress >= 1.0:
		_transitioning = false
		var old = current_weather
		current_weather = _transition_to
		weather_changed.emit(current_weather, _transition_from, 1.0)
		_weather_timer = 0.0
		_weather_duration = _get_weather_duration(current_weather)
		_transition_from = ""
		_transition_to = ""

func get_weather() -> String:
	return current_weather

func get_weather_intensity() -> float:
	return weather_intensity

func get_weather_properties(weather: String = "") -> Dictionary:
	var weather_name = weather if weather != "" else current_weather
	return WEATHER_PROPERTIES.get(weather_name, WEATHER_PROPERTIES["clear"]).duplicate()

func get_visibility() -> float:
	var props = get_weather_properties()
	return props["visibility"]

func get_zombie_activity_multiplier() -> float:
	var props = get_weather_properties()
	return props["zombie_activity"]

func get_player_visibility() -> float:
	var props = get_weather_properties()
	return props["player_visibility"]

func get_movement_modifier() -> float:
	var props = get_weather_properties()
	return props["movement_modifier"]

func get_radiation_level() -> float:
	var props = get_weather_properties()
	return props["radiation"]

func get_temperature() -> float:
	var props = get_weather_properties()
	return props["temperature"]

func get_wind_speed() -> float:
	var props = get_weather_properties()
	return props["wind_speed"]

def get_particle_density() -> float:
	var props = get_weather_properties()
	return props["particle_density"]

func get_fog_density() -> float:
	var props = get_weather_properties()
	return props["fog_density"]

func get_color_grade() -> Color:
	var props = get_weather_properties()
	return props["color_grade"]

func get_fog_color() -> Color:
	var props = get_weather_properties()
	return props["fog_color"]

func get_wetness() -> float:
	var props = get_weather_properties()
	return props["wetness"]

func set_weather(weather: String, intensity: float = 1.0, transition: bool = true) -> void:
	_set_weather(weather_name, intensity, transition)

func set_weather_intensity(intensity: float) -> void:
	weather_intensity = clamp(intensity, 0.0, 2.0)
	intensity_changed.emit(weather_intensity)

func get_weather_intensity() -> float:
	return weather_intensity

func trigger_weather(weather: String, duration: float = -1.0, intensity: float = 1.0) -> void:
	_set_weather(weather, intensity, true)
	if duration > 0.0:
		_weather_duration = duration

func force_clear_weather() -> void:
	_set_weather("clear", 1.0, true)

func get_current_weather() -> String:
	return current_weather

func is_stormy() -> bool:
	return current_weather in ["ash_storm", "acid_rain", "nuclear_winter"]

func is_hazardous() -> bool:
	return current_weather in ["ash_storm", "acid_rain", "radiation_fog", "nuclear_winter"]

func get_wind_direction() -> Vector2:
	# Returns wind direction as Vector2 (normalized)
	# Could be enhanced with actual wind simulation
	return Vector2(cos(Time.get_ticks_msec() * 0.0001), sin(Time.get_ticks_msec() * 0.0001)).normalized()

func get_wind_speed() -> float:
	return get_weather_properties()["wind_speed"]

func get_particle_density() -> float:
	return get_weather_properties()["particle_density"]

func serialize() -> Dictionary:
	return {
		"current_weather": current_weather,
		"weather_intensity": weather_intensity,
		"weather_timer": _weather_timer,
		"weather_duration": _weather_duration
	}

func deserialize(data: Dictionary) -> void:
	current_weather = data.get("current_weather", "clear")
	weather_intensity = data.get("weather_intensity", 1.0)
	_weather_timer = data.get("weather_timer", 0.0)
	_weather_duration = data.get("weather_duration", 600.0)

func force_weather(weather: String, duration: float = 300.0) -> void:
	_set_weather(weather, 1.0, true)
	_weather_duration = duration

func get_weather_list() -> Array[String]:
	var list = []
	for w in WEATHER_STATES:
		list.append(w["name"])
	return list

func get_weather_info(weather: String) -> Dictionary:
	for w in WEATHER_STATES:
		if w["name"] == weather:
			return w.duplicate()
	return {}

func is_clear() -> bool:
	return current_weather == "clear"

func is_stormy() -> bool:
	return current_weather in ["ash_storm", "acid_rain", "nuclear_winter"]

func is_hazardous() -> bool:
	return current_weather in ["ash_storm", "acid_rain", "radiation_fog", "nuclear_winter"]

func get_wind_direction() -> Vector2:
	var time = Time.get_ticks_msec() * 0.0001
	return Vector2(cos(time), sin(time)).normalized()

func get_weather_particle_density() -> float:
	return get_weather_properties()["particle_density"]

func get_fog_density() -> float:
	return get_weather_properties()["fog_density"]

func get_color_grade() -> Color:
	return get_weather_properties()["color_grade"]

func get_fog_color() -> Color:
	return get_weather_properties()["fog_color"]

func get_wetness() -> float:
	return get_weather_properties()["wetness"]

func get_wind_speed() -> float:
	return get_weather_properties()["wind_speed"]

func serialize() -> Dictionary:
	return {
		"current_weather": current_weather,
		"weather_intensity": weather_intensity,
		"weather_timer": _weather_timer,
		"weather_duration": _weather_duration
	}

func deserialize(data: Dictionary) -> void:
	current_weather = data.get("current_weather", "clear")
	weather_intensity = data.get("weather_intensity", 1.0)
	_weather_timer = data.get("weather_timer", 0.0)
	_weather_duration = data.get("weather_duration", 600.0)

func force_weather_change(weather: String, duration: float = 300.0) -> void:
	_set_weather(weather, 1.0, true)
	_weather_duration = duration

func trigger_ash_storm(duration: float = 300.0) -> void:
	force_weather_change("ash_storm", duration)

func trigger_acid_rain(duration: float = 300.0) -> void:
	force_weather_change("acid_rain", duration)

func trigger_radiation_fog(duration: float = 300.0) -> void:
	force_weather_change("radiation_fog", duration)

func trigger_nuclear_winter(duration: float = 600.0) -> void:
	force_weather_change("nuclear_winter", duration)

func trigger_clear_weather(duration: float = 600.0) -> void:
	force_weather_change("clear", duration)

func get_weather_list() -> Array[String]:
	var list = []
	for w in WEATHER_STATES:
		list.append(w["name"])
	return list
