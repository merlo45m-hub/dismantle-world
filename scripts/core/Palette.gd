extends Node

## Dismantle World — Centralized Palette & Design System
## Rule: Color encodes state or hierarchy, never decoration.

# Neutrals (60% of visual weight)
const BG: Color = Color(0.043, 0.051, 0.071, 1.0)              # #0B0D12 - Viewport clear, fog, backdrop
const SURFACE: Color = Color(0.082, 0.098, 0.133, 1.0)         # #151922 - Panels, cards, floors
const SURFACE_RAISED: Color = Color(0.118, 0.137, 0.188, 1.0)  # #1E2330 - Buttons normal, elevated containers
const BORDER: Color = Color(0.165, 0.192, 0.259, 1.0)          # #2A3142 - Outlines, dividers, grid lines
const METAL_MID: Color = Color(0.290, 0.325, 0.408, 1.0)       # #4A5368 - Neutral for all prop/object bodies

# Typography Tokens
const TEXT: Color = Color(0.957, 0.945, 0.918, 1.0)            # #F4F1EA - Primary readable text
const TEXT_MUTED: Color = Color(0.545, 0.576, 0.655, 1.0)      # #8B93A7 - Secondary labels, captions, metadata
const ON_ACCENT_TEXT: Color = Color(0.043, 0.051, 0.071, 1.0)  # #0B0D12 - Dark text on high-luminance tokens

# Semantic State Tokens (Color = State, never decoration)
const PRIMARY: Color = Color(1.0, 0.353, 0.212, 1.0)           # #FF5A36 - Selected / held / active tool / smash
const SECONDARY: Color = Color(0.239, 0.961, 0.769, 1.0)       # #3DF5C4 - Hover / can interact / in-range
const ACCENT: Color = Color(1.0, 0.824, 0.247, 1.0)            # #FFD23F - Fasteners (bolts/screws), hint targets
const INFO: Color = Color(0.184, 0.420, 1.0, 1.0)              # #2F6BFF - Tool, inspect, X-ray, rifle
const SUCCESS: Color = Color(0.239, 0.863, 0.518, 1.0)         # #3DDC84 - Removed / step complete / positive progress
const WARNING: Color = Color(1.0, 0.690, 0.125, 1.0)           # #FFB020 - Fragile / risky action / low stamina
const DANGER: Color = Color(1.0, 0.231, 0.361, 1.0)            # #FF3B5C - Blocked / locked / damage / enemy

# Reusable Outline Materials for state feedback (Unlit, no glow)
static var _outline_materials: Dictionary = {}

static func get_outline_material(state_color: Color, thickness: float = 0.035) -> StandardMaterial3D:
	var key: String = "%s_%.3f" % [state_color.to_html(false), thickness]
	if _outline_materials.has(key):
		return _outline_materials[key]
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = state_color
	mat.cull_mode = BaseMaterial3D.CULL_FRONT
	mat.grow = true
	mat.grow_amount = thickness
	_outline_materials[key] = mat
	return mat

static func make_flat_material(c: Color, roughness: float = 0.75, metallic: float = 0.15, emit: bool = false, emit_energy: float = 0.75) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = roughness
	m.metallic = metallic
	if emit:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = min(emit_energy, 1.0) # Emission capped at <= 1.0
	return m

static func make_box(bg_c: Color, border_c: Color, radius: int = 8, border_w: int = 2) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg_c
	sb.border_color = border_c
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

static func create_dismantle_theme() -> Theme:
	var th = Theme.new()
	
	# Button states
	var btn_normal = make_box(SURFACE_RAISED, BORDER, 8, 2)
	var btn_hover = make_box(SURFACE_RAISED, SECONDARY, 8, 2)
	var btn_pressed = make_box(SURFACE, PRIMARY, 8, 2)
	var btn_disabled = make_box(SURFACE, BORDER, 8, 1)
	
	th.set_stylebox("normal", "Button", btn_normal)
	th.set_stylebox("hover", "Button", btn_hover)
	th.set_stylebox("pressed", "Button", btn_pressed)
	th.set_stylebox("disabled", "Button", btn_disabled)
	th.set_stylebox("focus", "Button", btn_hover)
	
	th.set_color("font_color", "Button", TEXT)
	th.set_color("font_hover_color", "Button", SECONDARY)
	th.set_color("font_pressed_color", "Button", PRIMARY)
	th.set_color("font_disabled_color", "Button", TEXT_MUTED)
	th.set_color("font_focus_color", "Button", TEXT)
	
	# PanelContainer
	var panel_box = make_box(SURFACE, BORDER, 10, 2)
	th.set_stylebox("panel", "PanelContainer", panel_box)
	
	# Label
	th.set_color("font_color", "Label", TEXT)
	
	# ProgressBar
	var bar_bg = make_box(SURFACE_RAISED, BORDER, 4, 1)
	var bar_fill = make_box(SECONDARY, SECONDARY, 4, 0)
	th.set_stylebox("background", "ProgressBar", bar_bg)
	th.set_stylebox("fill", "ProgressBar", bar_fill)
	
	return th
