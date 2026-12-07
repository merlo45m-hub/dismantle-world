class_name PlayerController
extends CharacterBody3D

const ScrapTripmine = preload("res://scripts/combat/ScrapTripmine.gd")

signal attack_performed(hit_result: Dictionary)
signal health_changed(current: float, max_hp: float)
signal stamina_changed(current: float, max_stam: float)
signal player_respawned()
signal target_changed(info: Dictionary)
signal combo_changed(step: int)
signal overcharge_changed(remaining: float)
signal dodge_cooldown_changed(ready: bool)
signal rifle_cooldown_changed(ready: bool)
signal grenade_cooldown_changed(ready: bool)
signal tripmine_deployed()
signal damage_taken(amount: float)
signal magnet_pulsed(pulled_count: int)
signal streak_updated(count: int, multiplier: float)

@export var move_speed: float = 6.5
@export var dodge_speed: float = 13.5
@export var rotation_speed: float = 12.0
@export var attack_range: float = 2.6
@export var max_health: float = 100.0
@export var max_stamina: float = 100.0

var current_health: float = 100.0
var current_stamina: float = 100.0
var _stamina_regen_delay: float = 0.0
var _low_stam_warn_timer: float = 0.0
var move_input: Vector2 = Vector2.ZERO
var _attack_held: bool = false
var _attack_cooldown: float = 0.0
var _rifle_cooldown: float = 0.0
var _grenade_cooldown: float = 0.0
var _tripmine_cooldown: float = 0.0
var _magnet_cooldown: float = 0.0
const MAGNET_COOLDOWN_MAX: float = 4.0
var streak_count: int = 0
var streak_timer: float = 0.0
var _counter_ready_timer: float = 0.0
var _perfect_evade_triggered: bool = false
const STREAK_WINDOW: float = 2.4
var _footstep_timer: float = 0.36
var _grenade_ready_notified: bool = true
var _rifle_ready_notified: bool = true
var _combo_step: int = 0
var _combo_decay_timer: float = 0.0
var _overcharge_timer: float = 0.0
var _dodge_timer: float = 0.0
var _dodge_cooldown: float = 0.0
var _dodge_ready_notified: bool = true
var _invuln_timer: float = 0.0
var _dodge_dir: Vector3 = Vector3.FORWARD

@onready var interact_ray: RayCast3D = $InteractRay
@onready var tool_pivot: Node3D = get_node_or_null("ToolPivot")
@onready var visual: ScavengerVisual = get_node_or_null("ScavengerVisual")

var _target_ring: MeshInstance3D = null
var _target_ring_mat: StandardMaterial3D = null
var _target_ring_timer: float = 0.083
var _last_target_key: String = ""

static var _swing_arc_mesh_cache: Dictionary = {}
static var _shockwave_mesh_cache: TorusMesh = null

static func _get_swing_arc_mesh(high_tier: bool) -> TorusMesh:
	var key: int = 1 if high_tier else 0
	if _swing_arc_mesh_cache.has(key):
		return _swing_arc_mesh_cache[key] as TorusMesh
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 1.15
	torus.outer_radius = 1.50
	torus.rings = 14
	torus.ring_segments = 4
	var c: Color = Palette.SECONDARY if high_tier else Palette.PRIMARY
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(c.r, c.g, c.b, 0.75)
	mat.emission_enabled = true
	mat.emission = c
	mat.emission_energy_multiplier = 0.85
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	torus.material = mat
	_swing_arc_mesh_cache[key] = torus
	return torus

static func _get_shockwave_mesh() -> TorusMesh:
	if _shockwave_mesh_cache == null:
		var torus: TorusMesh = TorusMesh.new()
		torus.inner_radius = 0.4
		torus.outer_radius = 0.65
		torus.rings = 16
		torus.ring_segments = 5
		_shockwave_mesh_cache = torus
	return _shockwave_mesh_cache

static func clear_caches() -> void:
	_swing_arc_mesh_cache.clear()
	_shockwave_mesh_cache = null

func _ready() -> void:
	add_to_group("player")
	_apply_perks()
	current_health = max_health
	current_stamina = max_stamina
	health_changed.emit(current_health, max_health)
	stamina_changed.emit(current_stamina, max_stamina)
	_setup_target_ring()
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null:
		if not inv.perk_unlocked.is_connected(_on_perk_unlocked):
			inv.perk_unlocked.connect(_on_perk_unlocked)
		if not inv.stats_upgraded.is_connected(_apply_perks):
			inv.stats_upgraded.connect(_apply_perks)
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null and not wp.hazard_mode_changed.is_connected(_on_hazard_mode_changed):
		wp.hazard_mode_changed.connect(_on_hazard_mode_changed)

