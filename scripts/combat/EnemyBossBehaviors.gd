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

static func get_boss_phase(hp: float, max_hp: float) -> int:
	if max_hp <= 0.0:
		return 1
	var clamped_hp: float = maxf(0.0, hp)
	if clamped_hp * 4.0 <= max_hp:
		return 3
	if clamped_hp * 2.0 <= max_hp:
		return 2
	return 1

static func _spawn_telegraph_ring(parent_node: Node, pos: Vector3, radius: float, color: Color, duration: float = 0.55) -> MeshInstance3D:
	if parent_node == null or not parent_node.is_inside_tree():
		return null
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
	return ring

static func _schedule_delayed_strike(boss: Node3D, parent_node: Node, center_pos: Vector3, radius: float, color: Color, delay: float, on_detonate: Callable) -> void:
	if parent_node == null or not parent_node.is_inside_tree():
		return
	var ring := MeshInstance3D.new()
	ring.mesh = _get_ring_mesh()
	ring.material_override = _get_ring_mat(color)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = Vector3(center_pos.x, 0.12, center_pos.z)
	ring.scale = Vector3(radius * 0.22, 1.0, radius * 0.22)
	parent_node.add_child(ring)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector3(radius, 1.0, radius), delay)
	tw.tween_callback(func():
		if is_instance_valid(ring):
			ring.queue_free()
		if is_instance_valid(boss) and boss.is_inside_tree() and float(boss.get("current_health")) > 0.0:
			on_detonate.call()
	)

static func get_boss_archetype(boss: Node3D) -> String:
	var ename := str(boss.get("enemy_name")).to_lower()
	if "drydock" in ename or "pier" in ename or "coastal" in ename:
		return "santa_monica"
	if "skyway" in ename or "loop" in ename:
		return "chicago_skyway"
	if "bean" in ename:
		return "chicago_bean"
	if "reactor" in ename or "colony" in ename:
		return "crater"
	return "rust_basin"

static func _apply_area_hit(center_pos: Vector3, player_ref: Node3D, max_dist: float, dmg: float, push_strength: float = 6.5, pull_inward: bool = false) -> void:
	if player_ref == null or not is_instance_valid(player_ref) or not player_ref.has_method("take_damage"):
		return
	var delta_vec: Vector3 = player_ref.global_position - center_pos
	delta_vec.y = 0.0
	if delta_vec.length() > max_dist:
		return
	var dir: Vector3 = delta_vec.normalized() if delta_vec.length_squared() > 0.001 else Vector3.FORWARD
	if pull_inward:
		dir = -dir
	player_ref.take_damage(dmg, dir * push_strength)

static func _spawn_radial_bolts(parent_node: Node, origin: Vector3, aim_dir: Vector3, count: int, spread_rad: float, dmg: float, speed: float, color: Color) -> void:
	if parent_node == null or not parent_node.is_inside_tree() or count <= 0:
		return
	var base := Vector3(aim_dir.x, 0.0, aim_dir.z)
	base = base.normalized() if base.length_squared() > 0.001 else Vector3.FORWARD
	var base_ang: float = atan2(base.x, base.z)
	for i in range(count):
		var frac: float = 0.0 if count == 1 else (float(i) / float(count - 1) - 0.5)
		var ang: float = base_ang + frac * spread_rad
		EnemyBolt.spawn(parent_node, origin, Vector3(sin(ang), 0.0, cos(ang)), dmg, speed, color)

