extends Node

signal needs_changed(snapshot: Dictionary)
signal critical_need(need_name: String, value: float)

var hunger: float = 100.0
var thirst: float = 100.0
var fatigue: float = 0.0
var sanity: float = 100.0
var body_temp_c: float = 37.0

const HUNGER_DRAIN_PER_HOUR: float = 4.5
const THIRST_DRAIN_PER_HOUR: float = 6.5
const FATIGUE_GAIN_PER_HOUR: float = 4.0
const SANITY_DRAIN_NIGHT_PER_HOUR: float = 2.5

func get_snapshot() -> Dictionary:
	return {
		"hunger": hunger,
		"thirst": thirst,
		"fatigue": fatigue,
		"sanity": sanity,
		"body_temp_c": body_temp_c,
		"effects": get_active_effects(),
		"modifiers": get_gameplay_modifiers()
	}

func tick(delta_hours: float, env_temp_c: float = 22.0, sheltered: bool = false, is_night: bool = false) -> Dictionary:
	if delta_hours <= 0.0:
		return get_snapshot()
	hunger = max(0.0, hunger - HUNGER_DRAIN_PER_HOUR * delta_hours)
	thirst = max(0.0, thirst - THIRST_DRAIN_PER_HOUR * delta_hours)
	fatigue = min(100.0, fatigue + FATIGUE_GAIN_PER_HOUR * delta_hours)

	if is_night and not sheltered:
		sanity = max(0.0, sanity - SANITY_DRAIN_NIGHT_PER_HOUR * delta_hours)
	elif sheltered:
		sanity = min(100.0, sanity + 1.5 * delta_hours)

	var target_temp: float = 37.0
	if not sheltered:
		if env_temp_c < 5.0:
			target_temp = 34.5
		elif env_temp_c > 36.0:
			target_temp = 39.2
	body_temp_c = lerpf(body_temp_c, target_temp, clampf(delta_hours * 0.35, 0.0, 1.0))

	if hunger <= 20.0:
		critical_need.emit("hunger", hunger)
	if thirst <= 20.0:
		critical_need.emit("thirst", thirst)
	if fatigue >= 80.0:
		critical_need.emit("fatigue", fatigue)
	if sanity <= 25.0:
		critical_need.emit("sanity", sanity)

	var snap: Dictionary = get_snapshot()
	needs_changed.emit(snap)
	return snap

func eat(calories: float) -> void:
	hunger = clampf(hunger + calories, 0.0, 100.0)
	needs_changed.emit(get_snapshot())

func drink(hydration: float) -> void:
	thirst = clampf(thirst + hydration, 0.0, 100.0)
	needs_changed.emit(get_snapshot())

func rest(hours: float, comfort: float = 1.0) -> void:
	fatigue = clampf(fatigue - hours * 15.0 * comfort, 0.0, 100.0)
	sanity = clampf(sanity + hours * 5.0 * comfort, 0.0, 100.0)
	body_temp_c = lerpf(body_temp_c, 37.0, clampf(hours * 0.25, 0.0, 1.0))
	needs_changed.emit(get_snapshot())

func restore_sanity(amount: float) -> void:
	sanity = clampf(sanity + amount, 0.0, 100.0)
	needs_changed.emit(get_snapshot())

func get_active_effects() -> Array[String]:
	var effects: Array[String] = []
	if hunger <= 15.0:
		effects.append("starving")
	if thirst <= 15.0:
		effects.append("dehydrated")
	if fatigue >= 85.0:
		effects.append("exhausted")
	if sanity <= 25.0:
		effects.append("panicked")
	if body_temp_c <= 35.2:
		effects.append("hypothermia")
	elif body_temp_c >= 38.8:
		effects.append("heatstroke")
	return effects

func get_gameplay_modifiers() -> Dictionary:
	var spd: float = 1.0
	var dmg: float = 1.0
	var stam_regen: float = 1.0
	if hunger <= 15.0:
		dmg *= 0.80
	if thirst <= 15.0:
		stam_regen *= 0.65
	if fatigue >= 85.0:
		spd *= 0.85
		stam_regen *= 0.70
	if body_temp_c <= 35.2 or body_temp_c >= 38.8:
		spd *= 0.90
	return {
		"speed_mult": spd,
		"damage_mult": dmg,
		"stamina_regen_mult": stam_regen
	}

func to_dict() -> Dictionary:
	return {
		"hunger": hunger,
		"thirst": thirst,
		"fatigue": fatigue,
		"sanity": sanity,
		"body_temp_c": body_temp_c
	}

func from_dict(data: Dictionary) -> void:
	hunger = float(data.get("hunger", 100.0))
	thirst = float(data.get("thirst", 100.0))
	fatigue = float(data.get("fatigue", 0.0))
	sanity = float(data.get("sanity", 100.0))
	body_temp_c = float(data.get("body_temp_c", 37.0))
	needs_changed.emit(get_snapshot())