func _on_perk_unlocked(_pid: String) -> void:
	_apply_perks()

func _on_hazard_mode_changed(_active: bool) -> void:
	_apply_perks()

func _apply_perks() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv == null:
		return
	var base_spd = 8.2 if inv.has_perk("speed_boots") else 6.5
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null and wp.hazard_mode:
		base_spd *= 1.25
	move_speed = base_spd
	var hp_bonus: float = float(inv.stat_upgrades.get("hp_lv", 0)) * 15.0
	var new_max = (150.0 if inv.has_perk("reinforced_vest") else 100.0) + hp_bonus
	if new_max > max_health:
		current_health += (new_max - max_health)
	max_health = new_max
	current_health = min(current_health, max_health)
	health_changed.emit(current_health, max_health)
	var stam_bonus: float = float(inv.stat_upgrades.get("stam_lv", 0)) * 20.0
	var new_max_s = 100.0 + stam_bonus
	if new_max_s > max_stamina:
		current_stamina += (new_max_s - max_stamina)
	max_stamina = new_max_s
	current_stamina = min(current_stamina, max_stamina)
	stamina_changed.emit(current_stamina, max_stamina)

func _setup_target_ring() -> void:
	_target_ring = MeshInstance3D.new()
	var torus = TorusMesh.new()
	torus.inner_radius = 0.72
	torus.outer_radius = 0.92
	torus.rings = 16
	torus.ring_segments = 8
	_target_ring_mat = StandardMaterial3D.new()
	_target_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_target_ring_mat.albedo_color = Palette.SECONDARY
	_target_ring_mat.emission_enabled = true
	_target_ring_mat.emission = Palette.SECONDARY
	_target_ring_mat.emission_energy_multiplier = 0.85
	torus.material = _target_ring_mat
	_target_ring.mesh = torus
	_target_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_target_ring.top_level = true
	_target_ring.visible = false
	add_child(_target_ring)

func set_attack_held(held: bool) -> void:
	_attack_held = held
	if held and _attack_cooldown <= 0.0:
		attack()

func throw_grenade() -> bool:
	if _grenade_cooldown > 0.0:
		return false
	var inv = get_node_or_null("/root/InventoryManager")
	if inv == null or inv.get_item_count("scrap_grenade") <= 0:
		return false
	_grenade_cooldown = 0.45
	_grenade_ready_notified = false
	grenade_cooldown_changed.emit(false)
	inv.remove_item("scrap_grenade", 1)
	var forward = Vector3(sin(rotation.y), 0.0, cos(rotation.y)).normalized()
	var effective_tier = min(6, inv.equipped_tool_tier + 1)
	ScrapGrenade.launch(get_parent(), global_position, forward, effective_tier)
	return true

func deploy_tripmine() -> bool:
	if _tripmine_cooldown > 0.0:
		return false
	var inv = get_node_or_null("/root/InventoryManager")
	if inv == null or inv.get_item_count("scrap_tripmine") <= 0:
		return false
	_tripmine_cooldown = 0.50
	inv.remove_item("scrap_tripmine", 1)
	var effective_tier = min(6, inv.equipped_tool_tier)
	ScrapTripmine.deploy(get_parent(), global_position, effective_tier)
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play_cue("mine_set")
	tripmine_deployed.emit()
	return true

