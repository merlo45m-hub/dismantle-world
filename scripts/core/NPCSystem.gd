extends Node

signal npc_relationship_changed(npc_id: String, affinity: int)
signal npc_died(npc_id: String)

var npcs: Dictionary = {
	"doc_elena": {"name": "Dr. Elena Vance", "role": "doctor", "faction": "survivors", "affinity": 15, "alive": true, "memory": []},
	"mech_rex": {"name": "Rex", "role": "engineer", "faction": "scavengers", "affinity": 10, "alive": true, "memory": []},
	"cmdr_kane": {"name": "Commander Kane", "role": "leader", "faction": "military", "affinity": 0, "alive": true, "memory": []}
}

func get_schedule_activity(hour: int) -> String:
	var h: int = posmod(hour, 24)
	if h >= 22 or h < 6:
		return "sleep"
	if h == 7 or h == 12 or h == 18:
		return "eat"
	if h >= 8 and h < 17:
		return "work"
	return "socialize"

func record_memory(npc_id: String, event_tag: String, affinity_delta: int = 0) -> bool:
	if not npcs.has(npc_id) or not bool(npcs[npc_id]["alive"]):
		return false
	npcs[npc_id]["memory"].append(event_tag)
	if affinity_delta != 0:
		npcs[npc_id]["affinity"] = clampi(int(npcs[npc_id]["affinity"]) + affinity_delta, -100, 100)
		npc_relationship_changed.emit(npc_id, int(npcs[npc_id]["affinity"]))
	return true

func run_dialogue_check(npc_id: String, skill_type: String, skill_level: int, difficulty: int = 3) -> Dictionary:
	if not npcs.has(npc_id) or not bool(npcs[npc_id]["alive"]):
		return {"success": false, "reason": "unavailable"}
	var aff_bonus: int = int(floor(float(npcs[npc_id]["affinity"]) / 25.0))
	var passed: bool = (skill_level + aff_bonus) >= difficulty
	record_memory(npc_id, "check_%s_%s" % [skill_type, "ok" if passed else "fail"], 5 if passed else -3)
	return {"success": passed, "npc_id": npc_id, "skill": skill_type}

func mark_npc_dead(npc_id: String) -> void:
	if npcs.has(npc_id) and bool(npcs[npc_id]["alive"]):
		npcs[npc_id]["alive"] = false
		npc_died.emit(npc_id)

func to_dict() -> Dictionary:
	return {"npcs": npcs.duplicate(true)}

func from_dict(data: Dictionary) -> void:
	npcs = data.get("npcs", npcs).duplicate(true)
