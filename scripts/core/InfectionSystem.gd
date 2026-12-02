extends Node

## InfectionSystem - Manages player infection state, progression, symptoms, and cures
## Singleton autoload for infection tracking and symptom management

class_name InfectionSystem

signal infection_changed(level: float, previous: float)
signal stage_changed(new_stage: int, old_stage: int)
signal player_died_from_infection()
signal symptom_triggered(symptom: String, intensity: float)

## Infection Constants
const MAX_INFECTION: float = 100.0
const PASSIVE_INFECTION_RATE: float = 0.5 / 60.0  # 0.5% per minute = 0.0083% per second
const BITE_INFECTION_MIN: float = 15.0
const BITE_INFECTION_MAX: float = 30.0
const ENVIRONMENTAL_INFECTION_RATE: float = 0.1 / 60.0  # 0.1% per minute in hazardous zones

## Infection Stages
const STAGE_THRESHOLDS: Array[float] = [0.0, 25.0, 50.0, 75.0, 100.0]
const STAGE_NAMES: Array[String] = ["Clean", "Minor", "Moderate", "Severe", "Terminal"]

## Cure Effectiveness
const CURE_EFFECTIVENESS: Dictionary = {
	"antibiotics": 15.0,
	"medkit": 5.0,
	"antiviral_serum": 40.0,
	"experimental_cure": 100.0,
	"natural_immunity": 100.0
}

## Symptom Definitions
const SYMPTOMS: Dictionary = {
	1: {  # Minor (0-25%)
		"vision_blur": 0.1,
		"stamina_regen_penalty": 0.15,
		"cough_chance": 0.02,
		"vignette_intensity": 0.1
	},
	2: {  # Moderate (25-50%)
		"vision_blur": 0.25,
		"stamina_regen_penalty": 0.35,
		"max_health_penalty": 0.15,
		"movement_speed_penalty": 0.1,
		"cough_chance": 0.08,
		"vignette_intensity": 0.25,
		"cough_audio_interval": 15.0
	},
	3: {  # Severe (50-75%)
		"vision_blur": 0.5,
		"stamina_regen_penalty": 0.6,
		"max_health_penalty": 0.3,
		"movement_speed_penalty": 0.25,
		"cough_chance": 0.2,
		"hallucination_chance": 0.05,
		"vignette_intensity": 0.5,
		"cough_audio_interval": 8.0,
		"hallucination_interval": 30.0,
		"aim_sway": 0.3
	},
	4: {  # Terminal (75-100%)
		"vision_blur": 0.8,
		"stamina_regen_penalty": 0.9,
		"max_health_penalty": 0.5,
		"movement_speed_penalty": 0.5,
		"cough_chance": 0.4,
		"hallucination_chance": 0.15,
		"vignette_intensity": 0.85,
		"cough_audio_interval": 4.0,
		"hallucination_interval": 10.0,
		"aim_sway": 0.7,
		"health_drain_per_second": 1.0,
		"vision_distortion": 0.5
	}
}

## Cure Definitions
const CURE_ITEMS: Dictionary = {
	"antibiotics": {"effect": 15.0, "cooldown": 30.0, "common": true},
	"medkit": {"effect": 5.0, "cooldown": 0.0, "common": true},
	"antiviral_serum": {"effect": 40.0, "cooldown": 60.0, "common": false},
	"experimental_cure": {"effect": 100.0, "cooldown": 300.0, "common": false},
	"natural_immunity": {"effect": 100.0, "cooldown": 0.0, "common": false}
}

var infection_level: float = 0.0
var current_stage: int = 0
var _last_cure_time: Dictionary = {}
var _symptom_timers: Dictionary = {}
var _cough_timer: float = 0.0
var _hallucination_timer: float = 0.0
var _has_natural_immunity: bool = false
var _infection_paused: bool = false

func _ready() -> void:
	# Connect to player for symptom application
	var player = get_tree().get_first_node_in_group("player")
	if player != null:
		# Will connect when player is ready
		pass
	
	print("InfectionSystem initialized")

func _process(delta: float) -> void:
	if _infection_paused or _has_natural_immunity:
		return
	
	_update_infection_progression(delta)
	_update_symptoms(delta)

func _update_infection_progression(delta: float) -> void:
	# Passive infection increase
	var rate = PASSIVE_INFECTION_RATE
	
	# Accelerated by damage (handled externally via add_infection)
	# Slowed by medications (handled via cure cooldowns)
	
	var old_level = infection_level
	infection_level = clamp(infection_level + rate * delta, 0.0, MAX_INFECTION)
	
	if abs(infection_level - old_level) > 0.01:
		infection_changed.emit(infection_level, old_level)
		_check_stage_change()

