extends Node

signal event_started(event_id: String, event_data: Dictionary)
signal event_resolved(event_id: String, success: bool, rewards: Dictionary)

const EVENT_TYPES: Dictionary = {
	"horde_attack": {"category": "combat", "base_difficulty": 3, "next_event": "supply_drop"},
	"supply_drop": {"category": "scavenge", "base_difficulty": 2, "next_event": ""},
	"ash_storm": {"category": "hazard", "base_difficulty": 2, "next_event": ""},
	"radiation_spike": {"category": "hazard", "base_difficulty": 4, "next_event": "anomaly_tear"},
	"faction_skirmish": {"category": "faction", "base_difficulty": 3, "next_event": ""},
	"anomaly_tear": {"category": "anomaly", "base_difficulty": 5, "next_event": ""},
	"infestation": {"category": "horde", "base_difficulty": 4, "next_event": "horde_attack"}
}

var active_events: Dictionary = {}
var event_history: Array[Dictionary] = []

func trigger_event(event_type: String, region_id: int = 1, player_level: int = 1) -> Dictionary:
	if not EVENT_TYPES.has(event_type):
		return {"success": false, "reason": "unknown_event_type"}
	var spec: Dictionary = EVENT_TYPES[event_type]
	var eid: String = "%s_%d_%d" % [event_type, region_id, event_history.size() + active_events.size() + 1]
	var difficulty: int = int(spec["base_difficulty"]) + int(floor(float(player_level) * 0.5))
	var data: Dictionary = {
		"id": eid,
		"type": event_type,
		"category": spec["category"],
		"region_id": region_id,
		"difficulty": difficulty,
		"active": true
	}
	active_events[eid] = data
	event_started.emit(eid, data)
	return data

func resolve_event(event_id: String, success: bool) -> Dictionary:
	if not active_events.has(event_id):
		return {"success": false, "reason": "not_found"}
	var ev: Dictionary = active_events[event_id]
	active_events.erase(event_id)
	ev["active"] = false
	ev["outcome"] = "victory" if success else "failed"
	event_history.append(ev)
	var rewards: Dictionary = {}
	if success:
		rewards = {"scrap_metal": 5 * int(ev["difficulty"]), "rep_delta": 10}
	event_resolved.emit(event_id, success, rewards)
	var next_type: String = str(EVENT_TYPES.get(str(ev["type"]), {}).get("next_event", ""))
	if success and not next_type.is_empty():
		trigger_event(next_type, int(ev["region_id"]), 1)
	return {"success": true, "rewards": rewards, "chained_event": next_type}

func to_dict() -> Dictionary:
	return {
		"active_events": active_events.duplicate(true),
		"event_history": event_history.duplicate(true)
	}

func from_dict(data: Dictionary) -> void:
	active_events = data.get("active_events", {}).duplicate(true)
	event_history.assign(data.get("event_history", []))