static func _spawn_boss_minion(boss: Node3D, parent_node: Node) -> Node3D:
	var spawn_pos := boss.global_position + Vector3(2.4, 0.0, 1.4)
	if parent_node.get("arena_bounds") is Rect2:
		var ab: Rect2 = parent_node.get("arena_bounds")
		if ab.size.x > 0.0 and ab.size.y > 0.0:
			spawn_pos.x = clampf(spawn_pos.x, ab.position.x + 1.0, ab.end.x - 1.0)
			spawn_pos.z = clampf(spawn_pos.z, ab.position.y + 1.0, ab.end.y - 1.0)
	var m_hp: float = maxf(45.0, float(boss.get("max_health")) * 0.22)
	var m_spd: float = float(boss.get("move_speed")) * 1.15
	var m_dmg: float = maxf(10.0, float(boss.get("attack_damage")) * 0.65)
	var m_tier: int = maxi(1, int(boss.get("hardness_tier")) - 1)
	if parent_node.has_method("add_enemy"):
		var minion = parent_node.add_enemy("Boss Minion", spawn_pos, m_hp, m_spd, m_dmg, Palette.WARNING, "scrap_metal", 2)
		if minion != null:
			minion.hardness_tier = m_tier
			minion.scale = Vector3(0.85, 0.85, 0.85)
		return minion

	var minion = boss.get_script().new()
	minion.name = "Boss_Minion"
	minion.enemy_name = "Boss Minion"
	minion.max_health = m_hp
	minion.move_speed = m_spd
	minion.attack_damage = m_dmg
	minion.hardness_tier = m_tier
	minion.is_boss = false
	minion.scale = Vector3(0.85, 0.85, 0.85)
	minion.position = spawn_pos

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.35
	col.shape = cap
	col.position = Vector3(0, 0.68, 0)
	minion.add_child(col)

	var body := MeshInstance3D.new()
	body.name = "MeshInstance3D"
	var hull := BoxMesh.new()
	hull.size = Vector3(0.8, 0.8, 0.8)
	body.mesh = hull
	body.position = Vector3(0, 0.8, 0)
	minion.add_child(body)

	parent_node.add_child(minion)
	return minion

static func trigger_phase2_special(boss: Node3D, player_ref: Node3D) -> String:
	var parent_node := boss.get_parent()
	if parent_node == null:
		return "none"
	var arch := get_boss_archetype(boss)
	var audio = boss.get_node_or_null("/root/AudioManager")
	var origin: Vector3 = boss.global_position
	var aim: Vector3 = (player_ref.global_position - origin) if (player_ref != null and is_instance_valid(player_ref)) else Vector3.FORWARD
	match arch:
		"santa_monica":
			FloatingText.spawn(parent_node, origin + Vector3(0, 3.0, 0), "TIDAL SURGE!", Palette.SECONDARY, 40)
			if audio != null:
				audio.play_cue("laser")
			_schedule_delayed_strike(boss, parent_node, origin, 6.5, Palette.SECONDARY, 0.55, func():
				var cur_aim: Vector3 = (player_ref.global_position - origin) if (player_ref != null and is_instance_valid(player_ref)) else aim
				for ang in [-0.6, 0.0, 0.6]:
					DebrisBurst.spawn(parent_node, origin + Vector3(sin(ang) * 3.0, 0.7, cos(ang) * 3.0), Palette.SECONDARY, 6, 6.0, 0.45)
				_spawn_radial_bolts(parent_node, origin, cur_aim, 3, 0.9, 11.0, 12.0, Palette.SECONDARY)
				_apply_area_hit(origin, player_ref, 6.5, 12.0, 6.5)
			)
			return "tidal_surge"
		"chicago_bean":
			FloatingText.spawn(parent_node, origin + Vector3(0, 3.1, 0), "WIND-SHEAR VORTEX!", Palette.ACCENT, 40)
			if audio != null:
				audio.play_cue("boss_enrage")
			_schedule_delayed_strike(boss, parent_node, origin, 7.0, Palette.ACCENT, 0.55, func():
				DebrisBurst.spawn(parent_node, origin + Vector3(0, 1.0, 0), Palette.ACCENT, 14, 6.8, 0.55)
				_apply_area_hit(origin, player_ref, 7.0, 14.0, 7.5, true)
			)
			return "wind_shear_vortex"
		"chicago_skyway":
			FloatingText.spawn(parent_node, origin + Vector3(0, 3.1, 0), "SKYWAY BARRAGE!", Palette.WARNING, 40)
			if audio != null:
				audio.play_cue("laser")
			_schedule_delayed_strike(boss, parent_node, origin, 5.2, Palette.WARNING, 0.45, func():
				var cur_aim: Vector3 = (player_ref.global_position - origin) if (player_ref != null and is_instance_valid(player_ref)) else aim
				_spawn_radial_bolts(parent_node, origin, cur_aim, 3, 0.42, 13.0, 14.0, Palette.WARNING)
				DebrisBurst.spawn(parent_node, origin + Vector3(0, 1.0, 0), Palette.WARNING, 10, 5.5, 0.45)
			)
			return "skyway_barrage"
		"crater":
			FloatingText.spawn(parent_node, origin + Vector3(0, 3.0, 0), "ION NOVA!", Palette.INFO, 40)
			if audio != null:
				audio.play_cue("laser")
			_schedule_delayed_strike(boss, parent_node, origin, 7.0, Palette.INFO, 0.55, func():
				DebrisBurst.spawn(parent_node, origin + Vector3(0, 0.9, 0), Palette.INFO, 14, 6.5, 0.55)
				_apply_area_hit(origin, player_ref, 7.0, 14.0, 7.0)
			)
			return "ion_nova"

	_spawn_boss_minion(boss, parent_node)
	if audio != null:
		audio.play_cue("boss_summon")
	FloatingText.spawn(parent_node, origin + Vector3(0, 3.0, 0), "MINION SUMMONED!", Palette.WARNING, 36)
	_schedule_delayed_strike(boss, parent_node, origin, 4.5, Palette.WARNING, 0.55, func():
		DebrisBurst.spawn(parent_node, origin + Vector3(0, 0.5, 0), Palette.WARNING, 10, 5.0, 0.5)
		_apply_area_hit(origin, player_ref, 4.5, 12.0, 6.0)
	)
	return "minion_summon"

