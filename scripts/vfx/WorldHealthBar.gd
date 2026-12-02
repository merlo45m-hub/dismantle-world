class_name WorldHealthBar
extends Node3D

var _fill: MeshInstance3D = null
var _width: float = 1.2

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
	var bg_q = QuadMesh.new()
	bg_q.size = Vector2(_width + 0.08, 0.20)
	var bg_m = StandardMaterial3D.new()
	bg_m.albedo_color = Color(Palette.BG.r, Palette.BG.g, Palette.BG.b, 0.92)
	bg_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bg_m.no_depth_test = true
	bg_q.material = bg_m
	bg.mesh = bg_q
	bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bg.visibility_range_end = 45.0
	add_child(bg)
	
	_fill = MeshInstance3D.new()
	var f_q = QuadMesh.new()
	f_q.size = Vector2(_width, 0.13)
	var f_m = StandardMaterial3D.new()
	f_m.albedo_color = bar_color
	f_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	f_m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	f_m.no_depth_test = true
	f_q.material = f_m
	_fill.mesh = f_q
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
	if _fill != null and _fill.mesh is QuadMesh:
		var mat = (_fill.mesh as QuadMesh).material as StandardMaterial3D
		if mat != null:
			mat.albedo_color = c