func _check_stage_change() -> void:
	var new_stage = _get_stage_from_level(infection_level)
	if new_stage != current_stage:
		var old_stage = current_stage
		current_stage = new_stage
		stage_changed.emit(current_stage, old_stage)
		_apply_stage_symptoms()

func _get_stage_from_level(level: float) -> int:
	for i in range(STAGE_THRESHOLDS.size() - 1):
		if level >= STAGE_THRESHOLDS[i] and level < STAGE_THRESHOLDS[i + 1]:
			return i
	return STAGE_THRESHOLDS.size() - 1

func _apply_stage_symptoms() -> void:
	# Clear previous timers
	for key in _symptom_timers:
		_symptom_timers[key] = 0.0
	
	# Apply new stage symptoms
	if current_stage > 0 and current_stage <= SYMPTOMS.size():
		var symptoms = SYMPTOMS[current_stage]
		for symptom in symptoms:
			var value = symptoms[symptom]
			if symptom.ends_with("_interval"):
				_symptom_timers[symptom] = value
			else:
				symptom_triggered.emit(symptom, value)
	
	# Notify player controller
	var player = get_tree().get_first_node_in_group("player")
	if player != null and player.has_method("on_infection_stage_changed"):
		player.on_infection_stage_changed(current_stage)

func _update_symptoms(delta: float) -> void:
	if current_stage == 0:
		return
	
	var symptoms = SYMPTOMS[current_stage]
	
	# Cough timer
	if symptoms.has("cough_audio_interval"):
		_cough_timer -= delta
		if _cough_timer <= 0.0:
			_cough_timer = symptoms["cough_audio_interval"] * randf_range(0.8, 1.2)
			symptom_triggered.emit("cough", 1.0)
	
	# Hallucinations
	if symptoms.has("hallucination_interval"):
		_hallucination_timer -= delta
		if _hallucination_timer <= 0.0:
			_hallucination_timer = symptoms["hallucination_interval"] * randf_range(0.8, 1.2)
			symptom_triggered.emit("hallucination", 1.0)
	
	# Terminal health drain
	if current_stage == 4 and symptoms.has("health_drain_per_second"):
		var player = get_tree().get_first_node_in_group("player")
		if player != null and player.has_method("take_damage"):
			player.take_damage(symptoms["health_drain_per_second"] * delta)

# Public API

func get_infection_level() -> float:
	return infection_level

func get_stage() -> int:
	return current_stage

func get_stage_name() -> String:
	return STAGE_NAMES[current_stage]

func get_infection_percentage() -> float:
	return infection_level

func is_infected() -> bool:
	return infection_level > 0.0

func is_terminal() -> bool:
	return current_stage == 4

func has_natural_immunity() -> bool:
	return _has_natural_immunity

func add_infection(amount: float, source: String = "unknown") -> void:
	if _has_natural_immunity or _infection_paused:
		return
	
	if amount <= 0.0:
		return
	
	var old_level = infection_level
	infection_level = clamp(infection_level + amount, 0.0, MAX_INFECTION)
	infection_changed.emit(infection_level, old_level)
	_check_stage_change()
	
	print("Infection increased by ", amount, " from ", source, " (", infection_level, "%)")

func cure(amount: float, cure_type: String = "unknown") -> float:
	if _has_natural_immunity:
		return 0.0
	
	if amount <= 0.0:
		return 0.0
	
	# Check cooldown for specific cure type
	if cure_type in CURE_ITEMS:
		var cure_data = CURE_ITEMS[cure_type]
		var last_time = _last_cure_time.get(cure_type, -cure_data["cooldown"])
		if Time.get_time_utc_from_system() - last_time < cure_data["cooldown"]:
			return 0.0  # On cooldown
		_last_cure_time[cure_type] = Time.get_time_utc_from_system()
	
	var actual_cure = min(amount, infection_level)
	infection_level = max(0.0, infection_level - actual_cure)
	infection_changed.emit(infection_level, infection_level + actual_cure)
	_check_stage_change()
	
	print("Cured ", actual_cure, "% infection via ", cure_type)
	return actual_cure

func use_cure_item(item_id: String) -> bool:
	if not CURE_ITEMS.has(item_id):
		return false
	
	var cure_data = CURE_ITEMS[item_id]
	var cured = cure(cure_data["effect"], item_id)
	return cured > 0.0

func grant_natural_immunity() -> void:
	_has_natural_immunity = true
	infection_level = 0.0
	current_stage = 0
	infection_changed.emit(0.0, infection_level)
	stage_changed.emit(0, current_stage)
	print("Natural immunity granted!")

func grant_temporary_immunity(duration: float) -> void:
	_infection_paused = true
	var timer = get_tree().create_timer(duration)
	timer.timeout.connect(func(): _infection_paused = false)