func fire_rifle() -> bool:
	if _rifle_cooldown > 0.0:
		return false
	var inv = get_node_or_null("/root/InventoryManager")
	if inv == null or not inv.has_rifle:
		return false
	_rifle_cooldown = 0.42
	_rifle_ready_notified = false
	rifle_cooldown_changed.emit(false)
	
	# Auto-aim at nearest enemy within 16m if available
	var aim_dir = Vector3(sin(rotation.y), 0.0, cos(rotation.y)).normalized()
	var best_enemy: EnemyUnit = null
	var best_dist: float = 16.0
	if is_inside_tree():
		for e in get_tree().get_nodes_in_group("enemy"):
			if e is EnemyUnit and is_instance_valid(e):
				var d = global_position.distance_to(e.global_position)
				if d <= best_dist:
					best_dist = d
					best_enemy = e
	if best_enemy != null:
		_face_target(best_enemy)
		aim_dir = Vector3(sin(rotation.y), 0.0, cos(rotation.y)).normalized()
	
	var wp = get_node_or_null("/root/WorldProgression")
	var bolt_dmg = round(38.0 * _get_damage_multiplier())
	BoltProjectile.spawn(get_parent(), global_position, aim_dir, bolt_dmg)
	DebrisBurst.spawn(get_parent(), global_position + aim_dir * 0.9 + Vector3(0, 1.0, 0), Palette.INFO, 4, 1.8, 0.25)
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("hit_metal", 0.05, -3.0)
	var sensory = get_node_or_null("/root/SensorySystem")
	if sensory != null:
		sensory.emit_sound(global_position, "gunshot_rifle", "player", 1.0)
	_trigger_camera_shake(0.10, 0.08)
	return true

func dodge() -> void:
	if _dodge_cooldown > 0.0 or _dodge_timer > 0.0:
		return
	if current_stamina < 28.0:
		if _low_stam_warn_timer <= 0.0:
			_low_stam_warn_timer = 0.8
			FloatingText.spawn(get_parent(), global_position + Vector3(0, 2.0, 0), "LOW STAMINA", Palette.WARNING, 32)
		return
	current_stamina = max(0.0, current_stamina - 28.0)
	_stamina_regen_delay = 0.45
	stamina_changed.emit(current_stamina, max_stamina)
	_dodge_timer = 0.24
	_invuln_timer = 0.28
	_dodge_cooldown = 0.85
	_dodge_ready_notified = false
	_perfect_evade_triggered = false
	dodge_cooldown_changed.emit(false)
	DebrisBurst.spawn(get_parent(), global_position + Vector3(0, 0.25, 0), Palette.TEXT_MUTED, 6, 2.2, 0.4)
	if visual != null:
		if visual.has_method("play_dodge_anim"):
			visual.play_dodge_anim()
		else:
			visual.scale = Vector3(0.88, 1.08, 1.18)
			var dt = create_tween()
			dt.tween_property(visual, "scale", Vector3.ONE, 0.20)
	var input_dir = _get_effective_input_dir()
	if input_dir.length() > 0.1:
		_dodge_dir = input_dir.normalized()
	else:
		_dodge_dir = Vector3(sin(rotation.y), 0.0, cos(rotation.y)).normalized()

func activate_overcharge(duration: float = 8.0) -> void:
	_overcharge_timer = max(_overcharge_timer, duration)
	if visual != null and visual.has_method("set_overcharge_glow"):
		visual.set_overcharge_glow(true)
	overcharge_changed.emit(_overcharge_timer)

func pulse_magnet(force_trigger: bool = false) -> Dictionary:
	if _magnet_cooldown > 0.0 and not force_trigger:
		return {"success": false, "reason": "cooldown", "cooldown_left": _magnet_cooldown}
	
	_magnet_cooldown = MAGNET_COOLDOWN_MAX
	if visual != null and visual.has_method("pulse_magnet"):
		visual.pulse_magnet()
	
	var parent: Node = get_parent()
	if parent != null and is_inside_tree():
		var wave: MeshInstance3D = MeshInstance3D.new()
		wave.name = "MagnetWave"
		var torus: TorusMesh = TorusMesh.new()
		torus.inner_radius = 0.5
		torus.outer_radius = 0.8
		torus.rings = 16
		torus.ring_segments = 4
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(Palette.SECONDARY.r, Palette.SECONDARY.g, Palette.SECONDARY.b, 0.85)
		torus.material = mat
		wave.mesh = torus
		parent.add_child(wave)
		wave.global_position = global_position + Vector3(0, 0.2, 0)
		wave.scale = Vector3(0.5, 0.2, 0.5)
		var tween: Tween = wave.create_tween()
		tween.tween_property(wave, "scale", Vector3(18.0, 0.2, 18.0), 0.35)
		tween.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.35)
		tween.tween_callback(wave.queue_free)
	
	var count: int = 0
	for p in get_tree().get_nodes_in_group("loot_pickup"):
		if p is LootPickup and is_instance_valid(p):
			var dist = global_position.distance_to(p.global_position)
			if dist <= 18.0:
				p.pull_to_target(self, 18.0)
				count += 1
	
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play_cue("cook")
	_trigger_camera_shake(0.08, 0.06)
	magnet_pulsed.emit(count)
	return {"success": true, "pulled_count": count}

