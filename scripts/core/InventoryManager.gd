extends Node

signal item_added(item_id: String, amount: int, total: int)
signal item_removed(item_id: String, amount: int, total: int)
signal tool_upgraded(new_tier: int)
signal perk_unlocked(perk_id: String)
signal rifle_unlocked()
signal stats_upgraded()

var inventory: Dictionary = {}
var equipped_tool_tier: int = 1
var equipped_tool_damage: float = 25.0
var unlocked_perks: Array[String] = []
var has_rifle: bool = false
var stat_upgrades: Dictionary = {"hp_lv": 0, "stam_lv": 0, "dmg_lv": 0}

const RIFLE_COST: Dictionary = {
	"scrap_metal": 12,
	"copper_wire": 4
}

const PERK_ORDER: Array[String] = ["speed_boots", "reinforced_vest", "magnet_coil", "salvage_drone"]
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
	},
	"salvage_drone": {
		"name": "Salvage Drone (Orbital Collector)",
		"cost": {"scrap_metal": 8, "copper_wire": 4, "electronic_board": 2, "induction_motor": 1}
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

const TRIPMINE_COST: Dictionary = {
	"scrap_metal": 4,
	"electronic_board": 1
}

const SMELT_COST: Dictionary = {
	"scrap_wood": 4
}

const MEDKIT_CRAFT_COST: Dictionary = {
	"scrap_wood": 3,
	"scrap_metal": 2
}

const REFINE_TITANIUM_COST: Dictionary = {
	"scrap_metal": 10
}

const REFINE_SUPERCONDUCTOR_COST: Dictionary = {
	"copper_wire": 8
}

const SYNTHESIZE_COMPOSITE_COST: Dictionary = {
	"scrap_plastic": 4,
	"scrap_resin": 2
}

const FORGE_FASTENERS_COST: Dictionary = {
	"industrial_nails": 4,
	"scrap_wood": 2
}

const STAT_RECIPES: Array[Dictionary] = [
	{
		"key": "hp_lv",
		"name": "Cook Iron Ration (+15 Max HP)",
		"cost": {"scrap_wood": 3, "rubber_scrap": 2}
	},
	{
		"key": "stam_lv",
		"name": "Brew Stamina Tonic (+20 Stamina)",
		"cost": {"scrap_metal": 3, "brick_fragment": 2}
	},
	{
		"key": "dmg_lv",
		"name": "Forge Scrap Whetstone (+10% DMG)",
		"cost": {"copper_wire": 2, "electronic_board": 2}
	}
]

func _ready() -> void:
	load_saved_data()

func reset_state() -> void:
	inventory.clear()
	inventory["scrap_grenade"] = 2
	equipped_tool_tier = 1
	equipped_tool_damage = 25.0
	unlocked_perks.clear()
	has_rifle = false
	stat_upgrades = {"hp_lv": 0, "stam_lv": 0, "dmg_lv": 0}
	tool_upgraded.emit(1)
	stats_upgraded.emit()

func load_saved_data() -> void:
	inventory.clear()
	unlocked_perks.clear()
	stat_upgrades = {"hp_lv": 0, "stam_lv": 0, "dmg_lv": 0}
	equipped_tool_tier = 1
	equipped_tool_damage = 25.0
	has_rifle = false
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
		if not save.saved_stat_upgrades.is_empty():
			stat_upgrades = save.saved_stat_upgrades.duplicate(true)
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

func try_craft_tripmine() -> bool:
	if not spend_resources(TRIPMINE_COST):
		return false
	add_item("scrap_tripmine", 2)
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

func try_refine_titanium() -> bool:
	if not spend_resources(REFINE_TITANIUM_COST):
		return false
	add_item("titanium_plate", 1)
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play_cue("refine")
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.save_all()
	return true

func try_refine_superconductor() -> bool:
	if not spend_resources(REFINE_SUPERCONDUCTOR_COST):
		return false
	add_item("superconductor", 1)
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play_cue("refine")
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.save_all()
	return true

func can_synthesize_composite() -> bool:
	return can_afford(SYNTHESIZE_COMPOSITE_COST)

func try_synthesize_composite() -> bool:
	if not spend_resources(SYNTHESIZE_COMPOSITE_COST):
		return false
	add_item("titanium_plate", 1)
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play_cue("refine")
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.save_all()
	return true

func can_forge_fasteners() -> bool:
	return can_afford(FORGE_FASTENERS_COST)

func try_forge_fasteners() -> bool:
	if not spend_resources(FORGE_FASTENERS_COST):
		return false
	add_item("scrap_metal", 3)
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play_cue("refine")
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.save_all()
	return true

func get_next_stat_recipe() -> Dictionary:
	var best_idx: int = 0
	var min_lv: int = 999
	for i in range(STAT_RECIPES.size()):
		var k: String = str(STAT_RECIPES[i]["key"])
		var lv: int = int(stat_upgrades.get(k, 0))
		if lv < min_lv:
			min_lv = lv
			best_idx = i
	return STAT_RECIPES[best_idx]

func try_cook_next_stat() -> bool:
	var recipe: Dictionary = get_next_stat_recipe()
	var cost: Dictionary = recipe.get("cost", {})
	if not spend_resources(cost):
		return false
	var k: String = str(recipe["key"])
	stat_upgrades[k] = int(stat_upgrades.get(k, 0)) + 1
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play_cue("cook")
	stats_upgraded.emit()
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.save_all()
	return true

func get_cook_summary() -> String:
	var hp_lv: int = int(stat_upgrades.get("hp_lv", 0))
	var st_lv: int = int(stat_upgrades.get("stam_lv", 0))
	var dm_lv: int = int(stat_upgrades.get("dmg_lv", 0))
	return "+%dHP +%dStam +%d%%DMG" % [hp_lv * 15, st_lv * 20, dm_lv * 10]

func add_item(item_id: String, amount: int) -> void:
	if amount <= 0:
		return
	var current = int(inventory.get(item_id, 0))
	var new_total = current + amount
	inventory[item_id] = new_total
	item_added.emit(item_id, amount, new_total)

func remove_item(item_id: String, amount: int) -> bool:
	if amount <= 0:
		return false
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

func get_count(item_id: String) -> int:
	return get_item_count(item_id)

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
