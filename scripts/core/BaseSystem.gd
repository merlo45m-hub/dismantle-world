extends Node

signal base_claimed(base_id: String, center: Vector3)
signal structure_placed(base_id: String, structure_id: String, grid_pos: Vector3)
signal defender_assigned(base_id: String, defender_id: String, role: String)

const STRUCTURE_CATALOG: Dictionary = {
	"wood_foundation": {"category": "foundation", "hp": 150.0, "power": 0.0, "water": 0.0, "defense": 2.0, "cost": {"scrap_wood": 6}},
	"concrete_foundation": {"category": "foundation", "hp": 350.0, "power": 0.0, "water": 0.0, "defense": 6.0, "cost": {"stone_chunk": 8}},
	"steel_foundation": {"category": "foundation", "hp": 550.0, "power": 0.0, "water": 0.0, "defense": 10.0, "cost": {"scrap_metal": 10}},
	"reinforced_foundation": {"category": "foundation", "hp": 800.0, "power": 0.0, "water": 0.0, "defense": 15.0, "cost": {"titanium_plate": 6, "scrap_metal": 10}},
	"wood_wall": {"category": "defense", "hp": 120.0, "power": 0.0, "water": 0.0, "defense": 5.0, "cost": {"scrap_wood": 4}},
	"steel_wall": {"category": "defense", "hp": 450.0, "power": 0.0, "water": 0.0, "defense": 16.0, "cost": {"scrap_metal": 8}},
	"electric_fence": {"category": "defense", "hp": 300.0, "power": -4.0, "water": 0.0, "defense": 22.0, "cost": {"scrap_metal": 6, "copper_wire": 4}},
	"gate": {"category": "defense", "hp": 350.0, "power": 0.0, "water": 0.0, "defense": 12.0, "cost": {"scrap_metal": 8}},
	"auto_turret": {"category": "turret", "hp": 220.0, "power": -8.0, "water": 0.0, "defense": 35.0, "cost": {"scrap_metal": 10, "electronic_board": 2}},
	"tesla_turret": {"category": "turret", "hp": 260.0, "power": -14.0, "water": 0.0, "defense": 50.0, "cost": {"titanium_plate": 4, "superconductor": 2}},
	"spike_trap": {"category": "trap", "hp": 100.0, "power": 0.0, "water": 0.0, "defense": 10.0, "cost": {"scrap_metal": 4}},
	"generator": {"category": "utility", "hp": 200.0, "power": 25.0, "water": 0.0, "defense": 0.0, "cost": {"scrap_metal": 10, "induction_motor": 1}},
	"solar_panel": {"category": "utility", "hp": 140.0, "power": 15.0, "water": 0.0, "defense": 0.0, "cost": {"copper_wire": 6, "electronic_board": 2}},
	"water_purifier": {"category": "utility", "hp": 160.0, "power": -5.0, "water": 12.0, "defense": 0.0, "cost": {"scrap_metal": 6, "scrap_plastic": 4}},
	"greenhouse": {"category": "utility", "hp": 180.0, "power": -4.0, "water": -6.0, "defense": 0.0, "cost": {"scrap_wood": 8, "scrap_plastic": 6}},
	"auto_smelter": {"category": "utility", "hp": 180.0, "power": -2.0, "water": 0.0, "defense": 0.0, "cost": {"scrap_metal": 12, "electronic_board": 1}},
	"workshop": {"category": "workstation", "hp": 250.0, "power": -3.0, "water": 0.0, "defense": 0.0, "cost": {"scrap_metal": 12, "scrap_wood": 6}},
	"storage_crate": {"category": "storage", "hp": 120.0, "power": 0.0, "water": 0.0, "defense": 0.0, "cost": {"scrap_wood": 4, "scrap_metal": 2}},
	"bed": {"category": "living", "hp": 100.0, "power": 0.0, "water": 0.0, "defense": 0.0, "cost": {"scrap_wood": 6}}
}

var bases: Dictionary = {}

static func snap_to_grid(pos: Vector3, grid_size: float = 2.0) -> Vector3:
	return Vector3(
		round(pos.x / grid_size) * grid_size,
		round(pos.y / grid_size) * grid_size,
		round(pos.z / grid_size) * grid_size
	)

func claim_territory(base_id: String, center: Vector3, radius: float = 16.0) -> bool:
	if base_id.is_empty() or bases.has(base_id):
		return false
	bases[base_id] = {
		"center": [center.x, center.y, center.z],
		"radius": radius,
		"structures": [],
		"garrison": [],
		"storage": {}
	}
	base_claimed.emit(base_id, center)
	return true

func can_place_structure(base_id: String, structure_id: String, world_pos: Vector3, grid_size: float = 2.0) -> bool:
	if not bases.has(base_id) or not STRUCTURE_CATALOG.has(structure_id):
		return false
	var snapped: Vector3 = snap_to_grid(world_pos, grid_size)
	var b: Dictionary = bases[base_id]
	var center_arr: Array = b["center"]
	var center: Vector3 = Vector3(float(center_arr[0]), float(center_arr[1]), float(center_arr[2]))
	return snapped.distance_to(center) <= float(b["radius"])