static func trigger_phase3_pulse(boss: Node3D, player_ref: Node3D) -> String:
	var parent_node := boss.get_parent()
	if parent_node == null:
		return "none"
	var arch := get_boss_archetype(boss)
	var audio_p3 = boss.get_node_or_null("/root/AudioManager")
	if audio_p3 != null:
		audio_p3.play_cue("boss_enrage")
	var origin: Vector3 = boss.global_position
	var aim: Vector3 = (player_ref.global_position - origin) if (player_ref != null and is_instance_valid(player_ref)) else Vector3.FORWARD
	match arch:
		"santa_monica":
			FloatingText.spawn(parent_node, origin + Vector3(0, 3.2, 0), "ABYSSAL BARRAGE!", Palette.SECONDARY, 44)
			_schedule_delayed_strike(boss, parent_node, origin, 7.5, Palette.SECONDARY, 0.6, func():
				var cur_aim: Vector3 = (player_ref.global_position - origin) if (player_ref != null and is_instance_valid(player_ref)) else aim
				DebrisBurst.spawn(parent_node, origin + Vector3(0, 0.6, 0), Palette.SECONDARY, 16, 7.0, 0.65)
				_spawn_radial_bolts(parent_node, origin, cur_aim, 6, 2.4, 13.0, 12.5, Palette.SECONDARY)
				_apply_area_hit(origin, player_ref, 7.5, 18.0, 8.0)
			)
			return "abyssal_barrage"
		"chicago_bean":
			FloatingText.spawn(parent_node, origin + Vector3(0, 3.2, 0), "SKYLINE STRIKE!", Palette.ACCENT, 44)
			_schedule_delayed_strike(boss, parent_node, origin, 7.5, Palette.ACCENT, 0.6, func():
				DebrisBurst.spawn(parent_node, origin + Vector3(0, 0.8, 0), Palette.ACCENT, 18, 7.5, 0.7)
				_spawn_radial_bolts(parent_node, origin, Vector3.FORWARD, 4, TAU * 0.75, 14.0, 13.0, Palette.ACCENT)
				_apply_area_hit(origin, player_ref, 7.5, 20.0, 8.5)
			)
			return "skyline_strike"
		"chicago_skyway":
			var target_pos: Vector3 = player_ref.global_position if (player_ref != null and is_instance_valid(player_ref)) else origin
			FloatingText.spawn(parent_node, origin + Vector3(0, 3.2, 0), "SKYWAY DROP!", Palette.DANGER, 44)
			_schedule_delayed_strike(boss, parent_node, target_pos, 6.2, Palette.DANGER, 0.6, func():
				DebrisBurst.spawn(parent_node, target_pos + Vector3(0, 0.8, 0), Palette.DANGER, 18, 7.5, 0.7)
				_apply_area_hit(target_pos, player_ref, 6.2, 22.0, 8.5)
			)
			return "skyway_drop"
		"crater":
			FloatingText.spawn(parent_node, origin + Vector3(0, 3.2, 0), "REACTOR MELTDOWN!", Palette.INFO, 44)
			_schedule_delayed_strike(boss, parent_node, origin, 4.5, Palette.INFO, 0.45, func():
				DebrisBurst.spawn(parent_node, origin + Vector3(0, 0.6, 0), Palette.INFO, 12, 6.0, 0.5)
				_apply_area_hit(origin, player_ref, 4.5, 14.0, 6.5)
				_schedule_delayed_strike(boss, parent_node, origin, 8.0, Palette.DANGER, 0.45, func():
					DebrisBurst.spawn(parent_node, origin + Vector3(0, 0.9, 0), Palette.DANGER, 18, 7.5, 0.7)
					_apply_area_hit(origin, player_ref, 8.0, 20.0, 8.5)
				)
			)
			return "reactor_meltdown"

	FloatingText.spawn(parent_node, origin + Vector3(0, 3.2, 0), "OVERDRIVE PULSE!", Palette.DANGER, 44)
	_schedule_delayed_strike(boss, parent_node, origin, 5.5, Palette.DANGER, 0.55, func():
		DebrisBurst.spawn(parent_node, origin + Vector3(0, 0.6, 0), Palette.DANGER, 16, 6.5, 0.6)
		_apply_area_hit(origin, player_ref, 5.5, 18.0, 7.5)
	)
	return "overdrive_pulse"