func register_dismantle_action() -> void:
	streak_timer = STREAK_WINDOW
	streak_count += 1
	var mult: float = 1.0 + min(float(streak_count - 1) * 0.15, 0.75)
	streak_updated.emit(streak_count, mult)
	if streak_count >= 2:
		var parent = get_parent()
		if parent != null:
			var txt = "%dx STREAK!" % streak_count if streak_count < 4 else "%dx OVERDRIVE!" % streak_count
			var c = Palette.WARNING if streak_count < 4 else Palette.PRIMARY
			FloatingText.spawn(parent, global_position + Vector3(0, 2.0, 0), txt, c, 38)

func take_damage(amount: float, knockback: Vector3 = Vector3.ZERO) -> void:
	if _invuln_timer > 0.0:
		if _dodge_timer > 0.0 and not _perfect_evade_triggered:
			_perfect_evade_triggered = true
			_counter_ready_timer = 1.6
			refund_stamina(12.0)
			FloatingText.spawn(get_parent(), global_position + Vector3(0, 2.2, 0), "PERFECT EVADE!", Palette.INFO, 38)
		return
	current_health = max(0.0, current_health - amount)
	if knockback.length_squared() > 0.001:
		velocity.x += knockback.x
		velocity.z += knockback.z
	_invuln_timer = 0.35
	health_changed.emit(current_health, max_health)
	damage_taken.emit(amount)
	if visual != null and visual.has_method("flash_hit"):
		visual.flash_hit()
	
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("hurt", 0.08)
	var save_h = get_node_or_null("/root/SaveSystem")
	if save_h != null:
		save_h.trigger_haptic(32)
	_trigger_camera_shake(0.42 if amount >= 18.0 else 0.26, 0.22 if amount >= 18.0 else 0.16)
	
	if current_health <= 0.0:
		_respawn()

func heal(amount: float) -> void:
	if amount <= 0.0:
		return
	current_health = min(max_health, current_health + amount)
	health_changed.emit(current_health, max_health)

func heal_full() -> void:
	current_health = max_health
	health_changed.emit(current_health, max_health)

func refund_stamina(amount: float) -> void:
	if amount <= 0.0:
		return
	current_stamina = min(max_stamina, current_stamina + amount)
	stamina_changed.emit(current_stamina, max_stamina)

func _trigger_camera_shake(intensity: float, duration: float) -> void:
	if not is_inside_tree():
		return
	for host in get_tree().get_nodes_in_group("camera_host"):
		if host.has_method("shake_camera"):
			host.shake_camera(intensity, duration)
			break

func _exit_tree() -> void:
	Engine.time_scale = 1.0
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null:
		if inv.perk_unlocked.is_connected(_on_perk_unlocked):
			inv.perk_unlocked.disconnect(_on_perk_unlocked)
		if inv.stats_upgraded.is_connected(_apply_perks):
			inv.stats_upgraded.disconnect(_apply_perks)
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null and wp.hazard_mode_changed.is_connected(_on_hazard_mode_changed):
		wp.hazard_mode_changed.disconnect(_on_hazard_mode_changed)

func trigger_hit_stop(duration: float = 0.045, time_scale: float = 0.05) -> void:
	if not is_inside_tree():
		return
	Engine.time_scale = time_scale
	var timer = get_tree().create_timer(duration, true, false, true)
	timer.timeout.connect(func():
		Engine.time_scale = 1.0
	)

func _respawn() -> void:
	current_health = max_health
	health_changed.emit(current_health, max_health)
	
	var spawn_pos = Vector3(0, 1.0, 0)
	var whm = get_node_or_null("/root/WorldHopManager")
	if whm != null and whm.current_region_node != null:
		var marker = whm.current_region_node.find_child("SpawnPoint", true, false)
		if marker is Node3D:
			spawn_pos = marker.global_position
	global_position = spawn_pos
	velocity = Vector3.ZERO
	_invuln_timer = 1.5
	player_respawned.emit()

func _get_effective_input_dir() -> Vector3:
	var v = move_input
	if v.length() < 0.05:
		var kb = Vector2.ZERO
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			kb.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			kb.y += 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			kb.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			kb.x += 1.0
		if kb.length() > 0.1:
			v = kb.normalized()
		elif Input.get_connected_joypads().size() > 0:
			var jx: float = Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
			var jy: float = Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
			var jv := Vector2(jx, jy)
			if jv.length() > 0.2:
				v = jv.limit_length(1.0)
	return Vector3(v.x, 0.0, v.y)

