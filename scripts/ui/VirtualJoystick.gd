class_name TouchVirtualJoystick
extends Control

signal analog_moved(vector: Vector2)

@export var max_radius: float = 64.0
@export var deadzone: float = 0.12

var _is_touching: bool = false
var _touch_index: int = -1
var _center: Vector2 = Vector2.ZERO
var _current_pos: Vector2 = Vector2.ZERO

func _ready() -> void:
	_center = size * 0.5
	_current_pos = _center

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_center = size * 0.5
		if not _is_touching:
			_current_pos = _center

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and not _is_touching:
			_is_touching = true
			_touch_index = event.index
			_update_joystick(event.position)
			accept_event()
		elif not event.pressed and event.index == _touch_index:
			_reset_joystick()
			accept_event()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		_update_joystick(event.position)
		accept_event()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_is_touching = true
				_touch_index = 0
				_update_joystick(event.position)
				accept_event()
			else:
				_reset_joystick()
				accept_event()
	elif event is InputEventMouseMotion and _is_touching:
		_update_joystick(event.position)
		accept_event()

func _update_joystick(pos: Vector2) -> void:
	var diff = pos - _center
	if diff.length() > max_radius:
		diff = diff.normalized() * max_radius
	_current_pos = _center + diff
	queue_redraw()
	
	var norm: Vector2 = diff / max(max_radius, 0.001)
	var mag: float = norm.length()
	if mag < deadzone:
		analog_moved.emit(Vector2.ZERO)
		return
	var scaled: float = clampf((mag - deadzone) / max(1.0 - deadzone, 0.001), 0.0, 1.0)
	analog_moved.emit(norm.normalized() * scaled)

func _reset_joystick() -> void:
	_is_touching = false
	_touch_index = -1
	_current_pos = _center
	queue_redraw()
	analog_moved.emit(Vector2.ZERO)

func _draw() -> void:
	# Outer boundary circle
	draw_circle(_center, max_radius, Color(Palette.BORDER.r, Palette.BORDER.g, Palette.BORDER.b, 0.45))
	# Inner knob circle
	draw_circle(_current_pos, max_radius * 0.4, Color(Palette.TEXT_MUTED.r, Palette.TEXT_MUTED.g, Palette.TEXT_MUTED.b, 0.65))

func set_touch_opacity(alpha: float) -> void:
	modulate.a = clampf(alpha, 0.25, 1.0)

func set_joystick_scale(scale_val: float) -> void:
	scale = Vector2.ONE * clampf(scale_val, 0.75, 1.35)
