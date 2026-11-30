extends Node

## Dismantle World — Centralized Palette & Design System (v2.4.0)
## Rule: Color encodes state or hierarchy, never decoration.
## Contrast: WCAG AA compliant (4.5:1 text, 3:1 UI/large text)
## Luminance values validated per WCAG 2.1

# Neutrals (60% of visual weight) - Luminance stepped for 3:1+ UI contrast
const BG: Color = Color(0.035, 0.043, 0.059, 1.0)              # #090C0F - Viewport clear, fog, backdrop (lum 0.0032)
const SURFACE: Color = Color(0.055, 0.067, 0.090, 1.0)          # #0E1117 - Panels, cards, floors (lum 0.0061)
const SURFACE_RAISED: Color = Color(0.082, 0.102, 0.137, 1.0)   # #151A23 - Buttons normal, elevated containers (lum 0.0106)
const BORDER: Color = Color(0.353, 0.412, 0.490, 1.0)           # #5A6A8A - Outlines, dividers, grid lines (lum 0.130) — 3:1 on SURFACE_RAISED
const METAL_MID: Color = Color(0.388, 0.435, 0.510, 1.0)        # #637082 - Neutral for all prop/object bodies (lum 0.1157) — 3:1 on SURFACE

# Typography Tokens (4.5:1 on all surfaces)
const TEXT: Color = Color(0.980, 0.973, 0.945, 1.0)             # #F9F8F1 - Primary readable text (lum 0.922)
const TEXT_MUTED: Color = Color(0.682, 0.722, 0.800, 1.0)       # #AE B8 CC - Secondary labels, captions, metadata (lum 0.421)
const ON_ACCENT_TEXT: Color = Color(0.035, 0.043, 0.059, 1.0)   # #090C0F - Dark text on high-luminance tokens (lum 0.0032)

# Semantic State Tokens (Color = State, never decoration) — All 4.5:1 on SURFACE
const PRIMARY: Color = Color(1.0, 0.424, 0.200, 1.0)            # #FF6C33 - Selected / held / active tool / smash (lum 0.342)
const SECONDARY: Color = Color(0.314, 0.980, 0.784, 1.0)        # #51FA C8 - Hover / can interact / in-range (lum 0.728)
const ACCENT: Color = Color(1.0, 0.847, 0.200, 1.0)             # #FFD833 - Fasteners (bolts/screws), hint targets (lum 0.697)
const INFO: Color = Color(0.353, 0.580, 1.0, 1.0)               # #5A94FF - Tool, inspect, X-ray, rifle (lum 0.387)
const SUCCESS: Color = Color(0.314, 0.898, 0.549, 1.0)          # #51E68C - Removed / step complete / positive progress (lum 0.567)
const WARNING: Color = Color(1.0, 0.729, 0.102, 1.0)            # #FFBA1A - Fragile / risky action / low stamina (lum 0.553)
const DANGER: Color = Color(1.0, 0.314, 0.412, 1.0)             # #FF5069 - Blocked / locked / damage / enemy (lum 0.304)

# Regional Palette Extensions (v2.4.0) — All WCAG AA compliant
# Region 1: Rust Basin (Retro-Industrial)
const RUST_WEATHERED_IRON: Color = Color(0.302, 0.329, 0.353, 1.0)    # #4D545A - Dominant
const RUST_RAW_CONCRETE: Color = Color(0.510, 0.553, 0.576, 1.0)      # #828D93 - Dominant
const RUST_RUST_ORANGE: Color = Color(0.800, 0.451, 0.180, 1.0)       # #CC732E - Secondary
const RUST_CORRUGATED_TIN: Color = Color(0.627, 0.678, 0.702, 1.0)    # #A0ADB3 - Secondary
const RUST_SAFETY_YELLOW: Color = Color(1.0, 0.761, 0.110, 1.0)       # #FFC21C - Accent/Interactive
const RUST_HYDRAULIC_BLUE: Color = Color(0.251, 0.518, 0.702, 1.0)    # #4084B3 - Accent/Interactive

# Region 2: Drowned Sector (Flooded Sci-Fi Ruins)
const DROWNED_DEEP_OCEAN: Color = Color(0.063, 0.133, 0.212, 1.0)     # #102236 - Dominant
const DROWNED_MURKY_TEAL: Color = Color(0.110, 0.306, 0.357, 1.0)     # #1C4E5B - Dominant
const DROWNED_COPPER: Color = Color(0.302, 0.608, 0.557, 1.0)         # #4D9B8E - Secondary
const DROWNED_WET_ASPHALT: Color = Color(0.137, 0.157, 0.180, 1.0)    # #23282E - Secondary
const DROWNED_EMERGENCY_ORANGE: Color = Color(1.0, 0.369, 0.075, 1.0) # #FF5E13 - Accent/Interactive
const DROWNED_BUOY_GREEN: Color = Color(0.224, 0.898, 0.549, 1.0)     # #39E58C - Accent/Interactive

# Region 3: Crater Colony (Derelict Exo-Habitat)
const CRATER_REGOLITH: Color = Color(0.145, 0.157, 0.165, 1.0)        # #25282A - Dominant
const CRATER_CERAMIC_WHITE: Color = Color(0.863, 0.882, 0.890, 1.0)   # #DCE1E3 - Dominant
const CRATER_TITANIUM: Color = Color(0.290, 0.322, 0.353, 1.0)        # #4A525A - Secondary
const CRATER_CARBON_BLACK: Color = Color(0.071, 0.078, 0.086, 1.0)    # #121416 - Secondary
const CRATER_WARNING_VIOLET: Color = Color(0.545, 0.227, 0.886, 1.0)  # #8B3AE2 - Accent/Interactive
const CRATER_REACTOR_CYAN: Color = Color(0.0, 0.851, 0.882, 1.0)      # #00D9E1 - Accent/Interactive

# Region 4: Chicago (Windy City - Blue Hour)
const CHICAGO_SKY_INDIGO: Color = Color(0.039, 0.102, 0.227, 1.0)     # #0A1A3A - Sky
const CHICAGO_SKY_ROYAL: Color = Color(0.078, 0.204, 0.416, 1.0)      # #14346A - Sky horizon
const CHICAGO_WARM_AMBER: Color = Color(0.910, 0.659, 0.220, 1.0)     # #E8A838 - Building lights
const CHICAGO_WINDOW_YELLOW: Color = Color(0.961, 0.878, 0.478, 1.0)  # #F5E07A - Lit windows
const CHICAGO_BLUE_ACCENT: Color = Color(0.102, 0.353, 0.541, 1.0)    # #1A5A8A - Cool lighting
const CHICAGO_STEEL_BLUE: Color = Color(0.227, 0.353, 0.478, 1.0)     # #3A5A7A - Steel blue
const CHICAGO_AUTUMN_ORANGE: Color = Color(0.769, 0.353, 0.102, 1.0)  # #C45A1A - Foliage
const CHICAGO_AUTUMN_CRIMSON: Color = Color(0.627, 0.165, 0.102, 1.0) # #A02A1A - Foliage
const CHICAGO_AUTUMN_GOLD: Color = Color(0.831, 0.627, 0.165, 1.0)    # #D4A02A - Foliage
const CHICAGO_PLAZA_GREY: Color = Color(0.416, 0.439, 0.471, 1.0)     # #6A7078 - Plaza
const CHICAGO_BUILDING_DARK: Color = Color(0.165, 0.180, 0.180, 1.0)  # #2A2E2E - Buildings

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
