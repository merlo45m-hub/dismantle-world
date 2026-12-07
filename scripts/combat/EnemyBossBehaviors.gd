class_name EnemyBossBehaviors
extends RefCounted

static var _ring_mesh_cache: TorusMesh = null
static var _ring_mat_cache: Dictionary = {}

static func _get_ring_mesh() -> TorusMesh:
	if _ring_mesh_cache == null:
		_ring_mesh_cache = TorusMesh.new()
		_ring_mesh_cache.inner_radius = 0.90
		_ring_mesh_cache.outer_radius = 1.0
		_ring_mesh_cache.rings = 20
		_ring_mesh_cache.ring_segments = 6
	return _ring_mesh_cache

static func _get_ring_mat(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html(true)
	if _ring_mat_cache.has(key):
		return _ring_mat_cache[key] as StandardMaterial3D
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.35
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat_cache[key] = mat
	return mat

static func clear_caches() -> void:
	_ring_mesh_cache = null
	_ring_mat_cache.clear()

static func _spawn_telegraph_ring(parent_node: Node, pos: Vector3, radius: float, color: Color, duration: float = 0.55) -> void:
	if parent_node == null or not parent_node.is_inside_tree():
		return
	var ring := MeshInstance3D.new()
	ring.mesh = _get_ring_mesh()
	ring.material_override = _get_ring_mat(color)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = Vector3(pos.x, 0.12, pos.z)
	ring.scale = Vector3(radius * 0.25, 1.0, radius * 0.25)
	parent_node.add_child(ring)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector3(radius, 1.0, radius), duration)
	tw.tween_callback(ring.queue_free)

static func get_boss_archetype(boss: Node3D) -> String:
	var ename := str(boss.get("enemy_name")).to_lower()
	if "drydock" in ename or "pier" in ename or "coastal" in ename:
		return "santa_monica"
	if "bean" in ename or "skyway" in ename or "loop" in ename:
		return "chicago"
	if "reactor" in ename or "colony" in ename:
		return "crater"
	return "rust_basin"

static func _apply_boss_hit(boss: Node3D, player_ref: Node3D, max_dist: float, dmg: float, push_strength: float = 6.5) -> void:
	if player_ref == null or not player_ref.has_method("take_damage"):
		return
	if boss.global_position.distance_to(player_ref.global_position) > max_dist:
		return
	var push: Vector3 = player_ref.global_position - boss.global_position
	push.y = 0.0
	var kb: Vector3 = (push.normalized() if push.length_squared() > 0.001 else Vector3.FORWARD) * push_strength
	player_ref.take_damage(dmg, kb)

static func trigger_phase2_special(boss: Node3D, player_ref: Node3D) -> String:
	var parent_node := boss.get_parent()
	if parent_node == null:
		return "none"
	var arch := get_boss_archetype(boss)
	var audio = boss.get_node_or_null("/root/AudioManager")
	match arch:
		"santa_monica":
			_spawn_telegraph_ring(parent_node, boss.global_position, 6.5, Palette.SECONDARY, 0.5)
			for ang in [-0.6, 0.0, 0.6]:
				var burst_pos := boss.global_position + Vector3(sin(ang) * 3.0, 0.7, cos(ang) * 3.0)
				DebrisBurst.spawn(parent_node, burst_pos, Palette.SECONDARY, 8, 6.2, 0.5)
			FloatingText.spawn(parent_node, boss.global_position + Vector3(0, 3.0, 0), "TIDAL SURGE!", Palette.SECONDARY, 40)
			if audio != null:
				audio.play_cue("laser")
			_apply_boss_hit(boss, player_ref, 6.5, 12.0, 6.5)
			return "tidal_surge"
		"chicago":
			_spawn_telegraph_ring(parent_node, boss.global_position, 7.0, Palette.ACCENT, 0.5)
			DebrisBurst.spawn(parent_node, boss.global_position + Vector3(0, 1.0, 0), Palette.ACCENT, 16, 7.0, 0.6)
			FloatingText.spawn(parent_node, boss.global_position + Vector3(0, 3.1, 0), "WIND-SHEAR VORTEX!", Palette.ACCENT, 40)
			if audio != null:
				audio.play_cue("boss_enrage")
			_apply_boss_hit(boss, player_ref, 7.0, 14.0, 7.5)
			return "wind_shear_vortex"
		"crater":
			_spawn_telegraph_ring(parent_node, boss.global_position, 7.0, Palette.INFO, 0.5)
			DebrisBurst.spawn(parent_node, boss.global_position + Vector3(0, 0.9, 0), Palette.INFO, 14, 6.5, 0.55)
			FloatingText.spawn(parent_node, boss.global_position + Vector3(0, 3.0, 0), "ION NOVA!", Palette.INFO, 40)
			if audio != null:
				audio.play_cue("laser")
			_apply_boss_hit(boss, player_ref, 7.0, 14.0, 7.0)
			return "ion_nova"

	var ztype: String = str(boss.get("zombie_type"))
	var ranged_flag: bool = bool(boss.get("is_ranged"))
	if ranged_flag or "tech" in ztype or "harbor" in ztype:
		_spawn_telegraph_ring(parent_node, boss.global_position, 7.5, Palette.WARNING, 0.45)
		for ang in [-0.45, 0.0, 0.45]:
			var burst_pos := boss.global_position + Vector3(sin(ang) * 2.5, 0.8, cos(ang) * 2.5)
			DebrisBurst.spawn(parent_node, burst_pos, Palette.WARNING, 8, 6.0, 0.45)
		FloatingText.spawn(parent_node, boss.global_position + Vector3(0, 3.0, 0), "BARRAGE!", Palette.WARNING, 38)
		if audio != null:
			audio.play_cue("laser")
		_apply_boss_hit(boss, player_ref, 7.5, 10.0, 5.5)
		return "barrage"

	var minion = boss.get_script().new()
	minion.enemy_name = "Boss Minion"
	minion.max_health = maxf(45.0, float(boss.get("max_health")) * 0.22)
	minion.move_speed = float(boss.get("move_speed")) * 1.15
	minion.attack_damage = maxf(10.0, float(boss.get("attack_damage")) * 0.65)
	minion.hardness_tier = maxi(1, int(boss.get("hardness_tier")) - 1)
	minion.is_boss = false
	minion.scale = Vector3(0.85, 0.85, 0.85)
	var spawn_pos := boss.global_position + Vector3(2.4, 0.0, 1.4)
	if parent_node.get("arena_bounds") is Rect2:
		var ab: Rect2 = parent_node.get("arena_bounds")
		spawn_pos.x = clampf(spawn_pos.x, ab.position.x + 1.0, ab.end.x - 1.0)
		spawn_pos.z = clampf(spawn_pos.z, ab.position.y + 1.0, ab.end.y - 1.0)
	minion.position = spawn_pos
	parent_node.add_child(minion)
	if audio != null:
		audio.play_cue("boss_summon")
	FloatingText.spawn(parent_node, boss.global_position + Vector3(0, 3.0, 0), "MINION SUMMONED!", Palette.WARNING, 36)
	return "minion_summon"