func _physics_process(delta: float) -> void:
	if _attack_cooldown > 0.0:
		_attack_cooldown = max(0.0, _attack_cooldown - delta)
	if _rifle_cooldown > 0.0:
		_rifle_cooldown = max(0.0, _rifle_cooldown - delta)
		if _rifle_cooldown <= 0.0 and not _rifle_ready_notified:
			_rifle_ready_notified = true
			rifle_cooldown_changed.emit(true)
	if _grenade_cooldown > 0.0:
		_grenade_cooldown = max(0.0, _grenade_cooldown - delta)
		if _grenade_cooldown <= 0.0 and not _grenade_ready_notified:
			_grenade_ready_notified = true
			grenade_cooldown_changed.emit(true)
	if _tripmine_cooldown > 0.0:
		_tripmine_cooldown = max(0.0, _tripmine_cooldown - delta)
	if _magnet_cooldown > 0.0:
		_magnet_cooldown = max(0.0, _magnet_cooldown - delta)
	if streak_timer > 0.0:
		streak_timer = max(0.0, streak_timer - delta)
		if streak_timer <= 0.0 and streak_count != 0:
			streak_count = 0
			streak_updated.emit(0, 1.0)
	if _combo_decay_timer > 0.0:
		_combo_decay_timer = max(0.0, _combo_decay_timer - delta)
		if _combo_decay_timer <= 0.0 and _combo_step != 0:
			_combo_step = 0
			combo_changed.emit(0)
	if _dodge_cooldown > 0.0:
		_dodge_cooldown = max(0.0, _dodge_cooldown - delta)
		if _dodge_cooldown <= 0.0 and not _dodge_ready_notified:
			_dodge_ready_notified = true
			dodge_cooldown_changed.emit(true)
	if _overcharge_timer > 0.0:
		_overcharge_timer = max(0.0, _overcharge_timer - delta)
		if _overcharge_timer <= 0.0 and visual != null and visual.has_method("set_overcharge_glow"):
			visual.set_overcharge_glow(false)
		overcharge_changed.emit(_overcharge_timer)
	if _counter_ready_timer > 0.0:
		_counter_ready_timer = max(0.0, _counter_ready_timer - delta)
	if _invuln_timer > 0.0:
		_invuln_timer = max(0.0, _invuln_timer - delta)
	var needs_sys = get_node_or_null("/root/NeedsSystem")
	var need_mods: Dictionary = needs_sys.get_gameplay_modifiers() if (needs_sys != null and needs_sys.has_method("get_gameplay_modifiers")) else {}
	var stam_mult: float = float(need_mods.get("stamina_regen_mult", 1.0))
	var spd_mult: float = float(need_mods.get("speed_mult", 1.0))
	if _stamina_regen_delay > 0.0:
		_stamina_regen_delay = max(0.0, _stamina_regen_delay - delta)
	elif current_stamina < max_stamina:
		current_stamina = min(max_stamina, current_stamina + 24.0 * stam_mult * delta)
		stamina_changed.emit(current_stamina, max_stamina)
	if _low_stam_warn_timer > 0.0:
		_low_stam_warn_timer = max(0.0, _low_stam_warn_timer - delta)
	
	if Input.is_key_pressed(KEY_SHIFT):
		dodge()
	if (_attack_held or Input.is_key_pressed(KEY_SPACE)) and _attack_cooldown <= 0.0:
		attack()
	
	if _dodge_timer > 0.0:
		_dodge_timer = max(0.0, _dodge_timer - delta)
		velocity.x = _dodge_dir.x * dodge_speed
		velocity.z = _dodge_dir.z * dodge_speed
	else:
		var eff_move_speed: float = move_speed * spd_mult
		var input_dir = _get_effective_input_dir()
		if input_dir.length() > 0.1:
			velocity.x = input_dir.x * eff_move_speed
			velocity.z = input_dir.z * eff_move_speed
			var target_angle = atan2(input_dir.x, input_dir.z)
			rotation.y = lerp_angle(rotation.y, target_angle, rotation_speed * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, eff_move_speed)
			velocity.z = move_toward(velocity.z, 0.0, eff_move_speed)
	
	if not is_on_floor():
		velocity.y -= 9.8 * delta
	else:
		velocity.y = 0.0
	
	move_and_slide()

	var whm = get_node_or_null("/root/WorldHopManager")
	var reg_node: Node = whm.current_region_node if (whm != null and is_instance_valid(whm.current_region_node)) else get_parent()
	if reg_node != null and reg_node.get("arena_bounds") is Rect2:
		var ab: Rect2 = reg_node.get("arena_bounds")
		if ab.size.x > 0.0 and ab.size.y > 0.0:
			global_position.x = clampf(global_position.x, ab.position.x, ab.position.x + ab.size.x)
			global_position.z = clampf(global_position.z, ab.position.y, ab.position.y + ab.size.y)
	
	if visual != null:
		var horiz_speed = Vector2(velocity.x, velocity.z).length()
		visual.animate_walk(horiz_speed / max(move_speed, 0.1), delta)
		if is_on_floor() and horiz_speed > 0.8:
			_footstep_timer -= delta
			if _footstep_timer <= 0.0:
				_footstep_timer = 0.36
				var audio = get_node_or_null("/root/AudioManager")
				if audio != null:
					audio.play_cue("footstep")
	_target_ring_timer += delta
	if _target_ring_timer >= 0.083:
		_target_ring_timer = 0.0
		_update_target_ring()

