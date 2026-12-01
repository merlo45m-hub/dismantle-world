class_name ItemCatalog
extends RefCounted

const ITEM_COLORS: Dictionary = {
	# Scrap Tiers (Tier 1-2: Fragile/Soft Metal)
	"scrap_wood": Palette.RUST_WEATHERED_IRON,      # Tier 1 - warm brown
	"scrap_metal": Palette.METAL_MID,                # Tier 1 - neutral steel
	"stone_chunk": Palette.RUST_RAW_CONCRETE,       # Tier 2 - concrete grey
	"rubber_scrap": Palette.DROWNED_WET_ASPHALT,    # Tier 1 - dark rubber
	"brick_fragment": Palette.CRATER_REGOLITH,      # Tier 2 - regolith grey
	"scrap_sand": Palette.DROWNED_WET_ASPHALT,      # Tier 1 - beach sand
	"scrap_rock": Palette.RUST_RAW_CONCRETE,        # Tier 2 - stone/rock
	"scrap_concrete": Palette.RUST_RAW_CONCRETE,    # Tier 3 - reinforced concrete

	# Tool Tiers (Tier 2-4)
	"copper_wire": Palette.RUST_HYDRAULIC_BLUE,      # Tier 2 - hydraulic blue
	"electronic_board": Palette.DROWNED_COPPER,      # Tier 3 - verdigris copper
	"induction_motor": Palette.RUST_HYDRAULIC_BLUE,  # Tier 3 - blue motor
	"scrap_plastic": Palette.CHICAGO_BLUE_ACCENT,   # Tier 1 - coastal blue
	"scrap_resin": Palette.CHICAGO_AUTUMN_GOLD,      # Tier 1 - amber resin
	"scrap_cloth": Palette.DROWNED_BUOY_GREEN,       # Tier 1 - sea green
	"industrial_nails": Palette.METAL_MID,           # Tier 2 - steel nails

	# High-Tier Tech (Tier 4-6)
	"electronic_board": Palette.DROWNED_COPPER,      # Tier 3 - verdigris
	"induction_motor": Palette.RUST_HYDRAULIC_BLUE,  # Tier 3 - motor blue
	"titanium_plate": Palette.TEXT_MUTED,            # Tier 4 - muted silver
	"hydraulic_pump": Palette.INFO,                  # Tier 3 - info blue
	"ceramic_turbine": Palette.CRATER_REACTOR_CYAN,  # Tier 5 - reactor cyan
	"superconductor": Palette.INFO,                  # Tier 5 - superconductor blue
	"fusion_cell": Palette.SECONDARY,                # Tier 6 - secondary cyan
	"alloy_shard": Palette.CRATER_WARNING_VIOLET,    # Tier 6 - warning violet

	# Consumables & Special
	"medkit": Palette.SUCCESS,                       # Healing green
	"overcharge": Palette.PRIMARY,                   # Overcharge orange
	"scrap_grenade": Palette.PRIMARY,                # Explosive orange
	"scrap_tripmine": Palette.WARNING,               # Trap warning
	"overcharge": Palette.PRIMARY,                   # Power-up orange
	"scrap_grenade": Palette.PRIMARY,                # Grenade orange
	"scrap_tripmine": Palette.WARNING,               # Trap warning
	"rubber_scrap": Palette.DROWNED_WET_ASPHALT,     # Tier 1 rubber
	"scrap_cloth": Palette.DROWNED_BUOY_GREEN,       # Tier 1 cloth
	"industrial_nails": Palette.METAL_MID,           # Tier 2 nails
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
	"industrial_nails": "Heavy corrosion-resistant iron fasteners salvaged from timber piers and boardwalks.",
	"stone_chunk": "Dense mineral fragment from crumbling masonry and bedrock.",
	"rubber_scrap": "Flexible insulating polymer salvaged from cables and seals.",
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
	"industrial_nails": "Heavy corrosion-resistant iron fasteners salvaged from timber piers and boardwalks.",
	"brick_fragment": "Crushed masonry shard from collapsed chimneys and walls.",
		"alloy_shard": "Exotic crystalline fragment from advanced reactor shielding.",
		"scrap_sand": "Fine silicate grains salvaged from dunes and coastal erosion zones.",
		"scrap_rock": "Weathered stone fragments from cliffs, mesas, and glacial moraines.",
		"scrap_concrete": "Reinforced aggregate chunks from structural foundations and plateaus."
	}

static func get_color(item_id: String) -> Color:
	return ITEM_COLORS.get(item_id, Palette.TEXT_MUTED)

static func is_rare(item_id: String) -> bool:
	return item_id in RARE_ITEMS

static func get_display_name(item_id: String) -> String:
	return item_id.replace("_", " ").capitalize()

static func get_description(item_id: String) -> String:
	return ITEM_DESCRIPTIONS.get(item_id, "Salvaged material collected from the ruins.")