static func trigger_phase3_pulse(boss: Node3D, player_ref: Node3D) -> String:
	var parent_node := boss.get_parent()
	if parent_node == null:
		return "none"
	var arch := get_boss_archetype(boss)
	var audio_p3 = boss.get_node_or_null("/root/AudioManager")
	if audio_p3 != null:
		audio_p3.play_cue("boss_enrage")
	match arch:
		"santa_monica":
			_spawn_telegraph_ring(parent_node, boss.global_position, 7.5, Palette.SECONDARY, 0.6)
			FloatingText.spawn(parent_node, boss.global_position + Vector3(0, 3.2, 0), "ABYSSAL BARRAGE!", Palette.SECONDARY, 44)
			DebrisBurst.spawn(parent_node, boss.global_position + Vector3(0, 0.6, 0), Palette.SECONDARY, 20, 7.0, 0.7)
			_apply_boss_hit(boss, player_ref, 7.5, 18.0, 8.0)
			return "abyssal_barrage"
		"chicago":
			_spawn_telegraph_ring(parent_node, boss.global_position, 7.5, Palette.ACCENT, 0.6)
			FloatingText.spawn(parent_node, boss.global_position + Vector3(0, 3.2, 0), "SKYLINE STRIKE!", Palette.ACCENT, 44)
			DebrisBurst.spawn(parent_node, boss.global_position + Vector3(0, 0.8, 0), Palette.ACCENT, 22, 7.5, 0.75)
			_apply_boss_hit(boss, player_ref, 7.5, 22.0, 8.5)
			return "skyline_strike"
		"crater":
			_spawn_telegraph_ring(parent_node, boss.global_position, 8.0, Palette.INFO, 0.6)
			FloatingText.spawn(parent_node, boss.global_position + Vector3(0, 3.2, 0), "REACTOR MELTDOWN!", Palette.INFO, 44)
			DebrisBurst.spawn(parent_node, boss.global_position + Vector3(0, 0.8, 0), Palette.INFO, 22, 7.5, 0.75)
			_apply_boss_hit(boss, player_ref, 8.0, 20.0, 8.5)
			return "reactor_meltdown"

	_spawn_telegraph_ring(parent_node, boss.global_position, 5.5, Palette.DANGER, 0.55)
	FloatingText.spawn(parent_node, boss.global_position + Vector3(0, 3.2, 0), "OVERDRIVE PULSE!", Palette.DANGER, 44)
	DebrisBurst.spawn(parent_node, boss.global_position + Vector3(0, 0.6, 0), Palette.DANGER, 18, 6.5, 0.65)
	_apply_boss_hit(boss, player_ref, 5.5, 18.0, 7.5)
	return "overdrive_pulse"
