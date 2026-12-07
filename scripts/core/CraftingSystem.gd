extends Node

signal item_crafted(recipe_id: String, output_id: String, quality: int)
signal blueprint_unlocked(recipe_id: String)

enum Tier {
	IMPROVISED = 1,
	BASIC = 2,
	ADVANCED = 3,
	HIGH_TECH = 4,
	EXPERIMENTAL = 5
}

enum Quality {
	NORMAL = 1,
	FINE = 2,
	SUPERIOR = 3,
	MASTERWORK = 4,
	LEGENDARY = 5
}

const RECIPE_CATALOG: Dictionary = {
	# Tier 1: Improvised
	"duct_tape": {"tier": Tier.IMPROVISED, "workstation": 1, "cost": {"scrap_plastic": 2}, "output_id": "duct_tape", "amount": 2, "blueprint_required": false},
	"wooden_plank": {"tier": Tier.IMPROVISED, "workstation": 1, "cost": {"scrap_wood": 3}, "output_id": "wooden_plank", "amount": 2, "blueprint_required": false},
	"bandage": {"tier": Tier.IMPROVISED, "workstation": 1, "cost": {"scrap_wood": 1, "scrap_plastic": 1}, "output_id": "bandage", "amount": 1, "blueprint_required": false},
	"torch": {"tier": Tier.IMPROVISED, "workstation": 1, "cost": {"scrap_wood": 2, "scrap_resin": 1}, "output_id": "torch", "amount": 1, "blueprint_required": false},
	"spike_kit": {"tier": Tier.IMPROVISED, "workstation": 1, "cost": {"scrap_metal": 3}, "output_id": "spike_kit", "amount": 1, "blueprint_required": false},
	# Tier 2: Basic
	"iron_ingot": {"tier": Tier.BASIC, "workstation": 1, "cost": {"scrap_metal": 4}, "output_id": "refined_metal", "amount": 2, "blueprint_required": false},
	"medkit": {"tier": Tier.BASIC, "workstation": 1, "cost": {"scrap_wood": 3, "scrap_metal": 2}, "output_id": "medkit", "amount": 1, "blueprint_required": false},
	"iron_ration": {"tier": Tier.BASIC, "workstation": 1, "cost": {"scrap_wood": 3, "rubber_scrap": 2}, "output_id": "ration_pack", "amount": 2, "blueprint_required": false},
	"scrap_grenade": {"tier": Tier.BASIC, "workstation": 1, "cost": {"scrap_metal": 4, "copper_wire": 1}, "output_id": "scrap_grenade", "amount": 1, "blueprint_required": false},
	"repair_kit": {"tier": Tier.BASIC, "workstation": 1, "cost": {"scrap_metal": 3, "scrap_wood": 2}, "output_id": "repair_kit", "amount": 1, "blueprint_required": false},
	# Tier 3: Advanced
	"scrap_tripmine": {"tier": Tier.ADVANCED, "workstation": 2, "cost": {"scrap_metal": 4, "electronic_board": 1}, "output_id": "scrap_tripmine", "amount": 1, "blueprint_required": false},
	"rifle_ammo": {"tier": Tier.ADVANCED, "workstation": 2, "cost": {"scrap_metal": 4, "copper_wire": 2}, "output_id": "rifle_ammo", "amount": 10, "blueprint_required": false},
	"battery_cell": {"tier": Tier.ADVANCED, "workstation": 2, "cost": {"copper_wire": 4, "electronic_board": 1}, "output_id": "battery_cell", "amount": 2, "blueprint_required": false},
	"composite_plate": {"tier": Tier.ADVANCED, "workstation": 2, "cost": {"scrap_plastic": 4, "scrap_resin": 2}, "output_id": "composite_plate", "amount": 2, "blueprint_required": false},
	"antibiotics": {"tier": Tier.ADVANCED, "workstation": 2, "cost": {"medkit": 1, "electronic_board": 1}, "output_id": "antibiotics", "amount": 1, "blueprint_required": true},
	# Tier 4: High-Tech
	"titanium_plate": {"tier": Tier.HIGH_TECH, "workstation": 3, "cost": {"scrap_metal": 10}, "output_id": "titanium_plate", "amount": 2, "blueprint_required": false},
	"superconductor": {"tier": Tier.HIGH_TECH, "workstation": 3, "cost": {"copper_wire": 8}, "output_id": "superconductor", "amount": 1, "blueprint_required": false},
	"plasma_cell": {"tier": Tier.HIGH_TECH, "workstation": 3, "cost": {"battery_cell": 2, "superconductor": 1}, "output_id": "plasma_cell", "amount": 2, "blueprint_required": true},
	"carbide_mod": {"tier": Tier.HIGH_TECH, "workstation": 3, "cost": {"titanium_plate": 2, "electronic_board": 2}, "output_id": "carbide_mod", "amount": 1, "blueprint_required": true},
	# Tier 5: Experimental
	"void_core": {"tier": Tier.EXPERIMENTAL, "workstation": 4, "cost": {"titanium_plate": 6, "superconductor": 4}, "output_id": "void_core", "amount": 1, "blueprint_required": true},
	"exo_frame": {"tier": Tier.EXPERIMENTAL, "workstation": 4, "cost": {"titanium_plate": 8, "hydraulic_pump": 4, "superconductor": 2}, "output_id": "exo_frame", "amount": 1, "blueprint_required": true}
}

