class_name HardnessData
extends RefCounted

enum Tier {
	FRAGILE = 1,
	SOFT_METAL = 2,
	HEAVY_WOOD = 3,
	STRUCTURAL_STEEL = 4,
	REINFORCED = 5,
	EXOTIC = 6
}

enum DamageType {
	BLUNT,
	CUTTING,
	HEAVY
}

static func get_tier_name(tier: int) -> String:
	match tier:
		Tier.FRAGILE: return "Fragile"
		Tier.SOFT_METAL: return "Soft Metal"
		Tier.HEAVY_WOOD: return "Heavy Wood / Stone"
		Tier.STRUCTURAL_STEEL: return "Structural Steel"
		Tier.REINFORCED: return "Reinforced Composite"
		Tier.EXOTIC: return "Exotic Alloy"
		_: return "Unknown"

static func get_tool_name(tier: int) -> String:
	match tier:
		Tier.FRAGILE: return "Crude Crowbar"
		Tier.SOFT_METAL: return "Iron Crowbar"
		Tier.HEAVY_WOOD: return "Reinforced Sledge"
		Tier.STRUCTURAL_STEEL: return "Pneumatic Cutter"
		Tier.REINFORCED: return "Plasma Torch"
		Tier.EXOTIC: return "Thermal Lance"
		_: return "Improvised Tool"
