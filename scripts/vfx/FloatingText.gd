class_name FloatingText
extends Label3D

static var _pool: Array[FloatingText] = []

var _age: float = 0.0
var _duration: float = 0.85
var _rise_speed: float = 1.6

static func clear_pool() -> void:
	for ft in _pool:
		if is_instance_valid(ft):
			ft.queue_free()
	_pool.clear()

static func spawn(parent: Node, world_pos: Vector3, msg: String, color: Color = Color.WHITE, size: int = 38) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var ft: FloatingText = null
	for i in range(_pool.size() - 1, -1, -1):
		var cand: FloatingText = _pool[i]
		if not is_instance_valid(cand):
			_pool.remove_at(i)
		elif not cand.visible:
			ft = cand
			break
	if ft == null:
		ft = FloatingText.new()
		ft.outline_size = 10
		ft.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		ft.no_depth_test = true
		ft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ft.visibility_range_end = 45.0
		if _pool.size() < 12:
			_pool.append(ft)
		parent.add_child(ft)
	else:
		if ft.get_parent() != parent:
			ft.reparent(parent)
	ft._age = 0.0
	ft.text = msg
	ft.modulate = color
	ft.font_size = size
	ft.visible = true
	ft.set_process(true)
	ft.global_position = world_pos + Vector3(randf_range(-0.25, 0.25), 0.0, randf_range(-0.25, 0.25))

func _process(delta: float) -> void:
	_age += delta
	if _age >= _duration:
		if self in _pool:
			visible = false
			set_process(false)
		else:
			queue_free()
		return
	position.y += _rise_speed * delta
	modulate.a = 1.0 - (_age / _duration)
