class_name FloatingText
extends Label3D

var _age: float = 0.0
var _duration: float = 0.85
var _rise_speed: float = 1.6

static func spawn(parent: Node, world_pos: Vector3, msg: String, color: Color = Color.WHITE, size: int = 38) -> void:
	if parent == null:
		return
	var ft = FloatingText.new()
	ft.text = msg
	ft.modulate = color
	ft.font_size = size
	ft.outline_size = 10
	ft.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	ft.no_depth_test = true
	parent.add_child(ft)
	ft.global_position = world_pos + Vector3(randf_range(-0.25, 0.25), 0.0, randf_range(-0.25, 0.25))

func _process(delta: float) -> void:
	_age += delta
	if _age >= _duration:
		queue_free()
		return
	position.y += _rise_speed * delta
	modulate.a = 1.0 - (_age / _duration)
