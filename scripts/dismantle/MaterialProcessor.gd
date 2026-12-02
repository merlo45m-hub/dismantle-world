class_name MaterialProcessor
extends RefCounted

enum Purity {
	IMPURE = 1,
	REFINED = 2,
	PURE = 3,
	ULTRA_PURE = 4
}

enum Station {
	SMELTER,
	SHREDDER,
	SEPARATOR
}

const RECIPES: Dictionary = {
	"scrap_metal": {
		"station": Station.SMELTER,
		"input_cost": 4,
		"output_id": "refined_metal",
		"output_amount": 2,
		"byproduct_id": "slag",
		"byproduct_amount": 1,
		"purity": Purity.REFINED
	},
	"refined_metal": {
		"station": Station.SEPARATOR,
		"input_cost": 3,
		"output_id": "titanium_plate",
		"output_amount": 1,
		"byproduct_id": "metal_dust",
		"byproduct_amount": 1,
		"purity": Purity.PURE
	},
	"copper_wire": {
		"station": Station.SEPARATOR,
		"input_cost": 4,
		"output_id": "superconductor",
		"output_amount": 1,
		"byproduct_id": "rare_earth_trace",
		"byproduct_amount": 1,
		"purity": Purity.ULTRA_PURE
	},
	"scrap_plastic": {
		"station": Station.SHREDDER,
		"input_cost": 4,
		"output_id": "composite_plate",
		"output_amount": 2,
		"byproduct_id": "industrial_gas",
		"byproduct_amount": 1,
		"purity": Purity.REFINED
	},
	"stone_chunk": {
		"station": Station.SHREDDER,
		"input_cost": 4,
		"output_id": "refined_aggregate",
		"output_amount": 2,
		"byproduct_id": "silica_dust",
		"byproduct_amount": 1,
		"purity": Purity.REFINED
	}
}

static func get_purity_name(purity: int) -> String:
	match purity:
		Purity.IMPURE: return "Impure"
		Purity.REFINED: return "Refined"
		Purity.PURE: return "Pure"
		Purity.ULTRA_PURE: return "Ultra-Pure"
		_: return "Unknown"

static func process_material(
	raw_id: String,
	available_amount: int,
	efficiency_bonus: float = 1.0,
	contamination: String = ""
) -> Dictionary:
	if not RECIPES.has(raw_id):
		return {"success": false, "reason": "unknown_recipe", "raw_id": raw_id}
	var recipe: Dictionary = RECIPES[raw_id]
	var cost: int = int(recipe["input_cost"])
	if available_amount < cost:
		return {
			"success": false,
			"reason": "insufficient_material",
			"required": cost,
			"available": available_amount
		}

	var mult: float = max(1.0, efficiency_bonus)
	if not contamination.is_empty():
		mult *= 0.80
	var out_amt: int = max(1, int(floor(float(recipe["output_amount"]) * mult)))
	var byp_amt: int = int(recipe["byproduct_amount"])
	var purity: int = int(recipe["purity"])
	if not contamination.is_empty() and purity > Purity.IMPURE:
		purity -= 1

	return {
		"success": true,
		"station": int(recipe["station"]),
		"consumed_id": raw_id,
		"consumed_amount": cost,
		"output_id": str(recipe["output_id"]),
		"output_amount": out_amt,
		"purity": purity,
		"purity_name": get_purity_name(purity),
		"byproduct_id": str(recipe["byproduct_id"]),
		"byproduct_amount": byp_amt,
		"decontaminated": not contamination.is_empty()
	}

static func process_with_inventory(
	inv: Node,
	raw_id: String,
	efficiency_bonus: float = 1.0,
	contamination: String = ""
) -> Dictionary:
	if inv == null:
		return {"success": false, "reason": "no_inventory"}
	var have: int = int(inv.get_item_count(raw_id)) if inv.has_method("get_item_count") else 0
	var res: Dictionary = process_material(raw_id, have, efficiency_bonus, contamination)
	if not bool(res.get("success", false)):
		return res
	inv.remove_item(raw_id, int(res["consumed_amount"]))
	inv.add_item(str(res["output_id"]), int(res["output_amount"]))
	inv.add_item(str(res["byproduct_id"]), int(res["byproduct_amount"]))
	return res
