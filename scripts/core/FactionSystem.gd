extends Node

signal reputation_changed(faction_id: String, new_rep: int)
signal territory_changed(zone_id: String, controller_faction: String)

const FACTIONS: Array[String] = ["survivors", "raiders", "military", "scavengers"]

var reputation: Dictionary = {
	"survivors": 25,
	"raiders": -40,
	"military": 0,
	"scavengers": 10
}

var zone_control: Dictionary = {
	"rust_basin": "survivors",
	"drowned_sector": "scavengers",
	"crater_colony": "military"
}

func adjust_reputation(faction_id: String, delta: int) -> int:
	if not reputation.has(faction_id):
		return 0
	var next_val: int = clampi(int(reputation[faction_id]) + delta, -100, 100)
	reputation[faction_id] = next_val
	reputation_changed.emit(faction_id, next_val)
	return next_val

func get_standing(faction_id: String) -> String:
	var rep: int = int(reputation.get(faction_id, 0))
	if rep >= 50:
		return "allied"
	if rep >= 10:
		return "friendly"
	if rep > -25:
		return "neutral"
	return "hostile"

func get_price_multiplier(faction_id: String) -> float:
	var rep: int = int(reputation.get(faction_id, 0))
	return clampf(1.0 - float(rep) * 0.003, 0.70, 1.35)

func set_zone_controller(zone_id: String, faction_id: String) -> bool:
	if zone_id.is_empty() or not reputation.has(faction_id):
		return false
	zone_control[zone_id] = faction_id
	territory_changed.emit(zone_id, faction_id)
	return true

func get_zone_bonus(region_id: int) -> Dictionary:
	var zone_map := {1: "rust_basin", 2: "drowned_sector", 3: "crater_colony", 4: "chicago"}
	var zid: String = str(zone_map.get(region_id, "rust_basin"))
	var ctrl: String = str(zone_control.get(zid, "survivors"))
	return {
		"zone_id": zid,
		"controller": ctrl,
		"trade_discount": 0.10 if ctrl == "scavengers" else 0.0,
		"scrap_bonus": 0.15 if ctrl == "survivors" else 0.0,
		"defense_bonus": 20.0 if ctrl == "military" else 0.0
	}

func to_dict() -> Dictionary:
	return {
		"reputation": reputation.duplicate(true),
		"zone_control": zone_control.duplicate(true)
	}

func from_dict(data: Dictionary) -> void:
	reputation = data.get("reputation", reputation).duplicate(true)
	zone_control = data.get("zone_control", zone_control).duplicate(true)
