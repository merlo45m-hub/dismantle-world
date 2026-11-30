class_name ItemCatalog
extends RefCounted

const ITEM_COLORS: Dictionary = {
	"scrap_wood": Palette.BORDER,
	"scrap_metal": Palette.METAL_MID,
	"stone_chunk": Palette.SURFACE_RAISED,
	"copper_wire": Palette.WARNING,
	"induction_motor": Palette.ACCENT,
	"titanium_plate": Palette.TEXT_MUTED,
	"hydraulic_pump": Palette.INFO,
	"ceramic_turbine": Palette.ACCENT,
	"superconductor": Palette.INFO,
	"fusion_cell": Palette.SECONDARY,
	"medkit": Palette.SUCCESS,
	"overcharge": Palette.PRIMARY,
	"scrap_grenade": Palette.PRIMARY,
	"scrap_tripmine": Palette.WARNING,
	"rubber_scrap": Palette.SURFACE,
	"electronic_board": Palette.SECONDARY,
	"brick_fragment": Palette.BORDER,
	"alloy_shard": Palette.TEXT_MUTED,
	"scrap_plastic": Palette.INFO,
	"scrap_resin": Palette.ACCENT,
	"scrap_cloth": Palette.SECONDARY,
	"industrial_nails": Palette.METAL_MID
}

const RARE_ITEMS: Array[String] = [
	"induction_motor",
	"titanium_plate",
	"superconductor",
	"ceramic_turbine",
	"fusion_cell",
	"overcharge",
	"medkit",
	"alloy_shard"
]

const ITEM_DESCRIPTIONS: Dictionary = {
	"scrap_metal": "Basic structural salvage recovered from wreckage and machinery.",
	"scrap_wood": "Weathered timber framing salvaged for fuel and reinforcement.",
	"rubber_scrap": "Flexible insulating polymer salvaged from cables and seals.",
	"copper_wire": "High-conductivity wiring extracted from electrical conduits.",
	"electronic_board": "Complex solid-state circuitry salvaged from computing bays.",
	"induction_motor": "Heavy magnetic core required for advanced mechanical tools.",
	"titanium_plate": "High-density heat-treated armor plate for harsh environments.",
	"superconductor": "Cryo-aligned alloy for zero-resistance energy conduit systems.",
	"fusion_cell": "Dense plasma fuel capsule powering orbital extraction ships.",
	"medkit": "Sterile nano-gel dressing restoring 45 vital health.",
	"overcharge": "Volatile energy cell supercharging player speed and attack speed.",
	"scrap_grenade": "High-yield shaped charge breaching dense obstacles and groups.",
	"scrap_tripmine": "Proximity-fused defensive ordnance dealing 180 blast damage.",
	"scrap_plastic": "Lightweight composite polymer salvaged from coastal gear and containers.",
	"scrap_resin": "Hardened aerodynamic synthetic resin salvaged from surfboards and high-speed hulls.",
	"scrap_cloth": "Durable weather-resistant woven fabric salvaged from coastal awnings and beach umbrellas.",
	"industrial_nails": "Heavy corrosion-resistant iron fasteners salvaged from timber piers and boardwalks."
}

static func get_color(item_id: String) -> Color:
	return ITEM_COLORS.get(item_id, Palette.TEXT_MUTED)

static func is_rare(item_id: String) -> bool:
	return item_id in RARE_ITEMS

static func get_display_name(item_id: String) -> String:
	return item_id.replace("_", " ").capitalize()

static func get_description(item_id: String) -> String:
	return ITEM_DESCRIPTIONS.get(item_id, "Salvaged material collected from the ruins.")
