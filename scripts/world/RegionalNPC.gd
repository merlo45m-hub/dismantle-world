class_name RegionalNPC
extends Area3D

signal npc_available(npc: RegionalNPC)
signal npc_unavailable(npc: RegionalNPC)

@export var npc_id: String = "mech_rex"
@export var display_name: String = "Rex"
@export var role_title: String = "Scrap Engineer"
@export var region_id: int = 1
@export var quest_id: String = "side_rust_salvage"
@export var greeting_line: String = "Bring me salvaged parts and I will keep your rig running."
@export var trade_give_item: String = "scrap_metal"
@export var trade_give_cost: int = 6
@export var trade_receive_item: String = "medkit"
@export var trade_receive_amount: int = 1

var _player_nearby: bool = false
var _quest_start_dismantled: int = -1

func _ready() -> void:
	add_to_group("regional_npc")
	collision_layer = 4
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_player_nearby = true
		npc_available.emit(self)

func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		_player_nearby = false
		npc_unavailable.emit(self)

func interact_quest() -> Dictionary:
	var qs = get_node_or_null("/root/QuestSystem")
	var npcs = get_node_or_null("/root/NPCSystem")
	if qs == null:
		return {"success": false, "status": "no_quest_system"}
	if qs.completed_quests.has(quest_id):
		return {"success": true, "status": "already_completed", "quest_id": quest_id}
	if not qs.active_quests.has(quest_id):
		qs.start_quest(quest_id)
		var save = get_node_or_null("/root/SaveSystem")
		_quest_start_dismantled = int(save.stat_objects_dismantled) if save != null else 0
		if npcs != null:
			npcs.record_memory(npc_id, "started_%s" % quest_id, 3)
		return {"success": true, "status": "started", "quest_id": quest_id}
	var save_chk = get_node_or_null("/root/SaveSystem")
	var cur_dis: int = int(save_chk.stat_objects_dismantled) if save_chk != null else 0
	if _quest_start_dismantled >= 0 and cur_dis <= _quest_start_dismantled:
		return {"success": false, "status": "needs_field_progress", "quest_id": quest_id}
	_quest_start_dismantled = cur_dis
	var res: Dictionary = qs.advance_objective(quest_id, "diplomacy")
	if npcs != null:
		npcs.record_memory(npc_id, "progressed_%s" % quest_id, 5)
	return res

func execute_trade() -> Dictionary:
	var npcs = get_node_or_null("/root/NPCSystem")
	if npcs == null:
		return {"success": false, "reason": "no_npc_system"}
	return npcs.trade_with_npc(npc_id, trade_give_item, trade_give_cost, trade_receive_item, trade_receive_amount)
