extends Node

signal quest_started(quest_id: String)
signal quest_updated(quest_id: String, step: int)
signal quest_completed(quest_id: String, ending_id: String)

const QUEST_CATALOG: Dictionary = {
	"act1_arrival": {"act": 1, "type": "main", "steps": 3, "solutions": ["combat", "stealth"]},
	"act2_investigation": {"act": 2, "type": "main", "steps": 4, "solutions": ["stealth", "diplomacy"]},
	"act3_confrontation": {"act": 3, "type": "main", "steps": 3, "solutions": ["combat", "diplomacy"]},
	"act4_resolution": {"act": 4, "type": "main", "steps": 2, "solutions": ["combat", "diplomacy", "crafting"]},
	"side_survivor_cache": {"act": 0, "type": "side", "steps": 2, "solutions": ["stealth", "crafting"]},
	"side_raider_bounty": {"act": 0, "type": "side", "steps": 2, "solutions": ["combat", "diplomacy"]}
}

var active_quests: Dictionary = {}
var completed_quests: Dictionary = {}

func start_quest(quest_id: String) -> bool:
	if not QUEST_CATALOG.has(quest_id) or active_quests.has(quest_id) or completed_quests.has(quest_id):
		return false
	var spec: Dictionary = QUEST_CATALOG[quest_id]
	active_quests[quest_id] = {
		"step": 0,
		"total_steps": int(spec["steps"]),
		"solution_used": ""
	}
	quest_started.emit(quest_id)
	return true

func advance_objective(quest_id: String, solution: String = "combat") -> Dictionary:
	if not active_quests.has(quest_id):
		return {"success": false, "reason": "not_active"}
	var q: Dictionary = active_quests[quest_id]
	q["step"] = int(q["step"]) + 1
	q["solution_used"] = solution
	quest_updated.emit(quest_id, int(q["step"]))
	if int(q["step"]) >= int(q["total_steps"]):
		return complete_quest(quest_id, solution)
	return {"success": true, "completed": false, "step": int(q["step"])}

func complete_quest(quest_id: String, ending_id: String = "standard") -> Dictionary:
	if not active_quests.has(quest_id):
		return {"success": false, "reason": "not_active"}
	var q: Dictionary = active_quests[quest_id]
	active_quests.erase(quest_id)
	completed_quests[quest_id] = {"ending": ending_id, "solution": q.get("solution_used", ending_id)}
	quest_completed.emit(quest_id, ending_id)
	return {"success": true, "completed": true, "ending": ending_id}

func to_dict() -> Dictionary:
	return {
		"active_quests": active_quests.duplicate(true),
		"completed_quests": completed_quests.duplicate(true)
	}

func from_dict(data: Dictionary) -> void:
	active_quests = data.get("active_quests", {}).duplicate(true)
	completed_quests = data.get("completed_quests", {}).duplicate(true)