func get_symptom_value(symptom: String) -> float:
	if current_stage == 0:
		return 0.0
	var symptoms = SYMPTOMS[current_stage]
	return symptoms.get(symptom, 0.0)

func get_cough_interval() -> float:
	if current_stage == 0:
		return 0.0
	return SYMPTOMS[current_stage].get("cough_audio_interval", 0.0)

func get_hallucination_interval() -> float:
	if current_stage == 0:
		return 0.0
	return SYMPTOMS[current_stage].get("hallucination_interval", 0.0)

func get_vision_blur() -> float:
	return get_symptom_value("vision_blur")

func get_vignette_intensity() -> float:
	return get_symptom_value("vignette_intensity")

func get_aim_sway() -> float:
	return get_symptom_value("aim_sway")

func get_movement_speed_penalty() -> float:
	return get_symptom_value("movement_speed_penalty")

func get_stamina_regen_penalty() -> float:
	return get_symptom_value("stamina_regen_penalty")

func get_max_health_penalty() -> float:
	return get_symptom_value("max_health_penalty")

func get_hallucination_chance() -> float:
	return get_symptom_value("hallucination_chance")

func get_cough_chance() -> float:
	return get_symptom_value("cough_chance")

func get_health_drain_per_second() -> float:
	if current_stage == 4:
		return SYMPTOMS[4].get("health_drain_per_second", 0.0)
	return 0.0

# Infection from external sources
func on_zombie_bite(zombie_type: String = "unknown") -> void:
	var bite_amount = randf_range(BITE_INFECTION_MIN, BITE_INFECTION_MAX)
	add_infection(bite_amount, "zombie_bite_" + zombie_type)

func on_environmental_exposure(zone_type: String) -> void:
	# Called when player enters hazardous zone
	var rates = {
		"radiation": 0.2 / 60.0,
		"toxic_gas": 0.15 / 60.0,
		"spore_cloud": 0.1 / 60.0,
		"contaminated_water": 0.05 / 60.0
	}
	var rate = rates.get(zone_type, ENVIRONMENTAL_INFECTION_RATE)
	add_infection(rate, "environment_" + zone_type)

func on_contaminated_item_use(item_id: String) -> void:
	var contamination = {
		"contaminated_water": 2.0,
		"spoiled_food": 3.0,
		"contaminated_medkit": 5.0
	}
	var amount = contamination.get(item_id, 1.0)
	add_infection(amount, "item_" + item_id)

# Cure item usage
func on_antibiotics_used() -> bool:
	return use_cure_item("antibiotics")

func on_medkit_used() -> bool:
	return use_cure_item("medkit")

func on_antiviral_serum_used() -> bool:
	return use_cure_item("antiviral_serum")

func on_experimental_cure_used() -> bool:
	return use_cure_item("experimental_cure")

# Save/Load
func serialize() -> Dictionary:
	return {
		"infection_level": infection_level,
		"current_stage": current_stage,
		"has_natural_immunity": _has_natural_immunity,
		"last_cure_times": _last_cure_time,
		"infection_paused": _infection_paused
	}

func deserialize(data: Dictionary) -> void:
	infection_level = data.get("infection_level", 0.0)
	current_stage = data.get("current_stage", 0)
	_has_natural_immunity = data.get("has_natural_immunity", false)
	_last_cure_time = data.get("last_cure_times", {})
	_infection_paused = data.get("infection_paused", false)
	_check_stage_change()
	_apply_stage_symptoms()

func grant_natural_immunity() -> void:
	_has_natural_immunity = true
	infection_level = 0.0
	current_stage = 0
	stage_changed.emit(0, current_stage)
	infection_changed.emit(0.0, 0.0)
	print("Natural immunity granted!")

func set_infection_level(level: float) -> void:
	infection_level = clamp(level, 0.0, MAX_INFECTION)
	_check_stage_change()
	infection_changed.emit(infection_level, infection_level)

func pause_infection(paused: bool) -> void:
	_infection_paused = paused

func get_infection_rate() -> float:
	return PASSIVE_INFECTION_RATE * 60.0  # Per minute

func get_stage_thresholds() -> Array[float]:
	return STAGE_THRESHOLDS.duplicate()

func get_cure_info(item_id: String) -> Dictionary:
	return CURE_ITEMS.get(item_id, {})

func get_current_symptoms() -> Dictionary:
	if current_stage == 0:
		return {}
	return SYMPTOMS[current_stage].duplicate()

func debug_print_status() -> void:
	print("=== Infection Status ===")
	print("Level: ", infection_level, "%")
	print("Stage: ", current_stage, " (", STAGE_NAMES[current_stage], ")")
	print("Natural Immunity: ", _has_natural_immunity)
	print("Paused: ", _infection_paused)
	if current_stage > 0:
		print("Symptoms: ", SYMPTOMS[current_stage])
