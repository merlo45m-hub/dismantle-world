extends Node

signal item_added(item_id: String, amount: int, total: int)
signal item_removed(item_id: String, amount: int, total: int)
signal tool_upgraded(new_tier: int)
signal perk_unlocked(perk_id: String)
signal rifle_unlocked()

var inventory: Dictionary = {}
var equipped_tool_tier: int = 1
var equipped_tool_damage: float = 25.0
var unlocked_perks: Array[String] = []
var has_rifle: bool = false

const RIFLE_COST: Dictionary = {
	"scrap_metal": 12,
	"copper_wire": 4
}

const PERK_ORDER: Array[String] = ["speed_boots", "reinforced_vest", "magnet_coil"]
const PERK_CATALOG: Dictionary = {
	"speed_boots": {
		"name": "Turbo Boots (+25% Speed)",
		"cost": {"scrap_wood": 6, "scrap_metal": 8}
	},
	"reinforced_vest": {
		"name": "Plated Vest (+50 Max HP)",
		"cost": {"scrap_metal": 10, "stone_chunk": 4}
	},
	"magnet_coil": {
		"name": "Magnet Coil (2x Loot Range)",
		"cost": {"scrap_metal": 6, "copper_wire": 6}
	}
}

## Upgrade table from Tier 1 up to Tier 6 (Exotic Alloys)
const TOOL_UPGRADES: Dictionary = {
	2: {
		"name": "Iron Crowbar",
		"damage": 40.0,
		"cost": {"scrap_wood": 8}
	},
	3: {
		"name": "Reinforced Sledge",
		"damage": 60.0,
		"cost": {"scrap_wood": 8, "scrap_metal": 10}
	},
	4: {
		"name": "Pneumatic Cutter",
		"damage": 85.0,
		"cost": {"scrap_metal": 16, "stone_chunk": 8}
	},
	5: {
		"name": "Plasma Torch",
		"damage": 125.0,
		"cost": {"copper_wire": 10, "titanium_plate": 8}
	},
	6: {
		"name": "Thermal Lance",
		"damage": 180.0,
		"cost": {"titanium_plate": 16, "hydraulic_pump": 6, "superconductor": 4}
	}
}

const GRENADE_COST: Dictionary = {
	"scrap_metal": 4,
	"copper_wire": 1
}

const SMELT_COST: Dictionary = {
	"scrap_wood": 4
}

const MEDKIT_CRAFT_COST: Dictionary = {
	"scrap_wood": 3,
	"scrap_metal": 2
}

func _ready() -> void:
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		if not save.saved_inventory.is_empty():
			for k in save.saved_inventory:
				inventory[str(k)] = int(save.saved_inventory[k])
		else:
			inventory["scrap_grenade"] = 2
		equipped_tool_tier = max(1, int(save.saved_tool_tier))
		equipped_tool_damage = max(25.0, float(save.saved_tool_damage))
		unlocked_perks.assign(save.saved_perks)
		has_rifle = bool(save.saved_has_rifle)
	else:
		inventory["scrap_grenade"] = 2

func try_craft_rifle() -> bool:
	if has_rifle:
		return true
	if not spend_resources(RIFLE_COST):
		return false
	has_rifle = true
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("upgrade", 0.03)
	rifle_unlocked.emit()
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.save_all()
	return true

func has_perk(perk_id: String) -> bool:
	return perk_id in unlocked_perks

func get_next_perk() -> Dictionary:
	for pid in PERK_ORDER:
		if not has_perk(pid):
			var d = PERK_CATALOG[pid].duplicate(true)
			d["id"] = pid
			return d
	return {}

func try_craft_next_perk() -> bool:
	var next_p = get_next_perk()
	if next_p.is_empty():
		return false
	var cost: Dictionary = next_p.get("cost", {})
	if not spend_resources(cost):
		return false
	var pid = str(next_p["id"])
	unlocked_perks.append(pid)
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("upgrade", 0.03)
	perk_unlocked.emit(pid)
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.save_all()
	return true

func try_craft_grenade() -> bool:
	if not spend_resources(GRENADE_COST):
		return false
	add_item("scrap_grenade", 2)
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("upgrade", 0.05)
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.save_all()
	return true

func try_smelt_wood_to_metal() -> bool:
	if not spend_resources(SMELT_COST):
		return false
	add_item("scrap_metal", 2)
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("upgrade", 0.06)
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.save_all()
	return true

func try_craft_medkit() -> bool:
	if not spend_resources(MEDKIT_CRAFT_COST):
		return false
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0 and players[0].has_method("heal"):
		players[0].heal(45.0)
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("pickup", 0.04)
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.save_all()
	return true

func add_item(item_id: String, amount: int) -> void:
	if amount <= 0:
		return
	var current = int(inventory.get(item_id, 0))
	var new_total = current + amount
	inventory[item_id] = new_total
	item_added.emit(item_id, amount, new_total)

func remove_item(item_id: String, amount: int) -> bool:
	var current = int(inventory.get(item_id, 0))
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
	return int(inventory.get(item_id, 0))

func can_afford(cost_dict: Dictionary) -> bool:
	for item_id in cost_dict:
		if get_item_count(item_id) < int(cost_dict[item_id]):
			return false
	return true

func spend_resources(cost_dict: Dictionary) -> bool:
	if not can_afford(cost_dict):
		return false
	for item_id in cost_dict:
		remove_item(item_id, int(cost_dict[item_id]))
	return true

func get_next_upgrade() -> Dictionary:
	var next_tier = equipped_tool_tier + 1
	if not TOOL_UPGRADES.has(next_tier):
		return {}
	var data = TOOL_UPGRADES[next_tier].duplicate(true)
	data["tier"] = next_tier
	return data

func try_upgrade_next_tool() -> bool:
	var next_up = get_next_upgrade()
	if next_up.is_empty():
		return false
	var cost: Dictionary = next_up.get("cost", {})
	if not spend_resources(cost):
		return false
	upgrade_tool(int(next_up["tier"]), float(next_up["damage"]))
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("upgrade", 0.03)
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.save_all()
	return true

func upgrade_tool(tier: int, damage: float) -> void:
	equipped_tool_tier = tier
	equipped_tool_damage = damage
	tool_upgraded.emit(tier)