static func trigger_periodic_special(boss: Node3D, player_ref: Node3D, phase: int) -> String:
	var parent_node := boss.get_parent()
	if parent_node == null:
		return "none"
	var arch := get_boss_archetype(boss)
	if arch == "rust_basin":
		if phase >= 3:
			return trigger_phase3_pulse(boss, player_ref)
		var origin: Vector3 = boss.global_position
		var charge_dir: Vector3 = (player_ref.global_position - origin) if (player_ref != null and is_instance_valid(player_ref)) else Vector3.FORWARD
		charge_dir.y = 0.0
		charge_dir = charge_dir.normalized() if charge_dir.length_squared() > 0.001 else Vector3.FORWARD
		var landing: Vector3 = origin + charge_dir * 4.0
		if parent_node.get("arena_bounds") is Rect2:
			var ab: Rect2 = parent_node.get("arena_bounds")
			if ab.size.x > 0.0 and ab.size.y > 0.0:
				landing.x = clampf(landing.x, ab.position.x + 1.0, ab.end.x - 1.0)
				landing.z = clampf(landing.z, ab.position.y + 1.0, ab.end.y - 1.0)
		FloatingText.spawn(parent_node, origin + Vector3(0, 2.8, 0), "RAIL CHARGE!", Palette.WARNING, 38)
		_schedule_delayed_strike(boss, parent_node, landing, 4.2, Palette.WARNING, 0.45, func():
			boss.global_position = Vector3(landing.x, boss.global_position.y, landing.z)
			DebrisBurst.spawn(parent_node, landing + Vector3(0, 0.5, 0), Palette.WARNING, 12, 5.5, 0.5)
			_apply_area_hit(landing, player_ref, 4.2, 14.0, 7.0)
		)
		return "rail_charge"
	if phase >= 3:
		return trigger_phase3_pulse(boss, player_ref)
	return trigger_phase2_special(boss, player_ref)
