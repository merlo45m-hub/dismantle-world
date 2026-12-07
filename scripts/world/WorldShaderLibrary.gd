class_name WorldShaderLibrary
extends RefCounted

const WINDOW_GRID_MODELS: Array[String] = [
	"willis_tower", "trump_tower", "aon_center", "john_hancock",
	"chicago_willis_tower", "chicago_trump_tower", "chicago_aon_center", "chicago_john_hancock",
	"crain_communications", "smurfit_stone", "chicago_marina_city", "chicago_aqua_tower",
	"chicago_tribune_tower", "chicago_water_tower_place",
	"chicago_civic_opera", "chicago_merchandise_mart", "chicago_londonhouse",
	"chicago_crain_communications", "chicago_smurfit_stone",
	"chicago_150_n_riverside", "chicago_legacy_millennium_park",
	"chicago_two_prudential", "chicago_one_prudential"
]

const ART_DECO_MODELS: Array[String] = [
	"carbide_carbon", "chicago_palmolive_building",
	"chicago_wrigley_building", "st_regis", "chicago_st_regis"
]

const COASTAL_PALETTE_MODELS: Array[String] = [
	"santa_monica_pier", "muscle_beach_gym", "palisades_park_bench", "bike_path",
	"will_rogers_beach", "santa_monica_sign", "hotel_casa_del_mar", "looff_hippodrome",
	"venice_skate_park", "third_st_promenade_kiosk", "beach_volleyball_court",
	"lifeguard_tower_modern", "lifeguard_tower_classic"
]

static var _shader_cache: Dictionary = {}
static var _material_cache: Dictionary = {}

static func clear_cache() -> void:
	_shader_cache.clear()
	_material_cache.clear()

static func _get_shader(path: String) -> Shader:
	if _shader_cache.has(path):
		return _shader_cache[path] as Shader
	if not ResourceLoader.exists(path):
		return null
	var sh := load(path) as Shader
	if sh != null:
		_shader_cache[path] = sh
	return sh

static func apply(root_node: Node, model_key: String) -> void:
	if root_node == null:
		return
	var shader_path := ""
	if model_key == "cloud_gate":
		shader_path = "res://assets/shaders/bean_reflective.gdshader"
	elif model_key in WINDOW_GRID_MODELS:
		shader_path = "res://assets/shaders/skyscraper_window_grid.gdshader"
	elif model_key in ART_DECO_MODELS:
		shader_path = "res://assets/shaders/art_deco_crown.gdshader"
	elif model_key in COASTAL_PALETTE_MODELS:
		shader_path = "res://assets/shaders/palette_surface.gdshader"
	else:
		return

	var mat: ShaderMaterial = _material_cache.get(model_key) as ShaderMaterial
	if mat == null:
		var shader := _get_shader(shader_path)
		if shader == null:
			return
		mat = ShaderMaterial.new()
		mat.shader = shader

		if model_key == "cloud_gate":
			var env_map = load("res://assets/textures/chicago_palette.png")
			if env_map:
				mat.set_shader_parameter("environment_map", env_map)
			mat.set_shader_parameter("roughness_override", 0.02)
			mat.set_shader_parameter("metallic_override", 1.0)
			mat.set_shader_parameter("fresnel_power", 5.0)
			mat.set_shader_parameter("reflection_intensity", 1.0)
		elif model_key in WINDOW_GRID_MODELS:
			var palette_tex = load("res://assets/textures/chicago_palette.png")
			if palette_tex:
				mat.set_shader_parameter("palette_texture", palette_tex)
			mat.set_shader_parameter("window_spacing", 1.5)
			mat.set_shader_parameter("window_size", 0.35)
			mat.set_shader_parameter("lit_window_ratio", 0.68)
			mat.set_shader_parameter("emissive_intensity", 2.1)
			mat.set_shader_parameter("lit_window_color", Color(0.98, 0.88, 0.56))
			mat.set_shader_parameter("dark_window_color", Color(0.10, 0.12, 0.16))
			mat.set_shader_parameter("frame_color", Color(0.16, 0.18, 0.22))
			mat.set_shader_parameter("frame_width", 0.02)
			mat.set_shader_parameter("building_height_scale", 1.0)
		elif model_key in ART_DECO_MODELS:
			var palette_tex = load("res://assets/textures/chicago_palette.png")
			if palette_tex:
				mat.set_shader_parameter("palette_texture", palette_tex)
			if model_key == "chicago_wrigley_building":
				mat.set_shader_parameter("warm_stone_color", Color(0.92, 0.89, 0.81, 1.0))
				mat.set_shader_parameter("gold_crown_color", Color(0.89, 0.20, 0.19, 1.0))
				mat.set_shader_parameter("gold_edge_color", Color(0.22, 0.82, 0.38, 1.0))
				mat.set_shader_parameter("crown_start", 16.0)
				mat.set_shader_parameter("crown_step_height", 1.8)
				mat.set_shader_parameter("crown_step_depth", 0.6)
				mat.set_shader_parameter("gold_intensity", 1.8)
				mat.set_shader_parameter("edge_glow_width", 0.08)
				mat.set_shader_parameter("edge_glow_intensity", 2.8)
				mat.set_shader_parameter("pulsation_speed", 0.22)
			elif model_key in ["st_regis", "chicago_st_regis"]:
				mat.set_shader_parameter("warm_stone_color", Color(0.14, 0.17, 0.23, 1.0))
				mat.set_shader_parameter("gold_crown_color", Color(0.16, 0.36, 0.96, 1.0))
				mat.set_shader_parameter("gold_edge_color", Color(0.35, 0.58, 1.0, 1.0))
				mat.set_shader_parameter("crown_start", 22.0)
				mat.set_shader_parameter("crown_step_height", 2.0)
				mat.set_shader_parameter("crown_step_depth", 0.7)
				mat.set_shader_parameter("gold_intensity", 2.0)
				mat.set_shader_parameter("edge_glow_width", 0.09)
				mat.set_shader_parameter("edge_glow_intensity", 3.0)
				mat.set_shader_parameter("pulsation_speed", 0.25)
			else:
				mat.set_shader_parameter("crown_step_height", 2.0)
				mat.set_shader_parameter("crown_step_depth", 0.8)
				mat.set_shader_parameter("gold_intensity", 1.5)
				mat.set_shader_parameter("edge_glow_width", 0.05)
				mat.set_shader_parameter("edge_glow_intensity", 2.5)
				mat.set_shader_parameter("pulsation_speed", 0.3)
		elif model_key in COASTAL_PALETTE_MODELS:
			var palette_tex = load("res://assets/textures/coastal_palette.png")
			if palette_tex:
				mat.set_shader_parameter("palette_texture", palette_tex)
			mat.set_shader_parameter("roughness_override", 0.58)
			mat.set_shader_parameter("metallic_override", 0.08)
		_material_cache[model_key] = mat

	for child in root_node.find_children("*", "MeshInstance3D", true, false):
		var mi = child as MeshInstance3D
		if mi != null:
			mi.material_override = mat
