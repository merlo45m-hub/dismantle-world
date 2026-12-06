class_name WorldPropAnimator
extends Node

enum Mode {
	CRUISE_X,
	WAVE_BOB,
	HOVER_BOB,
	SPIN_Y
}

var mode: int = Mode.WAVE_BOB
var speed: float = 1.0
var amplitude: float = 0.25
var span: float = 20.0
var _phase: float = 0.0
var _base_pos: Vector3 = Vector3.ZERO
var _base_rot: Vector3 = Vector3.ZERO
var _target: Node3D = null

static func attach(target: Node3D, anim_mode: int, anim_speed: float = 1.0, anim_amp: float = 0.25, cruise_span: float = 20.0) -> WorldPropAnimator:
	if target == null:
		return null
	var anim := WorldPropAnimator.new()
	anim.name = "WorldPropAnimator"
	anim.mode = anim_mode
	anim.speed = anim_speed
	anim.amplitude = anim_amp
	anim.span = cruise_span
	anim._target = target
	anim._base_pos = target.position
	anim._base_rot = target.rotation
	anim._phase = fmod(absf(target.position.x * 0.37 + target.position.z * 0.53), TAU)
	target.add_child(anim)
	return anim

func _process(delta: float) -> void:
	if _target == null or not is_instance_valid(_target):
		return
	_phase += delta * speed
	match mode:
		Mode.CRUISE_X:
			var s: float = sin(_phase * 0.16)
			var c: float = cos(_phase * 0.16)
			_target.position.x = _base_pos.x + s * span
			_target.position.y = _base_pos.y + sin(_phase * 1.9) * amplitude
			_target.rotation.y = 0.0 if c >= 0.0 else PI
			_target.rotation.z = sin(_phase * 1.3) * 0.035
		Mode.WAVE_BOB:
			_target.position.y = _base_pos.y + sin(_phase * 1.4) * amplitude
			_target.rotation.z = _base_rot.z + sin(_phase * 1.1) * 0.045
			_target.rotation.x = _base_rot.x + cos(_phase * 0.9) * 0.025
		Mode.HOVER_BOB:
			_target.position.y = _base_pos.y + (sin(_phase * 2.2) * 0.5 + 0.5) * amplitude
			_target.rotation.z = _base_rot.z + sin(_phase * 1.6) * 0.03
		Mode.SPIN_Y:
			_target.rotation.y = fmod(_target.rotation.y + delta * speed, TAU)