static func get_target_ring_color(target: Node3D, tool_tier: int) -> Color:
	if target is EnemyUnit:
		return Palette.PRIMARY
	if target is BreakableObject:
		var b := target as BreakableObject
		if tool_tier > b.hardness_tier:
			return Palette.SUCCESS
		if tool_tier == b.hardness_tier:
			return Palette.WARNING
		return Palette.DANGER
	return Palette.SECONDARY

func _update_target_ring() -> void:
	if _target_ring == null or not is_inside_tree():
		return
	var inv = get_node_or_null("/root/InventoryManager")
	var tier = inv.equipped_tool_tier if inv != null else 1
	
	var best_node: Node3D = null
	var best_dist: float = attack_range + 0.5
	var can_hit: bool = true
	
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is EnemyUnit and is_instance_valid(e):
			var d = global_position.distance_to(e.global_position)
			if d <= best_dist:
				best_dist = d
				best_node = e
				can_hit = true
	
	if best_node == null:
		for b in get_tree().get_nodes_in_group("breakable"):
			if b is BreakableObject and is_instance_valid(b):
				var to_obj = b.global_position - global_position
				to_obj.y = 0.0
				var d = to_obj.length()
				if d <= best_dist:
					best_dist = d
					best_node = b
					can_hit = tier >= b.hardness_tier
	
	if best_node != null:
		_target_ring.visible = true
		_target_ring.global_position = Vector3(best_node.global_position.x, 0.08, best_node.global_position.z)
		var c = get_target_ring_color(best_node, tier)
		_target_ring_mat.albedo_color = c
		_target_ring_mat.emission = c
		if best_node is EnemyUnit:
			var tkey: String = "e:%d:%d:%d" % [best_node.get_instance_id(), int(best_node.current_health), int(best_node.max_health)]
			if tkey != _last_target_key:
				_last_target_key = tkey
				target_changed.emit({
					"active": true,
					"name": best_node.enemy_name,
					"tier": 0,
					"hp": int(best_node.current_health),
					"max_hp": int(best_node.max_health),
					"can_hit": true
				})
		elif best_node is BreakableObject:
			var tkey: String = "b:%d:%d:%d:%s:%d" % [best_node.get_instance_id(), int(best_node.current_health), int(best_node.max_health), str(can_hit), tier]
			if tkey != _last_target_key:
				_last_target_key = tkey
				target_changed.emit({
					"active": true,
					"name": HardnessData.get_tier_name(best_node.hardness_tier),
					"tier": best_node.hardness_tier,
					"hp": int(best_node.current_health),
					"max_hp": int(best_node.max_health),
					"can_hit": can_hit,
					"structural_analysis": best_node.get_structural_analysis()
				})
	else:
		_target_ring.visible = false
		if _last_target_key != "none":
			_last_target_key = "none"
			target_changed.emit({"active": false})

func _play_swing_anim() -> void:
	if tool_pivot == null:
		return
	var tween = create_tween()
	tween.tween_property(tool_pivot, "rotation_degrees:y", -75.0, 0.08)
	tween.tween_property(tool_pivot, "rotation_degrees:y", 55.0, 0.12)
	tween.tween_property(tool_pivot, "rotation_degrees:y", 0.0, 0.10)