var unlocked_blueprints: Array[String] = []

func unlock_blueprint(recipe_id: String) -> bool:
	if not RECIPE_CATALOG.has(recipe_id):
		return false
	if not unlocked_blueprints.has(recipe_id):
		unlocked_blueprints.append(recipe_id)
		blueprint_unlocked.emit(recipe_id)
	return true

func has_blueprint(recipe_id: String) -> bool:
	var rec: Dictionary = RECIPE_CATALOG.get(recipe_id, {})
	if rec.is_empty():
		return false
	if not bool(rec.get("blueprint_required", false)):
		return true
	return unlocked_blueprints.has(recipe_id)

func can_craft(recipe_id: String, inv: Node, workstation_tier: int = 1) -> bool:
	if not RECIPE_CATALOG.has(recipe_id) or inv == null:
		return false
	if not has_blueprint(recipe_id):
		return false
	var rec: Dictionary = RECIPE_CATALOG[recipe_id]
	if workstation_tier < int(rec.get("workstation", 1)):
		return false
	var cost: Dictionary = rec.get("cost", {})
	for item_id in cost:
		if int(inv.get_item_count(item_id)) < int(cost[item_id]):
			return false
	return true

func craft(recipe_id: String, inv: Node, workstation_tier: int = 1, skill_level: int = 1) -> Dictionary:
	if not can_craft(recipe_id, inv, workstation_tier):
		return {"success": false, "reason": "requirements_not_met"}
	var rec: Dictionary = RECIPE_CATALOG[recipe_id]
	var cost: Dictionary = rec.get("cost", {})
	for item_id in cost:
		inv.remove_item(item_id, int(cost[item_id]))
	var out_id: String = str(rec["output_id"])
	var out_amt: int = int(rec["amount"])
	inv.add_item(out_id, out_amt)
	var quality: int = clampi(1 + int(skill_level / 3), Quality.NORMAL, Quality.LEGENDARY)
	item_crafted.emit(recipe_id, out_id, quality)
	return {
		"success": true,
		"recipe_id": recipe_id,
		"output_id": out_id,
		"amount": out_amt,
		"quality": quality
	}

func craft_batch(recipe_id: String, count: int, inv: Node, workstation_tier: int = 1, skill_level: int = 1) -> Dictionary:
	var crafted: int = 0
	var total_amount: int = 0
	for _i in range(maxi(1, count)):
		var res: Dictionary = craft(recipe_id, inv, workstation_tier, skill_level)
		if not bool(res.get("success", false)):
			break
		crafted += 1
		total_amount += int(res.get("amount", 0))
	return {"success": crafted > 0, "crafted": crafted, "total_amount": total_amount}

func get_available_recipes(workstation_tier: int = 1) -> Array[String]:
	var out: Array[String] = []
	for rid in RECIPE_CATALOG:
		if has_blueprint(str(rid)) and int(RECIPE_CATALOG[rid].get("workstation", 1)) <= workstation_tier:
			out.append(str(rid))
	return out

func to_dict() -> Dictionary:
	return {
		"unlocked_blueprints": unlocked_blueprints.duplicate()
	}

func from_dict(data: Dictionary) -> void:
	unlocked_blueprints.clear()
	var bps = data.get("unlocked_blueprints", [])
	if bps is Array:
		for bp in bps:
			var bid: String = str(bp)
			if RECIPE_CATALOG.has(bid) and not unlocked_blueprints.has(bid):
				unlocked_blueprints.append(bid)
