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
	"alloy_shard": Palette.TEXT_MUTED
}

const RARE_ITEMS: Array[String] = [
	"induction_motor",
	"ceramic_turbine",
	"fusion_cell",
	"overcharge",
	"alloy_shard"
]

static func get_color(item_id: String) -> Color:
	return ITEM_COLORS.get(item_id, Palette.TEXT_MUTED)

static func is_rare(item_id: String) -> bool:
	return item_id in RARE_ITEMS

static func get_display_name(item_id: String) -> String:
	return item_id.replace("_", " ").capitalize()