func _spawn_swing_arc(tier: int) -> void:
	var parent: Node = get_parent()
	if parent == null or not parent.is_inside_tree():
		return
	var arc: MeshInstance3D = MeshInstance3D.new()
	arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arc.mesh = _get_swing_arc_mesh(tier >= 5)
	parent.add_child(arc)
	arc.global_position = global_position + Vector3(sin(rotation.y), 0.95, cos(rotation.y)) * 0.6
	arc.scale = Vector3(0.7, 0.15, 0.7)
	var t: Tween = arc.create_tween()
	t.tween_property(arc, "scale", Vector3(1.25, 0.12, 1.25), 0.14)
	t.tween_callback(arc.queue_free)

func _spawn_finisher_shockwave(damage: float, tier: int) -> void:
	var parent: Node = get_parent()
	if parent == null or not is_inside_tree():
		return
	var shockwave: MeshInstance3D = MeshInstance3D.new()
	shockwave.name = "FinisherShockwave"
	shockwave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(Palette.PRIMARY.r, Palette.PRIMARY.g, Palette.PRIMARY.b, 0.85)
	mat.emission_enabled = true
	mat.emission = Palette.PRIMARY
	mat.emission_energy_multiplier = 0.9
	shockwave.mesh = _get_shockwave_mesh()
	shockwave.material_override = mat
	parent.add_child(shockwave)
	shockwave.global_position = global_position + Vector3(0, 0.14, 0)
	shockwave.scale = Vector3(0.5, 0.2, 0.5)
	
	var tween: Tween = shockwave.create_tween()
	tween.tween_property(shockwave, "scale", Vector3(2.8, 0.2, 2.8), 0.20)
	tween.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.20)
	tween.tween_callback(shockwave.queue_free)
	
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is EnemyUnit and is_instance_valid(e) and e.current_health > 0.0:
			var dist = global_position.distance_to(e.global_position)
			if dist <= 2.8:
				var push = e.global_position - global_position
				push.y = 0.0
				var push_dir = push.normalized() if push.length_squared() > 0.001 else Vector3(0, 0, 1)
				e.apply_knockback(push_dir * 4.2)
	
	for b in get_tree().get_nodes_in_group("breakable"):
		if b is BreakableObject and is_instance_valid(b):
			var to_b = b.global_position - global_position
			to_b.y = 0.0
			if to_b.length() <= 2.8 and b.hardness_tier <= 1:
				b.hit(round(damage * 0.40), tier)

func _face_target(target: Node3D) -> void:
	if target == null or not is_instance_valid(target):
		return
	var to_t = target.global_position - global_position
	to_t.y = 0.0
	if to_t.length_squared() > 0.001:
		rotation.y = atan2(to_t.x, to_t.z)

func _lunge_toward(target: Node3D) -> void:
	if target == null or not is_instance_valid(target):
		return
	var to_t: Vector3 = target.global_position - global_position
	to_t.y = 0.0
	if to_t.length() > 1.6:
		global_position += to_t.normalized() * 0.32

func _get_damage_multiplier() -> float:
	var inv = get_node_or_null("/root/InventoryManager")
	var wp = get_node_or_null("/root/WorldProgression")
	var mult: float = 1.0
	if inv != null:
		mult += 0.10 * float(inv.stat_upgrades.get("dmg_lv", 0))
	if wp != null:
		if wp.game_completed:
			mult *= 1.25
		mult += 0.10 * float(wp.get_mastered_regions_count())
	if _overcharge_timer > 0.0:
		mult *= 2.0
	return mult

