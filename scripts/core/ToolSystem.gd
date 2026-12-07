extends Node

signal tool_equipped(tool_id: String, tier: int)
signal tool_durability_changed(tool_id: String, current: float, max_val: float)
signal tool_energy_changed(tool_id: String, current: float, max_val: float)
signal tool_mod_installed(tool_id: String, mod_id: String)
signal tool_mastery_leveled_up(tool_id: String, new_level: int)

enum Category {
	IMPROVISED = 1,
	POWER = 2,
	INDUSTRIAL = 3,
	EXPERIMENTAL = 4,
	PROTOTYPE = 5
}

const MAX_MOD_SLOTS: int = 3
const MAX_MASTERY_LEVEL: int = 10

const TOOL_CATALOG: Dictionary = {
	# Tier 1: Improvised
	"pipe_wrench": {
		"name": "Pipe Wrench", "category": Category.IMPROVISED, "hardness": 1,
		"damage": 22.0, "speed": 1.15, "reach": 2.4, "efficiency": 1.0,
		"max_durability": 120.0, "uses_energy": false, "max_energy": 0.0
	},
	"crowbar": {
		"name": "Crowbar", "category": Category.IMPROVISED, "hardness": 1,
		"damage": 25.0, "speed": 1.0, "reach": 2.6, "efficiency": 1.05,
		"max_durability": 140.0, "uses_energy": false, "max_energy": 0.0
	},
	"fire_axe": {
		"name": "Fire Axe", "category": Category.IMPROVISED, "hardness": 2,
		"damage": 35.0, "speed": 0.95, "reach": 2.7, "efficiency": 1.1,
		"max_durability": 150.0, "uses_energy": false, "max_energy": 0.0
	},
	"sledgehammer": {
		"name": "Sledgehammer", "category": Category.IMPROVISED, "hardness": 3,
		"damage": 55.0, "speed": 0.80, "reach": 2.8, "efficiency": 1.0,
		"max_durability": 180.0, "uses_energy": false, "max_energy": 0.0
	},
	# Tier 2: Power Tools
	"reciprocating_saw": {
		"name": "Reciprocating Saw", "category": Category.POWER, "hardness": 3,
		"damage": 60.0, "speed": 1.25, "reach": 2.6, "efficiency": 1.25,
		"max_durability": 160.0, "uses_energy": true, "max_energy": 100.0
	},
	"angle_grinder": {
		"name": "Angle Grinder", "category": Category.POWER, "hardness": 4,
		"damage": 75.0, "speed": 1.30, "reach": 2.5, "efficiency": 1.30,
		"max_durability": 170.0, "uses_energy": true, "max_energy": 100.0
	},
	"jackhammer": {
		"name": "Jackhammer", "category": Category.POWER, "hardness": 4,
		"damage": 90.0, "speed": 0.95, "reach": 2.7, "efficiency": 1.20,
		"max_durability": 200.0, "uses_energy": true, "max_energy": 120.0
	},
	# Tier 3: Industrial
	"plasma_cutter": {
		"name": "Plasma Cutter", "category": Category.INDUSTRIAL, "hardness": 5,
		"damage": 115.0, "speed": 1.20, "reach": 3.0, "efficiency": 1.45,
		"max_durability": 220.0, "uses_energy": true, "max_energy": 150.0
	},
	"hydraulic_shear": {
		"name": "Hydraulic Shear", "category": Category.INDUSTRIAL, "hardness": 5,
		"damage": 130.0, "speed": 1.0, "reach": 2.8, "efficiency": 1.50,
		"max_durability": 240.0, "uses_energy": true, "max_energy": 150.0
	},
	"pneumatic_hammer": {
		"name": "Pneumatic Hammer", "category": Category.INDUSTRIAL, "hardness": 4,
		"damage": 105.0, "speed": 1.15, "reach": 2.8, "efficiency": 1.35,
		"max_durability": 230.0, "uses_energy": true, "max_energy": 140.0
	},
	# Tier 4: Experimental
	"laser_cutter": {
		"name": "Laser Cutter", "category": Category.EXPERIMENTAL, "hardness": 6,
		"damage": 155.0, "speed": 1.35, "reach": 3.4, "efficiency": 1.65,
		"max_durability": 260.0, "uses_energy": true, "max_energy": 180.0
	},
	"sonic_disintegrator": {
		"name": "Sonic Disintegrator", "category": Category.EXPERIMENTAL, "hardness": 6,
		"damage": 165.0, "speed": 1.20, "reach": 3.5, "efficiency": 1.70,
		"max_durability": 260.0, "uses_energy": true, "max_energy": 180.0
	},
	"plasma_torch": {
		"name": "Plasma Torch", "category": Category.EXPERIMENTAL, "hardness": 5,
		"damage": 140.0, "speed": 1.25, "reach": 3.1, "efficiency": 1.60,
		"max_durability": 250.0, "uses_energy": true, "max_energy": 170.0
	},
	# Tier 5: Prototype
	"matter_destabilizer": {
		"name": "Matter Destabilizer", "category": Category.PROTOTYPE, "hardness": 6,
		"damage": 210.0, "speed": 1.40, "reach": 3.8, "efficiency": 1.90,
		"max_durability": 320.0, "uses_energy": true, "max_energy": 220.0
	},
	"molecular_separator": {
		"name": "Molecular Separator", "category": Category.PROTOTYPE, "hardness": 6,
		"damage": 195.0, "speed": 1.45, "reach": 3.6, "efficiency": 2.10,
		"max_durability": 320.0, "uses_energy": true, "max_energy": 220.0
	},
	"void_cutter": {
		"name": "Void Cutter", "category": Category.PROTOTYPE, "hardness": 6,
		"damage": 230.0, "speed": 1.50, "reach": 4.0, "efficiency": 2.00,
		"max_durability": 350.0, "uses_energy": true, "max_energy": 250.0
	}
}

