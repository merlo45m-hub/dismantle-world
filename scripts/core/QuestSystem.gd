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
	"side_raider_bounty": {"act": 0, "type": "side", "steps": 2, "solutions": ["combat", "diplomacy"]},
	"side_rust_salvage": {"act": 1, "type": "side", "steps": 2, "solutions": ["crafting", "diplomacy"]},
	"side_coastal_boardwalk": {"act": 2, "type": "side", "steps": 2, "solutions": ["crafting", "diplomacy"]},
	"side_crater_cores": {"act": 3, "type": "side", "steps": 2, "solutions": ["combat", "diplomacy"]},
	"side_chicago_skyline": {"act": 4, "type": "side", "steps": 2, "solutions": ["stealth", "diplomacy"]}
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
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null:
		inv.add_item("scrap_metal", 8)
	var fs = get_node_or_null("/root/FactionSystem")
	if fs != null:
		fs.adjust_reputation("survivors", 15)
	quest_completed.emit(quest_id, ending_id)
	var chain := {
		"act1_arrival": "act2_investigation",
		"act2_investigation": "act3_confrontation",
		"act3_confrontation": "act4_resolution"
	}
	var next_q: String = str(chain.get(quest_id, ""))
	if not next_q.is_empty():
		start_quest(next_q)
	return {"success": true, "completed": true, "ending": ending_id, "next_quest": next_q}

func advance_active_main_quest(solution: String = "combat") -> Dictionary:
	for qid in ["act1_arrival", "act2_investigation", "act3_confrontation", "act4_resolution"]:
		if active_quests.has(qid):
			return advance_objective(qid, solution)
	return {"success": false, "reason": "no_active_main_quest"}

func to_dict() -> Dictionary:
	return {
		"active_quests": active_quests.duplicate(true),
		"completed_quests": completed_quests.duplicate(true)
	}

func from_dict(data: Dictionary) -> void:
	active_quests = data.get("active_quests", {}).duplicate(true)
	completed_quests = data.get("completed_quests", {}).duplicate(true)