func attack() -> Dictionary:
	if _attack_cooldown > 0.0:
		return {"success": false, "reason": "cooldown"}
	
	var ts_atk = get_node_or_null("/root/ToolSystem")
	var t_stats: Dictionary = ts_atk.get_effective_stats() if ts_atk != null else {}
	var spd_mult: float = maxf(0.65, float(t_stats.get("speed", 1.0)))
	var eff_reach: float = maxf(attack_range, float(t_stats.get("reach", attack_range)))
	_attack_cooldown = (0.21 if _overcharge_timer > 0.0 else 0.34) / spd_mult
	if current_stamina > 0.0:
		current_stamina = max(0.0, current_stamina - 8.0)
		_stamina_regen_delay = 0.35
		stamina_changed.emit(current_stamina, max_stamina)
	_combo_step = (_combo_step % 3) + 1
	_combo_decay_timer = 1.8
	combo_changed.emit(_combo_step)
	var is_crit = (_combo_step == 3)
	_play_swing_anim()
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play_cue("swing")
	
	var inv = get_node_or_null("/root/InventoryManager")
	var tier = inv.equipped_tool_tier if inv != null else 1
	_spawn_swing_arc(tier)
	var base_damage = inv.equipped_tool_damage if inv != null else 25.0
	var damage = round(base_damage * _get_damage_multiplier() * (1.5 if is_crit else 1.0))
	if _counter_ready_timer > 0.0:
		_counter_ready_timer = 0.0
		damage = round(damage * 1.65)
		trigger_hit_stop(0.04, 0.08)
		FloatingText.spawn(get_parent(), global_position + Vector3(0, 2.5, 0), "COUNTER!", Palette.WARNING, 42)
	if is_crit:
		_trigger_camera_shake(0.14, 0.10)
		FloatingText.spawn(get_parent(), global_position + Vector3(0, 2.2, 0), "CRIT!", Palette.PRIMARY, 40)
		_spawn_finisher_shockwave(damage, tier)
	
	# 1. Prioritize enemies within strike arc
	var best_enemy: EnemyUnit = null
	var best_enemy_dist: float = eff_reach
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is EnemyUnit and is_instance_valid(e) and e.current_health > 0.0:
			var dist = global_position.distance_to(e.global_position)
			if dist <= best_enemy_dist:
				best_enemy_dist = dist
				best_enemy = e
	
	if best_enemy != null:
		_face_target(best_enemy)
		_lunge_toward(best_enemy)
		DebrisBurst.spawn(get_parent(), global_position + Vector3(sin(rotation.y), 0.9, cos(rotation.y)) * 1.1, Palette.ACCENT, 3, 1.5, 0.22)
		var res = best_enemy.hit(damage, tier)
		if tier >= 6 and best_enemy.current_health > 0.0 and best_enemy.has_method("apply_burn"):
			best_enemy.apply_burn(10.0, 2.5)
		if res.get("destroyed", false):
			register_dismantle_action()
		if is_crit:
			trigger_hit_stop(0.065, 0.04)
		else:
			trigger_hit_stop(0.035, 0.08)
		attack_performed.emit(res)
		return res
	
	# 2. Check forward raycast for breakable
	if interact_ray != null and interact_ray.is_colliding():
		var collider = interact_ray.get_collider()
		if collider is BreakableObject:
			_face_target(collider)
			DebrisBurst.spawn(get_parent(), global_position + Vector3(sin(rotation.y), 0.9, cos(rotation.y)) * 1.1, Palette.ACCENT, 3, 1.5, 0.22)
			var res = collider.hit(damage, tier, is_crit)
			var ts = get_node_or_null("/root/ToolSystem")
			if ts != null:
				ts.degrade_tool(1.0)
				ts.consume_energy(1.5)
			if res.get("success", false):
				if res.get("destroyed", false):
					register_dismantle_action()
					trigger_hit_stop(0.04, 0.08)
				elif is_crit:
					trigger_hit_stop(0.025, 0.12)
			attack_performed.emit(res)
			return res
	
	# 3. Proximity fallback for closest breakable within swing radius
	var closest_target: BreakableObject = null
	var closest_dist: float = attack_range
	for b in get_tree().get_nodes_in_group("breakable"):
		if b is BreakableObject and is_instance_valid(b):
			var to_obj = b.global_position - global_position
			to_obj.y = 0.0
			var dist = to_obj.length()
			if dist <= closest_dist:
				closest_dist = dist
				closest_target = b
	
	if closest_target != null:
		_face_target(closest_target)
		_lunge_toward(closest_target)
		var res = closest_target.hit(damage, tier, is_crit)
		var ts = get_node_or_null("/root/ToolSystem")
		if ts != null:
			ts.degrade_tool(1.0)
			ts.consume_energy(1.5)
		if res.get("success", false):
			if res.get("destroyed", false):
				register_dismantle_action()
				trigger_hit_stop(0.04, 0.08)
			elif is_crit:
				trigger_hit_stop(0.025, 0.12)
		attack_performed.emit(res)
		return res
	
	return {"success": false, "reason": "no_target"}