const HARDNESS_DEFAULT_TOOL: Dictionary = {
	1: "crowbar",
	2: "fire_axe",
	3: "sledgehammer",
	4: "angle_grinder",
	5: "plasma_cutter",
	6: "laser_cutter"
}

var equipped_tool_id: String = "crowbar"
var unlocked_tools: Array[String] = ["crowbar", "pipe_wrench"]
var tool_states: Dictionary = {}

func _ready() -> void:
	_ensure_tool_state(equipped_tool_id)
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null:
		inv.tool_upgraded.connect(_on_inventory_tool_upgraded)

func _on_inventory_tool_upgraded(new_tier: int) -> void:
	var mapped: String = str(HARDNESS_DEFAULT_TOOL.get(new_tier, "crowbar"))
	unlock_tool(mapped)
	equip_tool(mapped)

func _ensure_tool_state(tool_id: String) -> Dictionary:
	if not TOOL_CATALOG.has(tool_id):
		return {}
	if not tool_states.has(tool_id):
		var spec: Dictionary = TOOL_CATALOG[tool_id]
		tool_states[tool_id] = {
			"durability": float(spec["max_durability"]),
			"energy": float(spec["max_energy"]),
			"mods": [],
			"xp": 0,
			"level": 1
		}
	return tool_states[tool_id]

func unlock_tool(tool_id: String) -> bool:
	if not TOOL_CATALOG.has(tool_id):
		return false
	if not unlocked_tools.has(tool_id):
		unlocked_tools.append(tool_id)
	_ensure_tool_state(tool_id)
	return true

func equip_tool(tool_id: String) -> bool:
	if not TOOL_CATALOG.has(tool_id):
		return false
	if not unlocked_tools.has(tool_id):
		return false
	equipped_tool_id = tool_id
	_ensure_tool_state(tool_id)
	tool_equipped.emit(tool_id, int(TOOL_CATALOG[tool_id]["hardness"]))
	return true

func get_tool_spec(tool_id: String = "") -> Dictionary:
	var tid: String = equipped_tool_id if tool_id.is_empty() else tool_id
	return TOOL_CATALOG.get(tid, {})

