class_name ItemCatalog
extends RefCounted

const ITEM_COLORS: Dictionary = {
	"scrap_wood": Color(0.68, 0.45, 0.22),
	"scrap_metal": Color(0.62, 0.68, 0.75),
	"stone_chunk": Color(0.50, 0.50, 0.52),
	"copper_wire": Color(0.85, 0.45, 0.18),
	"induction_motor": Color(1.0, 0.82, 0.15),
	"titanium_plate": Color(0.75, 0.85, 0.92),
	"hydraulic_pump": Color(0.20, 0.72, 0.90),
	"ceramic_turbine": Color(1.0, 0.55, 0.10),
	"superconductor": Color(0.55, 0.25, 0.95),
	"fusion_cell": Color(0.0, 0.95, 0.88),
	"medkit": Color(0.22, 0.96, 0.44),
	"overcharge": Color(1.0, 0.78, 0.08),
	"scrap_grenade": Color(1.0, 0.42, 0.18),
	"rubber_scrap": Color(0.28, 0.30, 0.34),
	"electronic_board": Color(0.18, 0.82, 0.42),
	"brick_fragment": Color(0.82, 0.34, 0.24),
	"alloy_shard": Color(0.68, 0.82, 0.98)
}

const RARE_ITEMS: Array[String] = [
	"induction_motor",
	"ceramic_turbine",
	"fusion_cell",
	"overcharge",
	"alloy_shard"
]

static func get_color(item_id: String) -> Color:
	return ITEM_COLORS.get(item_id, Color(0.9, 0.9, 0.9))

static func is_rare(item_id: String) -> bool:
	return item_id in RARE_ITEMS

static func get_display_name(item_id: String) -> String:
	return item_id.replace("_", " ").capitalize()