func place_structure(base_id: String, structure_id: String, world_pos: Vector3, grid_size: float = 2.0) -> Dictionary:
	if not bases.has(base_id) or not STRUCTURE_CATALOG.has(structure_id):
		return {"success": false, "reason": "invalid_base_or_structure"}
	var snapped: Vector3 = snap_to_grid(world_pos, grid_size)
	var b: Dictionary = bases[base_id]
	var center_arr: Array = b["center"]
	var center: Vector3 = Vector3(float(center_arr[0]), float(center_arr[1]), float(center_arr[2]))
	if snapped.distance_to(center) > float(b["radius"]):
		return {"success": false, "reason": "out_of_territory"}
	var spec: Dictionary = STRUCTURE_CATALOG[structure_id]
	var entry: Dictionary = {
		"id": structure_id,
		"pos": [snapped.x, snapped.y, snapped.z],
		"hp": float(spec["hp"])
	}
	b["structures"].append(entry)
	structure_placed.emit(base_id, structure_id, snapped)
	return {"success": true, "grid_pos": snapped, "structure": entry}

func get_power_balance(base_id: String) -> float:
	if not bases.has(base_id):
		return 0.0
	var net: float = 0.0
	for s in bases[base_id]["structures"]:
		var spec: Dictionary = STRUCTURE_CATALOG.get(str(s["id"]), {})
		net += float(spec.get("power", 0.0))
	return net

func get_water_balance(base_id: String) -> float:
	if not bases.has(base_id):
		return 0.0
	var net: float = 0.0
	for s in bases[base_id]["structures"]:
		var spec: Dictionary = STRUCTURE_CATALOG.get(str(s["id"]), {})
		net += float(spec.get("water", 0.0))
	return net

func assign_defender(base_id: String, defender_id: String, role: String = "guard") -> bool:
	if not bases.has(base_id) or defender_id.is_empty():
		return false
	bases[base_id]["garrison"].append({"id": defender_id, "role": role})
	defender_assigned.emit(base_id, defender_id, role)
	return true

func get_defense_rating(base_id: String) -> float:
	if not bases.has(base_id):
		return 0.0
	var rating: float = 0.0
	var powered: bool = get_power_balance(base_id) >= 0.0
	for s in bases[base_id]["structures"]:
		var spec: Dictionary = STRUCTURE_CATALOG.get(str(s["id"]), {})
		var p_req: float = float(spec.get("power", 0.0))
		if p_req < 0.0 and not powered:
			continue
		rating += float(spec.get("defense", 0.0))
	rating += float(bases[base_id]["garrison"].size()) * 15.0
	return rating

func resolve_siege(base_id: String, threat_rating: float = 50.0) -> Dictionary:
	if not bases.has(base_id):
		return {"success": false, "reason": "no_base"}
	var powered: bool = get_power_balance(base_id) >= 0.0
	var eff_def: float = get_defense_rating(base_id) * (1.0 if powered else 0.5)
	var repelled: bool = eff_def >= threat_rating
	var b: Dictionary = bases[base_id]
	var storage: Dictionary = b.get("storage", {})
	if repelled:
		storage["scrap_metal"] = int(storage.get("scrap_metal", 0)) + 5
		storage["electronic_board"] = int(storage.get("electronic_board", 0)) + 1
	return {"success": repelled, "defense": eff_def, "powered": powered, "threat": threat_rating}

func tick_automation(base_id: String, hours: float) -> Dictionary:
	if not bases.has(base_id) or hours <= 0.0:
		return {}
	var b: Dictionary = bases[base_id]
	var storage: Dictionary = b["storage"]
	var produced: Dictionary = {}
	var water_net: float = get_water_balance(base_id)
	var power_net: float = get_power_balance(base_id)
	if power_net >= 0.0 and water_net > 0.0:
		var clean_water: int = int(floor(water_net * hours * 0.5))
		if clean_water > 0:
			storage["clean_water"] = int(storage.get("clean_water", 0)) + clean_water
			produced["clean_water"] = clean_water
	for s in b["structures"]:
		if s["id"] == "greenhouse" and power_net >= 0.0 and water_net >= 0.0:
			var food: int = int(floor(2.0 * hours))
			if food > 0:
				storage["ration_pack"] = int(storage.get("ration_pack", 0)) + food
				produced["ration_pack"] = int(produced.get("ration_pack", 0)) + food
		elif s["id"] == "auto_smelter" and power_net >= 0.0:
			var smelted: int = int(floor(2.0 * hours))
			if smelted > 0:
				storage["refined_metal"] = int(storage.get("refined_metal", 0)) + smelted
				produced["refined_metal"] = int(produced.get("refined_metal", 0)) + smelted
	return produced

func collect_storage(base_id: String) -> Dictionary:
	if not bases.has(base_id):
		return {}
	var b: Dictionary = bases[base_id]
	var storage: Dictionary = b.get("storage", {})
	var collected: Dictionary = {}
	var inv = get_node_or_null("/root/InventoryManager")
	for item_id in storage.keys():
		var amt: int = int(storage[item_id])
		if amt > 0:
			if inv != null:
				inv.add_item(str(item_id), amt)
			collected[str(item_id)] = amt
	storage.clear()
	return collected

func get_base_summary(base_id: String) -> Dictionary:
	if not bases.has(base_id):
		return {}
	return {
		"power_net": get_power_balance(base_id),
		"water_net": get_water_balance(base_id),
		"defense_rating": get_defense_rating(base_id),
		"structure_count": bases[base_id]["structures"].size()
	}

func to_dict() -> Dictionary:
	return {"bases": bases.duplicate(true)}

func from_dict(data: Dictionary) -> void:
	bases = data.get("bases", {}).duplicate(true)
