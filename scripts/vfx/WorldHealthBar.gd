class_name WorldHealthBar
extends Node3D

static var _bg_mesh_cache: Dictionary = {}
static var _fill_quad_cache: Dictionary = {}
static var _fill_mat_cache: Dictionary = {}
static var _bg_mat_cache: StandardMaterial3D = null

var _fill: MeshInstance3D = null
var _width: float = 1.2

static func _get_bg_mesh(width: float) -> QuadMesh:
	var key: int = int(round(width * 100.0))
	if _bg_mesh_cache.has(key):
		return _bg_mesh_cache[key] as QuadMesh
	if _bg_mat_cache == null:
		_bg_mat_cache = StandardMaterial3D.new()
		_bg_mat_cache.albedo_color = Color(Palette.BG.r, Palette.BG.g, Palette.BG.b, 0.92)
		_bg_mat_cache.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_bg_mat_cache.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_bg_mat_cache.no_depth_test = true
	var bg_q := QuadMesh.new()
	bg_q.size = Vector2(width + 0.08, 0.20)
	bg_q.material = _bg_mat_cache
	_bg_mesh_cache[key] = bg_q
	return bg_q

static func _get_fill_quad(width: float) -> QuadMesh:
	var key: int = int(round(width * 100.0))
	if _fill_quad_cache.has(key):
		return _fill_quad_cache[key] as QuadMesh
	var f_q := QuadMesh.new()
	f_q.size = Vector2(width, 0.13)
	_fill_quad_cache[key] = f_q
	return f_q

static func _get_fill_mat(c: Color) -> StandardMaterial3D:
	var key: String = c.to_html(true)
	if _fill_mat_cache.has(key):
		return _fill_mat_cache[key] as StandardMaterial3D
	var f_m := StandardMaterial3D.new()
	f_m.albedo_color = c
	f_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	f_m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	f_m.no_depth_test = true
	_fill_mat_cache[key] = f_m
	return f_m

static func clear_caches() -> void:
	_bg_mesh_cache.clear()
	_fill_quad_cache.clear()
	_fill_mat_cache.clear()
	_bg_mat_cache = null

static func attach(parent: Node3D, y_offset: float = 2.0, bar_color: Color = Palette.SECONDARY, width: float = 1.2) -> WorldHealthBar:
	if parent == null:
		return null
	var bar = WorldHealthBar.new()
	bar._width = width
	bar.position = Vector3(0, y_offset, 0)
	bar.visible = false
	parent.add_child(bar)
	bar._build(bar_color)
	return bar

func _build(bar_color: Color) -> void:
	var bg = MeshInstance3D.new()
	bg.mesh = _get_bg_mesh(_width)
	bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bg.visibility_range_end = 45.0
	add_child(bg)
	
	_fill = MeshInstance3D.new()
	_fill.mesh = _get_fill_quad(_width)
	_fill.material_override = _get_fill_mat(bar_color)
	_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fill.visibility_range_end = 45.0
	_fill.position = Vector3(0, 0, 0.02)
	add_child(_fill)

func set_ratio(ratio: float) -> void:
	var r = clamp(ratio, 0.0, 1.0)
	visible = r < 0.999 and r > 0.0
	if _fill != null:
		_fill.scale.x = max(0.01, r)

func set_color(c: Color) -> void:
	if _fill != null:
		_fill.material_override = _get_fill_mat(c)