func get_effective_stats(tool_id: String = "") -> Dictionary:
	var tid: String = equipped_tool_id if tool_id.is_empty() else tool_id
	if not TOOL_CATALOG.has(tid):
		return {}
	var spec: Dictionary = TOOL_CATALOG[tid]
	var st: Dictionary = _ensure_tool_state(tid)
	var level: int = int(st.get("level", 1))
	var dmg_mult: float = 1.0 + 0.04 * float(level - 1)
	var spd_mult: float = 1.0
	var reach_bonus: float = 0.0
	var eff_mult: float = 1.0 + 0.05 * float(level - 1)
	var wear_mult: float = max(0.5, 1.0 - 0.03 * float(level - 1))

	var mods: Array = st.get("mods", [])
	for m in mods:
		dmg_mult += float(m.get("damage_bonus", 0.0))
		spd_mult += float(m.get("speed_bonus", 0.0))
		reach_bonus += float(m.get("reach_bonus", 0.0))
		eff_mult += float(m.get("efficiency_bonus", 0.0))
		wear_mult = max(0.25, wear_mult - float(m.get("durability_bonus", 0.0)))
	var synergy_tier: int = 0
	if mods.size() >= MAX_MOD_SLOTS:
		synergy_tier = 2
		dmg_mult += 0.18
		spd_mult += 0.15
		reach_bonus += 0.5
	elif mods.size() >= 2:
		synergy_tier = 1
		dmg_mult += 0.10
		spd_mult += 0.10
		reach_bonus += 0.3

	var dur: float = float(st.get("durability", spec["max_durability"]))
	var broken: bool = dur <= 0.0
	var energy: float = float(st.get("energy", spec["max_energy"]))
	var out_of_energy: bool = bool(spec["uses_energy"]) and energy <= 0.0

	return {
		"tool_id": tid,
		"name": spec["name"],
		"category": spec["category"],
		"hardness": spec["hardness"],
		"damage": round(float(spec["damage"]) * dmg_mult * (0.35 if (broken or out_of_energy) else 1.0)),
		"speed": float(spec["speed"]) * spd_mult,
		"reach": float(spec["reach"]) + reach_bonus,
		"efficiency": float(spec["efficiency"]) * eff_mult,
		"wear_multiplier": wear_mult,
		"durability": dur,
		"max_durability": float(spec["max_durability"]),
		"energy": energy,
		"max_energy": float(spec["max_energy"]),
		"mastery_level": level,
		"synergy_tier": synergy_tier,
		"broken": broken,
		"out_of_energy": out_of_energy
	}

func degrade_tool(amount: float = 1.0, tool_id: String = "") -> float:
	var tid: String = equipped_tool_id if tool_id.is_empty() else tool_id
	var st: Dictionary = _ensure_tool_state(tid)
	if st.is_empty():
		return 0.0
	var stats: Dictionary = get_effective_stats(tid)
	var wear: float = amount * float(stats.get("wear_multiplier", 1.0))
	st["durability"] = max(0.0, float(st["durability"]) - wear)
	tool_durability_changed.emit(tid, st["durability"], float(TOOL_CATALOG[tid]["max_durability"]))
	return float(st["durability"])

func repair_tool(tool_id: String = "", amount: float = -1.0) -> bool:
	var tid: String = equipped_tool_id if tool_id.is_empty() else tool_id
	var st: Dictionary = _ensure_tool_state(tid)
	if st.is_empty():
		return false
	var max_dur: float = float(TOOL_CATALOG[tid]["max_durability"])
	if amount < 0.0:
		st["durability"] = max_dur
	else:
		st["durability"] = min(max_dur, float(st["durability"]) + amount)
	tool_durability_changed.emit(tid, st["durability"], max_dur)
	return true

