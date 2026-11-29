extends Node

signal item_added(item_id: String, amount: int, total: int)
signal item_removed(item_id: String, amount: int, total: int)
signal tool_upgraded(new_tier: int)

var inventory: Dictionary = {}
var equipped_tool_tier: int = 1
var equipped_tool_damage: float = 25.0

func add_item(item_id: String, amount: int) -> void:
	if amount <= 0:
		return
	var current = inventory.get(item_id, 0)
	var new_total = current + amount
	inventory[item_id] = new_total
	item_added.emit(item_id, amount, new_total)

func remove_item(item_id: String, amount: int) -> bool:
	var current = inventory.get(item_id, 0)
	if current < amount:
		return false
	var new_total = current - amount
	if new_total == 0:
		inventory.erase(item_id)
	else:
		inventory[item_id] = new_total
	item_removed.emit(item_id, amount, new_total)
	return true

func get_item_count(item_id: String) -> int:
	return inventory.get(item_id, 0)

func can_afford(cost_dict: Dictionary) -> bool:
	for item_id in cost_dict:
		if get_item_count(item_id) < cost_dict[item_id]:
			return false
	return true

func spend_resources(cost_dict: Dictionary) -> bool:
	if not can_afford(cost_dict):
		return false
	for item_id in cost_dict:
		remove_item(item_id, cost_dict[item_id])
	return true

func upgrade_tool(tier: int, damage: float) -> void:
	equipped_tool_tier = tier
	equipped_tool_damage = damage
	tool_upgraded.emit(tier)