func consume_energy(amount: float = 2.0, tool_id: String = "") -> bool:
	var tid: String = equipped_tool_id if tool_id.is_empty() else tool_id
	var st: Dictionary = _ensure_tool_state(tid)
	if st.is_empty():
		return false
	if not bool(TOOL_CATALOG[tid]["uses_energy"]):
		return true
	if float(st["energy"]) < amount:
		st["energy"] = 0.0
		tool_energy_changed.emit(tid, 0.0, float(TOOL_CATALOG[tid]["max_energy"]))
		return false
	st["energy"] = max(0.0, float(st["energy"]) - amount)
	tool_energy_changed.emit(tid, st["energy"], float(TOOL_CATALOG[tid]["max_energy"]))
	return true

func recharge_tool(amount: float = -1.0, tool_id: String = "") -> bool:
	var tid: String = equipped_tool_id if tool_id.is_empty() else tool_id
	var st: Dictionary = _ensure_tool_state(tid)
	if st.is_empty() or not bool(TOOL_CATALOG[tid]["uses_energy"]):
		return false
	var max_e: float = float(TOOL_CATALOG[tid]["max_energy"])
	st["energy"] = max_e if amount < 0.0 else min(max_e, float(st["energy"]) + amount)
	tool_energy_changed.emit(tid, st["energy"], max_e)
	return true

func install_mod(tool_id: String, mod_data: Dictionary) -> bool:
	var st: Dictionary = _ensure_tool_state(tool_id)
	if st.is_empty():
		return false
	var mods: Array = st["mods"]
	if mods.size() >= MAX_MOD_SLOTS:
		return false
	mods.append(mod_data.duplicate())
	tool_mod_installed.emit(tool_id, str(mod_data.get("id", "mod")))
	return true

func add_mastery_xp(xp: int, tool_id: String = "") -> int:
	var tid: String = equipped_tool_id if tool_id.is_empty() else tool_id
	var st: Dictionary = _ensure_tool_state(tid)
	if st.is_empty() or xp <= 0:
		return 1
	st["xp"] = int(st["xp"]) + xp
	var cur_lv: int = int(st["level"])
	while cur_lv < MAX_MASTERY_LEVEL and int(st["xp"]) >= cur_lv * 100:
		cur_lv += 1
		st["level"] = cur_lv
		tool_mastery_leveled_up.emit(tid, cur_lv)
	return int(st["level"])

func recommend_tool_for_hardness(hardness_tier: int) -> Dictionary:
	var best_unlocked: String = ""
	var best_eff: float = -1.0
	for tid in unlocked_tools:
		var spec: Dictionary = TOOL_CATALOG.get(tid, {})
		if int(spec.get("hardness", 0)) >= hardness_tier:
			var eff: float = float(spec.get("efficiency", 1.0))
			if eff > best_eff:
				best_eff = eff
				best_unlocked = tid
	if not best_unlocked.is_empty():
		return {"tool_id": best_unlocked, "name": TOOL_CATALOG[best_unlocked]["name"], "unlocked": true}
	var fallback_id: String = str(HARDNESS_DEFAULT_TOOL.get(clampi(hardness_tier, 1, 6), "crowbar"))
	return {"tool_id": fallback_id, "name": TOOL_CATALOG[fallback_id]["name"], "unlocked": false}

func to_dict() -> Dictionary:
	return {
		"equipped_tool_id": equipped_tool_id,
		"unlocked_tools": unlocked_tools.duplicate(),
		"tool_states": tool_states.duplicate(true)
	}

func from_dict(data: Dictionary) -> void:
	var eq: String = str(data.get("equipped_tool_id", "crowbar"))
	equipped_tool_id = eq if TOOL_CATALOG.has(eq) else "crowbar"
	var ut = data.get("unlocked_tools", ["crowbar", "pipe_wrench"])
	unlocked_tools.clear()
	if ut is Array:
		for t in ut:
			var tid: String = str(t)
			if TOOL_CATALOG.has(tid) and not unlocked_tools.has(tid):
				unlocked_tools.append(tid)
	if unlocked_tools.is_empty():
		unlocked_tools = ["crowbar", "pipe_wrench"]
	var ts_data = data.get("tool_states", {})
	tool_states = ts_data.duplicate(true) if ts_data is Dictionary else {}
	_ensure_tool_state(equipped_tool_id)
