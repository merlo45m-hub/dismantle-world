extends CharacterBody3D

## Enhanced EnemyUnit with Zombie State Machine
## Supports zombie types, horde behavior, infection, sensory integration

class_name EnemyUnit

const CharacterModelLoader = preload("res://scripts/core/CharacterModelLoader.gd")

signal enemy_defeated(enemy_name: String)
signal alert_state_changed(new_state: int, old_state: int)
signal investigation_started(target_pos: Vector3)
signal investigation_ended()
signal horde_joined(horde_id: int)
signal horde_left(horde_id: int)

## Enums
enum EnemyType {
	GENERIC,
	SHAMBLER,
	RUNNER,
	BLOATER,
	SCREAMER,
	TANK,
	STALKER,
	SPITTER,
	CHARGER,
	HULK,
	URBAN_CIVILIAN,
	OFFICE_WORKER,
	COMMUTER_ZOMBIE,
	RIOT_POLICE,
	GANG_MEMBER
}

enum AlertState {
	UNAWARE = 0,
	SUSPICIOUS = 1,
	ALERT = 2,
	COMBAT = 3
}

enum ZombieState {
	IDLE = 0,
	WANDER = 1,
	INVESTIGATE = 2,
	CHASE = 3,
	ATTACK = 4,
	FLEE = 5,
	STAGGER = 6,
	DEAD = 7,
	COMBAT = 8
}

## Exports
@export var enemy_type: int = EnemyType.GENERIC
@export var enemy_name: String = "Zombie"
@export var max_health: float = 100.0
@export var move_speed: float = 3.0
@export var attack_range: float = 2.0
@export var attack_damage: float = 15.0
@export var attack_cooldown: float = 1.5
@export var aggro_range: float = 12.0
@export var patrol_radius: float = 15.0
@export var is_boss: bool = false
@export var is_ranged: bool = false
@export var is_exploder: bool = false
@export var drop_item_id: String = "scrap_metal"
@export var drop_amount: int = 3
@export var hardness_tier: int = 1
@export var bonus_drop_item_id: String = ""
@export var bonus_drop_amount: int = 0

## Zombie-Specific Properties
var zombie_type: String = "generic"
var current_health: float = 100.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var zombie_definition: Dictionary = {}
var sensory_profile: Dictionary = {}

## State Machine
var current_state: int = ZombieState.IDLE
var previous_state: int = ZombieState.IDLE
var alert_state: int = AlertState.UNAWARE
var suspicion_level: float = 0.0

## Components
var _mesh_node: MeshInstance3D = null
var _custom_model_root: Node3D = null
var _anim_player: AnimationPlayer = null
var _hp_bar: WorldHealthBar = null
var _warn_ring: MeshInstance3D = null
var _hp_bar_color: Color = Color(1, 0, 0)
var _boss_ring_mat: StandardMaterial3D = null
var _boss_enraged: bool = false
var _boss_summoned: bool = false
var _boss_phase3_triggered: bool = false
var _boss_special_cooldown: float = 0.0
var _exploder_armed: bool = false
var _exploder_detonated: bool = false
var _burn_timer: float = 0.0
var _burn_dps: float = 0.0
var _burn_tick_accum: float = 0.0
var _corrosion_timer: float = 0.0

## AI State
var _spawn_origin: Vector3 = Vector3.ZERO
var _wander_target: Vector3 = Vector3.ZERO
var _wander_timer: float = 0.0
var _attack_timer: float = 0.0
var _telegraph_timer: float = 0.0
var _stagger_timer: float = 0.0
var _stunned_timer: float = 0.0
var _idle_timer: float = 0.0
var _investigation_timer: float = 0.0
var _stuck_timer: float = 0.0
var _last_known_player_pos: Vector3 = Vector3.ZERO
var _last_attack_pos: Vector3 = Vector3.ZERO
var _stuck_position: Vector3 = Vector3.ZERO
var _stuck_check_timer: float = 0.0
var _wander_timer_base: float = 3.0
var _stagger_threshold: float = 0.3
var _enraged: bool = false
var _is_telegraphing: bool = false
var _was_aggroed: bool = false
var is_aggroed: bool = false
var _invulnerable_timer: float = 0.0
var _knockback_velocity: Vector3 = Vector3.ZERO
var _last_damage_time: float = 0.0
var _last_hit_direction: Vector3 = Vector3.ZERO

## Horde Behavior
var horde_id: int = -1
var horde_role: String = "member"  # leader, follower, scout
var horde_target: Vector3 = Vector3.ZERO
var horde_formation_offset: Vector3 = Vector3.ZERO
var _horde_update_timer: float = 0.0

## Sensory Integration
var _sensory_listener_id: int = -1
var _last_sound_check: float = 0.0
var _last_smell_check: float = 0.0
var _suspicion_level: float = 0.0
var _last_known_sound_pos: Vector3 = Vector3.ZERO
var _last_known_smell_pos: Vector3 = Vector3.ZERO
var _suspicion_decay_rate: float = 0.05  # per second
var _alert_decay_rate: float = 0.02
var _los_check_timer: float = 0.0
var _last_los_blocked: bool = false

## Animation/Sound
var _footstep_timer: float = 0.0
var _footstep_interval: float = 0.5
var _last_step_side: int = 0

func _ready() -> void:
	_setup_zombie_type()
	_setup_sensory_profile()
	_register_sensory_listener()
	
	current_health = max_health
	_spawn_origin = global_position
	_wander_target = _spawn_origin
	_wander_timer = _rng.randf_range(1.5, 4.0)
	
	add_to_group("enemy")
	if is_boss:
		add_to_group("boss")
		_setup_boss_ring()
	
	_setup_health_bar()
	_setup_warn_ring()
	_setup_mesh()
	
	# Register with horde director
	var hd = get_node_or_null("/root/ZombieHordeDirector")
	if hd != null:
		hd.register_listener(
			get_instance_id(),
			global_position,
			sensory_profile["hearing_range"],
			sensory_profile["smell_range"],
			sensory_profile["hearing_sensitivity"],
			sensory_profile["smell_sensitivity"],
			0.1, 0.1, 1.0, 1.0,
			zombie_type
		)

func _setup_zombie_type() -> void:
	var type_names = [
		"generic", "shambler", "runner", "bloater", "screamer",
		"tank", "stalker", "spitter", "charger", "hulk",
		"urban_civilian", "office_worker", "commuter_zombie",
		"riot_police", "gang_member"
	]
	
	if enemy_type >= 0 and enemy_type < type_names.size():
		zombie_type = type_names[enemy_type]
	else:
		zombie_type = "generic"
	
	# Load definition from ZombieHordeDirector
	var hd = get_node_or_null("/root/ZombieHordeDirector")
	if hd != null:
		zombie_definition = hd.get_zombie_definition(zombie_type)
		_apply_zombie_definition()

func _apply_zombie_definition() -> void:
	if zombie_definition:
		max_health = zombie_definition.get("hp", max_health)
		attack_damage = zombie_definition.get("damage", attack_damage)
		move_speed = zombie_definition.get("speed", move_speed)
		hardness_tier = zombie_definition.get("hardness", hardness_tier)
		
		current_health = max_health
		hardness_tier = zombie_definition.get("hardness", hardness_tier)

func _setup_sensory_profile() -> void:
	var hd = get_node_or_null("/root/ZombieHordeDirector")
	var profiles: Dictionary = hd.ZOMBIE_SENSORY_PROFILES if hd != null else {}
	var profile = profiles.get(zombie_type, {
		"hearing_range": 15.0, "smell_range": 20.0, 
		"vision_range": 15.0, "alertness": 0.5,
		"hearing_sensitivity": 1.0, "smell_sensitivity": 1.0
	})
	sensory_profile = profile

func _register_sensory_listener() -> void:
	var ss = get_node_or_null("/root/SensorySystem")
	if ss != null:
		_sensory_listener_id = get_instance_id()
		ss.register_listener(
			get_instance_id(),
			global_position,
			sensory_profile["hearing_range"],
			sensory_profile["smell_range"],
			sensory_profile.get("hearing_sensitivity", 1.0),
			sensory_profile.get("smell_sensitivity", 1.0),
			0.1, 0.1, 1.0, 1.0,
			zombie_type
		)

func _setup_health_bar() -> void:
	_hp_bar = WorldHealthBar.attach(self, 2.2, Color(1, 0.2, 0.2), 1.3)

func _setup_warn_ring() -> void:
	_warn_ring = MeshInstance3D.new()
	var torus = TorusMesh.new()
	torus.inner_radius = attack_range * 0.8
	torus.outer_radius = attack_range
	torus.rings = 16
	torus.ring_segments = 6
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(1, 0.2, 0.2)
	mat.emission_enabled = true
	mat.emission = Color(1, 0.2, 0.2)
	mat.emission_energy_multiplier = 0.85
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	torus.material = mat
	_warn_ring.mesh = torus
	_warn_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_warn_ring.visibility_range_end = 60.0
	_warn_ring.position = Vector3(0, 0.08, 0)
	_warn_ring.visible = false
	add_child(_warn_ring)

func _setup_boss_ring() -> void:
	var ring = MeshInstance3D.new()
	var torus = TorusMesh.new()
	torus.inner_radius = 1.05
	torus.outer_radius = 1.24
	torus.rings = 20
	torus.ring_segments = 6
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(1, 0.5, 0.1)
	mat.emission_enabled = true
	mat.emission = Color(1, 0.5, 0.1)
	mat.emission_energy_multiplier = 0.85
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	torus.material = mat
	ring.mesh = torus
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.visibility_range_end = 60.0
	ring.position = Vector3(0, 0.06, 0)
	add_child(ring)
	_boss_ring_mat = mat

static var _enemy_detail_normal_tex: NoiseTexture2D = null

static func get_enemy_detail_normal() -> NoiseTexture2D:
	if _enemy_detail_normal_tex != null:
		return _enemy_detail_normal_tex
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.09
	noise.fractal_octaves = 3
	var tex := NoiseTexture2D.new()
	tex.width = 128
	tex.height = 128
	tex.as_normal_map = true
	tex.bump_strength = 2.8
	tex.noise = noise
	_enemy_detail_normal_tex = tex
	return _enemy_detail_normal_tex

func _get_enemy_detail_normal() -> NoiseTexture2D:
	return get_enemy_detail_normal()

func _apply_pbr_detail(mat: StandardMaterial3D) -> void:
	if mat == null:
		return
	mat.normal_enabled = true
	mat.normal_texture = _get_enemy_detail_normal()
	mat.normal_scale = 0.4
	mat.rim_enabled = true
	mat.rim = 0.25
	mat.rim_tint = 0.5
	match zombie_type:
		"bloater", "bloated_drowned":
			mat.emission_enabled = true
			mat.emission = Color(0.35, 0.85, 0.25)
			mat.emission_energy_multiplier = 0.35
		"welder_zombie":
			mat.emission_enabled = true
			mat.emission = Palette.PRIMARY
			mat.emission_energy_multiplier = 0.45
		"irradiated_mutant", "hazmat_worker":
			mat.emission_enabled = true
			mat.emission = Color(0.55, 0.95, 0.2)
			mat.emission_energy_multiplier = 0.4
		"tank", "hulk", "hulk_mutant":
			mat.metallic = max(mat.metallic, 0.45)
			mat.emission_enabled = true
			mat.emission = Palette.WARNING
			mat.emission_energy_multiplier = 0.25

func _exit_tree() -> void:
	if _sensory_listener_id >= 0:
		var ss = get_node_or_null("/root/SensorySystem")
		if ss != null and ss.has_method("unregister_listener"):
			ss.unregister_listener(_sensory_listener_id)
		_sensory_listener_id = -1

func _setup_mesh() -> void:
	var custom_glb := "res://assets/models/custom/zombie_%s.glb" % zombie_type
	var model_res := CharacterModelLoader.try_attach_glb(self, custom_glb)
	if not model_res.get("loaded", false):
		model_res = CharacterModelLoader.try_attach_glb(self, "res://assets/models/custom/zombie_generic.glb")
	if model_res.get("loaded", false):
		_custom_model_root = model_res.get("root") as Node3D
		_anim_player = model_res.get("anim_player") as AnimationPlayer
		var prim_mesh = find_child("MeshInstance3D", false, false) as Node3D
		if prim_mesh != null:
			prim_mesh.visible = false
		CharacterModelLoader.play_anim(_anim_player, ["idle", "Idle"])
		return
	# Will be set up by RegionBuilder when spawning
	_mesh_node = find_child("MeshInstance3D", true, false) as MeshInstance3D
	if _mesh_node == null:
		# Create default mesh if none exists
		var mesh_mi = MeshInstance3D.new()
		var capsule = CapsuleMesh.new()
		capsule.radius = 0.4
		capsule.height = 1.6
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.5, 0.3, 0.2)
		mat.roughness = 0.7
		_apply_pbr_detail(mat)
		capsule.material = mat
		mesh_mi.mesh = capsule
		mesh_mi.name = "MeshInstance3D"
		mesh_mi.position = Vector3(0, 0.9, 0)
		add_child(mesh_mi)
		_mesh_node = mesh_mi
	elif _mesh_node.material_override is StandardMaterial3D:
		_apply_pbr_detail(_mesh_node.material_override as StandardMaterial3D)
	elif _mesh_node.mesh != null and _mesh_node.mesh.get_surface_count() > 0:
		var surf_mat := _mesh_node.mesh.surface_get_material(0)
		if surf_mat is StandardMaterial3D:
			_apply_pbr_detail(surf_mat as StandardMaterial3D)

func _physics_process(delta: float) -> void:
	_update_sensory_state(delta)
	_update_state_machine(delta)
	_update_horde_behavior(delta)
	_update_timers(delta)
	_update_visuals(delta)
	_physics_movement(delta)

func _update_sensory_state(delta: float) -> void:
	if _los_check_timer > 0.0:
		_los_check_timer = maxf(0.0, _los_check_timer - delta)
	# Update sensory listener position & sync alert state without per-tick Dictionary duplication
	var ss = get_node_or_null("/root/SensorySystem")
	if ss != null and _sensory_listener_id >= 0:
		ss.update_listener(_sensory_listener_id, global_position)
		var alert_state_ss: int = ss.get_listener_alert_state(_sensory_listener_id)
		if alert_state_ss > alert_state:
			_set_alert_state(alert_state_ss)
			_suspicion_level = max(_suspicion_level, 0.5)
	
	# Update suspicion decay
	if _suspicion_level > 0.0:
		_suspicion_level = max(0.0, _suspicion_level - _suspicion_decay_rate * delta)
	
	# Update alert state decay
	if alert_state > AlertState.UNAWARE and not is_aggroed:
		# Decay alert state over time if not in combat
		if current_state != ZombieState.COMBAT and current_state != ZombieState.CHASE:
			# Decay suspicion faster when not aggroed
			_suspicion_level = max(0.0, _suspicion_level - _alert_decay_rate * delta)
			
			if _suspicion_level < 0.15 and alert_state > AlertState.UNAWARE:
				_set_alert_state(AlertState.UNAWARE)
			elif _suspicion_level < 0.4 and alert_state > AlertState.SUSPICIOUS:
				_set_alert_state(AlertState.SUSPICIOUS)

func _update_state_machine(delta: float) -> void:
	match current_state:
		ZombieState.IDLE:
			_state_idle(delta)
		ZombieState.WANDER:
			_state_wander(delta)
		ZombieState.INVESTIGATE:
			_state_investigate(delta)
		ZombieState.CHASE:
			_state_chase(delta)
		ZombieState.ATTACK:
			_state_attack(delta)
		ZombieState.FLEE:
			_state_flee(delta)
		ZombieState.STAGGER:
			_state_stagger(delta)
		ZombieState.DEAD:
			_state_dead(delta)

func _state_idle(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	if _check_player_detection():
		return
	_idle_timer += delta
	
	# Transition to wander
	if _idle_timer > _rng.randf_range(2.0, 5.0):
		_set_state(ZombieState.WANDER)

func _state_wander(delta: float) -> void:
	_wander_timer -= delta
	
	if _wander_timer <= 0.0:
		_pick_new_wander_target()
	
	var to_target = _wander_target - global_position
	to_target.y = 0.0
	
	if to_target.length() < 1.0:
		velocity.x = 0.0
		velocity.z = 0.0
		_set_state(ZombieState.IDLE)
		return
	
	var dir = to_target.normalized()
	velocity.x = dir.x * move_speed * 0.5
	velocity.z = dir.z * move_speed * 0.5
	
	# Check for player detection
	_check_player_detection()

func _state_investigate(delta: float) -> void:
	var to_target = _last_known_player_pos - global_position
	to_target.y = 0.0
	
	if to_target.length() < 2.0:
		velocity.x = 0.0
		velocity.z = 0.0
		# Reached investigation point
		if _investigation_timer <= 0.0:
			_set_state(ZombieState.IDLE)
		return
	
	var dir = to_target.normalized()
	velocity.x = dir.x * move_speed * 0.8
	velocity.z = dir.z * move_speed * 0.8
	
	# Look at target
	var target_angle = atan2(dir.x, dir.z)
	rotation.y = lerp_angle(rotation.y, target_angle, 8.0 * delta)
	
	# Check if player detected during investigation
	if _check_player_detection():
		_set_state(ZombieState.CHASE)

func _state_chase(delta: float) -> void:
	if _exploder_armed:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var player = _get_player()
	if player == null:
		velocity.x = 0.0
		velocity.z = 0.0
		_set_state(ZombieState.INVESTIGATE)
		return
	
	var to_player = player.global_position - global_position
	var dist = to_player.length()
	
	if is_ranged and dist <= 9.5 and dist >= 2.2:
		var aim_dir: Vector3 = to_player.normalized()
		aim_dir.y = 0.0
		rotation.y = lerp_angle(rotation.y, atan2(aim_dir.x, aim_dir.z), 12.0 * delta)
		velocity.x = 0.0
		velocity.z = 0.0
		if _attack_timer <= 0.0:
			_attack_timer = maxf(attack_cooldown, 1.6)
			var wp_r = get_node_or_null("/root/WorldProgression")
			var bolt_dmg: float = attack_damage * (1.5 if (wp_r != null and wp_r.hazard_mode) else 1.0)
			EnemyBolt.spawn(get_parent(), global_position, aim_dir, bolt_dmg)
			var audio_r = get_node_or_null("/root/AudioManager")
			if audio_r != null:
				audio_r.play_cue("laser")
		return

	if is_boss and (_boss_enraged or _boss_phase3_triggered) and _boss_special_cooldown <= 0.0 and dist <= 11.0:
		var phase_num: int = 3 if _boss_phase3_triggered else 2
		_boss_special_cooldown = 5.5 if phase_num >= 3 else 7.5
		BOSS_BEHAVIORS.trigger_periodic_special(self, player, phase_num)

	if is_exploder and not _exploder_armed and dist <= 2.3:
		_arm_exploder()
		return

	if dist <= attack_range + 0.5:
		velocity.x = 0.0
		velocity.z = 0.0
		_set_state(ZombieState.ATTACK)
		return
	
	if dist > aggro_range * 1.5:
		is_aggroed = false
		_was_aggroed = false
		velocity.x = 0.0
		velocity.z = 0.0
		_set_state(ZombieState.INVESTIGATE)
		return
	
	var dir = (player.global_position - global_position).normalized()
	dir.y = 0.0
	
	velocity.x = dir.x * move_speed
	velocity.z = dir.z * move_speed
	
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 12.0 * delta)
	
	# Horde coordination
	if horde_id >= 0:
		_coordinate_with_horde(delta)

func _state_attack(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	if _attack_timer > 0.0:
		if _warn_ring != null:
			_warn_ring.visible = (_attack_timer <= 0.35)
		return
	
	var player = _get_player()
	if player == null:
		if _warn_ring != null:
			_warn_ring.visible = false
		_set_state(ZombieState.CHASE)
		return
	
	var dist = global_position.distance_to(player.global_position)
	if dist > attack_range + 0.5:
		if _warn_ring != null:
			_warn_ring.visible = false
		_set_state(ZombieState.CHASE)
		return
	
	# Face player
	var dir = (player.global_position - global_position).normalized()
	dir.y = 0.0
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 15.0 * delta)
	
	# Perform attack
	if is_exploder:
		_arm_exploder()
		return
	if is_boss and (_boss_enraged or _boss_phase3_triggered) and _boss_special_cooldown <= 0.0:
		var phase_num: int = 3 if _boss_phase3_triggered else 2
		_boss_special_cooldown = 5.5 if phase_num >= 3 else 7.5
		BOSS_BEHAVIORS.trigger_periodic_special(self, player, phase_num)
	if _warn_ring != null:
		_warn_ring.visible = false
	_attack_timer = attack_cooldown
	_perform_attack()

func _state_flee(_delta: float) -> void:
	# Flee from player
	var player = _get_player()
	if player == null:
		velocity.x = 0.0
		velocity.z = 0.0
		_set_state(ZombieState.IDLE)
		return
	
	var dir = (global_position - player.global_position).normalized()
	dir.y = 0.0
	
	velocity.x = dir.x * move_speed * 1.5
	velocity.z = dir.z * move_speed * 1.5
	
	# Check if safe distance reached
	if global_position.distance_to(player.global_position) > aggro_range * 2.0:
		velocity.x = 0.0
		velocity.z = 0.0
		_set_state(ZombieState.IDLE)

func _state_stagger(_delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	if _stagger_timer > 0.0:
		return
	
	_set_state(ZombieState.IDLE)

func _state_dead(delta: float) -> void:
	# Dead state - just wait for cleanup
	pass

func get_effective_aggro_range() -> float:
	if not is_inside_tree():
		return aggro_range
	var dnc = get_node_or_null("/root/DayNightCycle")
	if dnc != null and dnc.has_method("is_night") and dnc.is_night():
		return aggro_range * 1.25
	return aggro_range

func _check_player_detection() -> bool:
	var player = _get_player()
	if player == null:
		is_aggroed = false
		return false
	
	var dist = global_position.distance_to(player.global_position)
	if dist > get_effective_aggro_range():
		if current_state != ZombieState.CHASE and current_state != ZombieState.ATTACK:
			is_aggroed = false
			_was_aggroed = false
		return false
	
	# Check line of sight (staggered 0.15s raycasts; exclude self and player collider)
	var world_3d = get_world_3d()
	if world_3d != null and world_3d.direct_space_state != null:
		if _los_check_timer <= 0.0:
			_los_check_timer = 0.15 + _rng.randf_range(0.0, 0.05)
			var query = PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.5, 0), player.global_position + Vector3(0, 1.5, 0))
			var excludes: Array[RID] = [get_rid()]
			if player is CollisionObject3D:
				excludes.append((player as CollisionObject3D).get_rid())
			query.exclude = excludes
			var result = world_3d.direct_space_state.intersect_ray(query)
			_last_los_blocked = bool(result and result.get("collider") != player)
		if _last_los_blocked:
			return false  # Blocked by geometry
	
	# Detected!
	_last_known_player_pos = player.global_position
	_suspicion_level = 1.0
	is_aggroed = true
	if not _was_aggroed:
		_was_aggroed = true
		_spawn_alert_cue()
	_set_alert_state(AlertState.COMBAT)
	
	if current_state != ZombieState.COMBAT and current_state != ZombieState.CHASE:
		_set_state(ZombieState.CHASE)
	
	return true

func _spawn_alert_cue() -> void:
	var parent: Node = get_parent()
	if parent == null or not is_inside_tree():
		return
	var lbl: Label3D = Label3D.new()
	lbl.name = "AlertBillboard"
	lbl.text = "!"
	lbl.font_size = 52
	lbl.outline_size = 8
	lbl.modulate = Palette.DANGER
	lbl.outline_modulate = Palette.BG
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.shaded = false
	parent.add_child(lbl)
	lbl.global_position = global_position + Vector3(0, 2.3, 0)
	lbl.scale = Vector3(0.5, 0.5, 0.5)
	var t: Tween = lbl.create_tween()
	t.tween_property(lbl, "scale", Vector3(1.25, 1.25, 1.25), 0.10)
	t.tween_property(lbl, "position:y", lbl.position.y + 0.45, 0.35)
	t.parallel().tween_property(lbl, "modulate:a", 0.0, 0.35)
	t.tween_callback(lbl.queue_free)
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("deflect", 0.16)

func _coordinate_with_horde(delta: float) -> void:
	_horde_update_timer -= delta
	if _horde_update_timer <= 0.0:
		_horde_update_timer = 0.5
		
		var hd = get_node_or_null("/root/ZombieHordeDirector")
		if hd != null:
			var horde_info = hd.get_horde_info(horde_id) if hd.has_method("get_horde_info") else null
			if horde_info:
				horde_target = horde_info.get("target", Vector3.ZERO)
				horde_formation_offset = horde_info.get("formation_offset", Vector3.ZERO)
				
				# Adjust position based on horde formation
				if horde_role == "follower" and horde_target != Vector3.ZERO:
					var formation_pos = horde_target + horde_formation_offset
					var to_formation = formation_pos - global_position
					if to_formation.length() > 3.0:
						# Adjust movement to maintain formation
						pass

func _perform_attack() -> void:
	var player = _get_player()
	if player == null or not player.has_method("take_damage"):
		return
	
	var damage = attack_damage
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null and wp.hazard_mode:
		damage *= 1.5
	
	# Apply damage & outward knockback impulse
	var push_vec: Vector3 = player.global_position - global_position
	push_vec.y = 0.0
	var knockback: Vector3 = (push_vec.normalized() if push_vec.length_squared() > 0.001 else Vector3.FORWARD) * 4.0
	player.take_damage(damage, knockback)
	
	# Infection chance on enemy melee bite
	if _rng.randf() < 0.15:
		var inf = get_node_or_null("/root/InfectionSystem")
		if inf != null and inf.has_method("on_zombie_bite"):
			inf.on_zombie_bite(zombie_type)
	
	# Attack effects
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play_cue("zombie_attack")
	
	# Hit feedback
	if _mesh_node != null:
		var tween = create_tween()
		tween.tween_property(_mesh_node, "scale", Vector3(1.1, 0.9, 1.1), 0.05)
		tween.tween_property(_mesh_node, "scale", Vector3.ONE, 0.1)

func _attack_player(player: Node3D) -> void:
	# Called from animation or direct
	_perform_attack()

func _check_stuck() -> bool:
	_stuck_check_timer -= 1/60.0  # Approximate delta
	if _stuck_check_timer <= 0.0:
		_stuck_check_timer = 1.0
		var moved = (global_position - _stuck_position).length()
		if moved < 0.1:
			return true
		_stuck_position = global_position
	return false

func _get_player() -> Node3D:
	if not is_inside_tree() or get_tree() == null:
		return null
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0 and is_instance_valid(players[0]):
		return players[0] as Node3D
	return null

func _pick_new_wander_target() -> void:
	_wander_timer = _rng.randf_range(3.0, 8.0)
	var angle = _rng.randf() * TAU
	var dist = _rng.randf_range(5.0, patrol_radius)
	_wander_target = _spawn_origin + Vector3(cos(angle), 0, sin(angle)) * dist
	var parent_node = get_parent()
	if parent_node != null and parent_node.get("arena_bounds") is Rect2:
		var ab: Rect2 = parent_node.get("arena_bounds")
		_wander_target.x = clampf(_wander_target.x, ab.position.x + 1.0, ab.end.x - 1.0)
		_wander_target.z = clampf(_wander_target.z, ab.position.y + 1.0, ab.end.y - 1.0)
	
	# Ensure target is on navmesh/ground
	var w3d := get_world_3d()
	if w3d != null and w3d.direct_space_state != null:
		var query = PhysicsRayQueryParameters3D.create(_wander_target + Vector3(0, 10, 0), _wander_target - Vector3(0, 20, 0))
		var result = w3d.direct_space_state.intersect_ray(query)
		if result:
			_wander_target = result.position

func _set_state(new_state: int) -> void:
	if new_state == current_state:
		return
	
	previous_state = current_state
	current_state = new_state
	
	# State entry actions
	match new_state:
		ZombieState.IDLE:
			_idle_timer = 0.0
		ZombieState.WANDER:
			_pick_new_wander_target()
		ZombieState.INVESTIGATE:
			_investigation_timer = 5.0
			investigation_started.emit(_last_known_player_pos)
		ZombieState.CHASE:
			_was_aggroed = true
		ZombieState.ATTACK:
			_attack_timer = 0.0
		ZombieState.STAGGER:
			_stagger_timer = maxf(_stagger_timer, 0.3)
		ZombieState.FLEE:
			pass
		ZombieState.DEAD:
			pass

func _set_alert_state(new_state: int) -> void:
	if new_state == alert_state:
		return
	
	var old_state = alert_state
	alert_state = new_state
	alert_state_changed.emit(new_state, old_state)
	
	# Visual feedback
	if _warn_ring != null:
		match new_state:
			AlertState.UNAWARE:
				_warn_ring.visible = false
			AlertState.SUSPICIOUS:
				_warn_ring.visible = true
				_warn_ring.material_override = get_warn_material(AlertState.SUSPICIOUS)
			AlertState.ALERT:
				_warn_ring.visible = true
				_warn_ring.material_override = get_warn_material(AlertState.ALERT)
			AlertState.COMBAT:
				_warn_ring.visible = true
				_warn_ring.material_override = get_warn_material(AlertState.COMBAT)

static var _warn_mat_cache: Dictionary = {}

static func get_warn_material(state_key: int) -> StandardMaterial3D:
	if _warn_mat_cache.has(state_key):
		return _warn_mat_cache[state_key] as StandardMaterial3D
	var col := Color(1, 0, 0)
	if state_key == AlertState.SUSPICIOUS:
		col = Color(1, 1, 0)
	elif state_key == AlertState.ALERT:
		col = Color(1, 0.5, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 0.85
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_warn_mat_cache[state_key] = mat
	return mat

func _update_timers(delta: float) -> void:
	if _attack_timer > 0.0:
		_attack_timer -= delta
	if _stagger_timer > 0.0:
		_stagger_timer -= delta
	if _stunned_timer > 0.0:
		_stunned_timer -= delta
	if _investigation_timer > 0.0:
		_investigation_timer -= delta
	if _stuck_check_timer > 0.0:
		_stuck_check_timer -= delta
	if _invulnerable_timer > 0.0:
		_invulnerable_timer -= delta
	if _corrosion_timer > 0.0:
		_corrosion_timer -= delta
	if _boss_special_cooldown > 0.0:
		_boss_special_cooldown -= delta
	if _knockback_velocity.length() > 0.0:
		_knockback_velocity = _knockback_velocity.lerp(Vector3.ZERO, delta * 5.0)
	if _burn_timer > 0.0 and current_health > 0.0 and current_state != ZombieState.DEAD:
		_burn_timer -= delta
		_burn_tick_accum += delta
		if _burn_tick_accum >= 0.5:
			_burn_tick_accum = 0.0
			current_health = max(0.0, current_health - _burn_dps * 0.5)
			if _hp_bar != null:
				_hp_bar.set_ratio(current_health / max(max_health, 1.0))
			DebrisBurst.spawn(get_parent(), global_position + Vector3(0, 0.8, 0), Palette.PRIMARY, 3, 1.5, 0.3)
			_check_boss_phases()
			if current_health <= 0.0:
				_die()

func _trigger_overload() -> void:
	if current_health <= 0.0 or current_state == ZombieState.DEAD:
		return
	_burn_timer = 0.0
	current_health = max(0.0, current_health - 35.0)
	if _hp_bar != null:
		_hp_bar.set_ratio(current_health / max(max_health, 1.0))
	DebrisBurst.spawn(get_parent(), global_position + Vector3(0, 0.8, 0), Palette.INFO, 10, 4.5, 0.65)
	FloatingText.spawn(get_parent(), global_position + Vector3(0, 2.3, 0), "OVERLOAD! -35", Palette.ACCENT, 38)
	_check_boss_phases()
	if current_health <= 0.0:
		_die()

func apply_burn(dps: float = 8.0, duration: float = 2.5) -> void:
	if current_health <= 0.0 or current_state == ZombieState.DEAD:
		return
	if _stagger_timer > 0.0:
		_trigger_overload()
		return
	_burn_dps = max(_burn_dps, dps)
	_burn_timer = max(_burn_timer, duration)
	FloatingText.spawn(get_parent(), global_position + Vector3(0, 2.0, 0), "BURN!", Palette.PRIMARY, 28)

func apply_corrosion(duration: float = 4.0) -> void:
	if current_health <= 0.0 or current_state == ZombieState.DEAD:
		return
	_corrosion_timer = max(_corrosion_timer, duration)
	FloatingText.spawn(get_parent(), global_position + Vector3(0, 2.2, 0), "CORRODED!", Color(0.55, 0.95, 0.2), 28)

func _update_visuals(delta: float) -> void:
	if _anim_player != null:
		match current_state:
			ZombieState.DEAD:
				CharacterModelLoader.play_anim(_anim_player, ["death", "die", "Death"])
			ZombieState.ATTACK, ZombieState.COMBAT:
				CharacterModelLoader.play_anim(_anim_player, ["attack", "Attack"])
			ZombieState.CHASE:
				CharacterModelLoader.play_anim(_anim_player, ["run", "chase", "walk", "Run", "Walk"])
			ZombieState.WANDER, ZombieState.INVESTIGATE:
				CharacterModelLoader.play_anim(_anim_player, ["walk", "Walk"])
			_:
				CharacterModelLoader.play_anim(_anim_player, ["idle", "Idle"])

	# Update health bar
	if _hp_bar != null:
		_hp_bar.set_ratio(current_health / max_health)
	
	# Update warn ring (cached static material, zero per-frame allocation)
	if _warn_ring != null and _warn_ring.visible and alert_state in [AlertState.SUSPICIOUS, AlertState.ALERT, AlertState.COMBAT]:
		var expected_mat: StandardMaterial3D = get_warn_material(alert_state)
		if _warn_ring.material_override != expected_mat:
			_warn_ring.material_override = expected_mat
	
	# Boss ring pulse
	if is_boss and _boss_ring_mat != null:
		var pulse = 0.7 + 0.3 * sin(Time.get_ticks_msec() * 0.01)
		_boss_ring_mat.emission_energy_multiplier = 0.7 + 0.3 * sin(Time.get_ticks_msec() * 0.01)
	
	# Footstep sounds
	_footstep_timer -= delta
	if _footstep_timer <= 0.0 and current_state in [ZombieState.WANDER, ZombieState.CHASE]:
		_footstep_timer = _footstep_interval
		var ss = get_node_or_null("/root/SensorySystem")
		if ss != null:
			ss.emit_sound_raw(global_position, 0.2, 5.0, "low", "zombie_footstep")

func _physics_movement(delta: float) -> void:
	# Apply knockback
	if _knockback_velocity.length() > 0.0:
		velocity += _knockback_velocity
	
	# Gravity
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

# Damage System

func get_status_tags() -> String:
	var tags: Array[String] = []
	if _burn_timer > 0.0:
		tags.append("[BURN]")
	if _stagger_timer > 0.0:
		tags.append("[SHOCK]")
	if _corrosion_timer > 0.0:
		tags.append("[CORR]")
	return " ".join(tags)

func apply_shock(duration: float = 0.9) -> void:
	if current_health <= 0.0 or current_state == ZombieState.DEAD:
		return
	if _burn_timer > 0.0:
		_trigger_overload()
		return
	if _corrosion_timer > 0.0:
		_trigger_acid_arc()
		return
	_stagger_timer = max(_stagger_timer, duration)
	_set_state(ZombieState.STAGGER)
	FloatingText.spawn(get_parent(), global_position + Vector3(0, 2.0, 0), "SHOCKED!", Palette.INFO, 30)

func _trigger_acid_arc() -> void:
	_corrosion_timer = 0.0
	FloatingText.spawn(get_parent(), global_position + Vector3(0, 2.4, 0), "ACID ARC!", Palette.INFO, 38)
	DebrisBurst.spawn(get_parent(), global_position + Vector3(0, 0.8, 0), Palette.INFO, 12, 5.0, 0.5)
	var audio_arc = get_node_or_null("/root/AudioManager")
	if audio_arc != null:
		audio_arc.play_cue("overload")
	var tree := get_tree()
	var hit_cnt: int = 0
	if tree != null:
		for e in tree.get_nodes_in_group("enemy"):
			if e is Node3D and is_instance_valid(e) and e != self and e.global_position.distance_to(global_position) <= 3.5:
				if e.has_method("hit"):
					e.hit(24.0, 6, Vector3.ZERO)
					hit_cnt += 1
					if hit_cnt >= 2:
						break
	hit(24.0, 6, Vector3.ZERO)

func hit(damage: float, attacker_hardness: int = 1, knockback: Vector3 = Vector3.ZERO) -> Dictionary:
	if current_health <= 0.0 or current_state == ZombieState.DEAD:
		return {"success": false, "destroyed": true}
	if _invulnerable_timer > 0.0:
		return {"success": false, "deflected": true}
	
	if attacker_hardness < hardness_tier:
		# Deflection
		_play_deflect_effect()
		return {"success": false, "deflected": true, "required_tier": hardness_tier}
	
	var eff_dmg: float = damage * (1.25 if _corrosion_timer > 0.0 else 1.0)
	current_health = max(0.0, current_health - eff_dmg)
	_last_damage_time = Time.get_ticks_msec()
	_last_hit_direction = -knockback.normalized() if knockback != Vector3.ZERO else Vector3.ZERO
	
	if _hp_bar != null:
		_hp_bar.set_ratio(current_health / max(max_health, 1.0))
	
	# Stagger chance (non-bosses stagger on heavy hits or knockback; bosses resist full stagger)
	var did_stagger := false
	if not is_boss and current_health > 0.0 and (eff_dmg >= 45.0 or knockback.length() >= 8.0 or randf() < 0.3):
		_stagger_timer = max(_stagger_timer, 0.45 if (eff_dmg >= 45.0 or knockback.length() >= 8.0) else 0.3)
		_set_state(ZombieState.STAGGER)
		did_stagger = true
	
	# Knockback (clamped to arena-safe speed)
	if knockback != Vector3.ZERO:
		_knockback_velocity = knockback.limit_length(14.0)
	
	# Aggro (do not overwrite first-hit stagger)
	if not is_aggroed:
		is_aggroed = true
		if not _was_aggroed:
			_was_aggroed = true
			_spawn_alert_cue()
		_set_alert_state(AlertState.COMBAT)
		if not did_stagger:
			_set_state(ZombieState.CHASE)
	
	# Visual feedback
	_play_hit_effect()
	_check_boss_phases()
	
	if current_health <= 0.0:
		_die()
		return {"success": true, "destroyed": true, "health": 0.0}
	
	return {"success": true, "destroyed": false, "health": current_health}

const BOSS_BEHAVIORS := preload("res://scripts/combat/EnemyBossBehaviors.gd")

func _check_boss_phases() -> void:
	if not is_boss or current_health <= 0.0:
		return
	var phase: int = BOSS_BEHAVIORS.get_boss_phase(current_health, max_health)
	if not _boss_enraged and phase >= 2:
		_boss_enraged = true
		_enraged = true
		move_speed *= 1.22
		_boss_special_cooldown = 7.5
		if _boss_ring_mat != null:
			_boss_ring_mat.albedo_color = Palette.DANGER
			_boss_ring_mat.emission = Palette.DANGER
			_boss_ring_mat.emission_energy_multiplier = 1.4
		var audio_boss = get_node_or_null("/root/AudioManager")
		if audio_boss != null:
			audio_boss.play_cue("boss_enrage")
		FloatingText.spawn(get_parent(), global_position + Vector3(0, 2.5, 0), "BOSS ENRAGED!", Palette.DANGER, 44)
		DebrisBurst.spawn(get_parent(), global_position + Vector3(0, 0.4, 0), Palette.DANGER, 14, 5.2, 0.7)
		_trigger_boss_phase2_special(_get_player())
	if not _boss_phase3_triggered and phase >= 3:
		_boss_phase3_triggered = true
		_boss_special_cooldown = 5.5
		BOSS_BEHAVIORS.trigger_phase3_pulse(self, _get_player())

func _arm_exploder() -> void:
	if _exploder_armed or _exploder_detonated:
		return
	_exploder_armed = true
	velocity = Vector3.ZERO
	var parent_node := get_parent()
	if parent_node != null:
		FloatingText.spawn(parent_node, global_position + Vector3(0, 2.1, 0), "DETONATING!", Palette.DANGER, 36)
		BOSS_BEHAVIORS._spawn_telegraph_ring(parent_node, global_position, 3.6, Palette.DANGER, 0.45)
	if is_inside_tree():
		var tw := create_tween()
		tw.tween_interval(0.45)
		tw.tween_callback(func():
			if is_instance_valid(self) and not _exploder_detonated:
				_detonate_exploder(true)
		)
	else:
		_detonate_exploder(true)

func _detonate_exploder(kill_self: bool = true) -> void:
	if _exploder_detonated:
		return
	_exploder_detonated = true
	var parent_node := get_parent()
	var pos := global_position
	if parent_node != null:
		DebrisBurst.spawn(parent_node, pos + Vector3(0, 0.7, 0), Palette.DANGER, 16, 6.2, 0.75)
		FloatingText.spawn(parent_node, pos + Vector3(0, 2.2, 0), "EXPLODER BLAST!", Palette.DANGER, 42)
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("break", 0.08)
	var player := _get_player()
	if player != null and is_instance_valid(player) and player.has_method("take_damage"):
		var delta_vec := player.global_position - pos
		delta_vec.y = 0.0
		if delta_vec.length() <= 3.6:
			var kb_dir := delta_vec.normalized() if delta_vec.length_squared() > 0.001 else Vector3.FORWARD
			player.take_damage(attack_damage * 1.4, kb_dir * 7.5)
	if is_inside_tree():
		for b in get_tree().get_nodes_in_group("breakable"):
			if b is BreakableObject and is_instance_valid(b) and b.global_position.distance_to(pos) <= 3.6:
				b.hit(35.0, maxi(2, hardness_tier))
	if kill_self and current_health > 0.0 and current_state != ZombieState.DEAD:
		current_health = 0.0
		_die()

func _trigger_boss_phase2_special(player_ref: Node3D) -> void:
	if _boss_summoned:
		return
	_boss_summoned = true
	BOSS_BEHAVIORS.trigger_phase2_special(self, player_ref)

func _play_deflect_effect() -> void:
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("deflect", randf_range(0.08, 0.16))
	
	DebrisBurst.spawn(get_parent(), global_position + Vector3(0, 0.7, 0), Palette.PRIMARY, 12, 4.2, 0.28)
	
	var player = _get_player()
	if player != null:
		FloatingText.spawn(get_parent(), global_position + Vector3(0, 1.8, 0), "DEFLECT (T%d)" % hardness_tier, Palette.DANGER, 34)

static var _hit_flash_mat: StandardMaterial3D = null

static func clear_caches() -> void:
	_hit_flash_mat = null
	_enemy_detail_normal_tex = null
	_warn_mat_cache.clear()

func _get_hit_flash_mat() -> StandardMaterial3D:
	if _hit_flash_mat != null:
		return _hit_flash_mat
	var fmat = StandardMaterial3D.new()
	fmat.albedo_color = Color(1, 0.2, 0.2)
	fmat.emission_enabled = true
	fmat.emission = Color(1, 0.2, 0.2)
	fmat.emission_energy_multiplier = 2.0
	_hit_flash_mat = fmat
	return _hit_flash_mat

func _play_hit_effect() -> void:
	if _mesh_node == null:
		return
	
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("hit_metal", 0.1)
	
	# Hit flash
	if _mesh_node != null:
		_mesh_node.material_override = _get_hit_flash_mat()
		
		var tween = create_tween()
		tween.tween_interval(0.1)
		tween.tween_callback(func(): 
			if is_instance_valid(_mesh_node):
				_mesh_node.material_override = null
		)

func _die() -> void:
	current_health = 0.0
	_set_state(ZombieState.DEAD)
	if is_exploder and not _exploder_detonated:
		_detonate_exploder(false)
	
	# Remove from horde
	if horde_id >= 0:
		var hd = get_node_or_null("/root/ZombieHordeDirector")
		if hd != null and hd.has_method("on_zombie_death"):
			hd.on_zombie_death(horde_id, get_instance_id())
	
	# Unregister sensory listener
	var sensory_sys = get_node_or_null("/root/SensorySystem")
	if sensory_sys != null and _sensory_listener_id >= 0:
		sensory_sys.unregister_listener(_sensory_listener_id)
	
	# Death effects
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("break", 0.08)
	
	DebrisBurst.spawn(get_parent(), global_position + Vector3(0, 0.6, 0), Palette.PRIMARY, 10, 4.2, 0.9)
	
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.stat_enemies_defeated += 1
		save.trigger_haptic(36)
	var qs_die = get_node_or_null("/root/QuestSystem")
	if qs_die != null:
		if not qs_die.active_quests.has("side_raider_bounty") and not qs_die.completed_quests.has("side_raider_bounty"):
			qs_die.start_quest("side_raider_bounty")
		if qs_die.active_quests.has("side_raider_bounty"):
			qs_die.advance_objective("side_raider_bounty", "combat")
	
	# Drop loot
	_drop_loot()

	if is_boss:
		var wp_boss = get_node_or_null("/root/WorldProgression")
		if wp_boss != null:
			wp_boss.complete_milestone(wp_boss.current_region, "boss_defeated")
		var fac_boss = get_node_or_null("/root/FactionSystem")
		if fac_boss != null and fac_boss.has_method("adjust_reputation"):
			fac_boss.adjust_reputation("survivors", 10)
		FloatingText.spawn(get_parent(), global_position + Vector3(0, 2.4, 0), "BOSS DEFEATED!", Palette.SUCCESS, 48)
		Engine.time_scale = 0.25
		var tree = get_tree()
		if tree != null:
			var slow_tween = tree.create_tween()
			slow_tween.tween_interval(0.35 * 0.25)
			slow_tween.tween_callback(func():
				Engine.time_scale = 1.0
			)
		if audio != null:
			audio.play("upgrade", 0.05)
		LootPickup.spawn_loot(get_parent(), global_position + Vector3(0, 0.7, 0), "medkit", 1)
	
	enemy_defeated.emit(enemy_name)
	queue_free()

func _update_horde_behavior(_delta: float = 0.0) -> void:
	pass

func _drop_loot() -> void:
	var count = max(1, drop_amount)
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null and wp.hazard_mode:
		count = int(count * 1.5)
	
	for i in range(count):
		var jitter = Vector3(randf_range(-0.9, 0.9), 0.55, randf_range(-0.9, 0.9))
		LootPickup.spawn_loot(get_parent(), global_position + jitter, drop_item_id, 1)
	
	if not bonus_drop_item_id.is_empty() and bonus_drop_amount > 0:
		for i in range(bonus_drop_amount):
			var jitter = Vector3(randf_range(-0.5, 0.5), 0.75, randf_range(-0.5, 0.5))
			LootPickup.spawn_loot(get_parent(), global_position + jitter, bonus_drop_item_id, 1)
	if is_boss:
		LootPickup.spawn_loot(get_parent(), global_position + Vector3(0.0, 0.8, 0.0), "overcharge", 1)
		LootPickup.spawn_loot(get_parent(), global_position + Vector3(0.4, 0.7, -0.3), "scrap_grenade", 2)

func take_damage(damage: float, knockback: Vector3 = Vector3.ZERO) -> void:
	hit(damage, 999, knockback)

func apply_knockback(impulse: Vector3) -> void:
	if is_boss:
		var scaled = impulse * 0.25
		_knockback_velocity = (_knockback_velocity + scaled).limit_length(14.0)
		velocity += scaled
		_stagger_timer = maxf(_stagger_timer, 0.08)
	else:
		var clamped = impulse.limit_length(14.0)
		_knockback_velocity = (_knockback_velocity + clamped).limit_length(14.0)
		velocity += clamped
		_stagger_timer = maxf(_stagger_timer, 0.22)
		if current_state != ZombieState.DEAD:
			_set_state(ZombieState.STAGGER)

# Horde Management

func join_horde(horde_id_new: int, role: String = "member") -> void:
	horde_id = horde_id_new
	horde_role = role

func leave_horde() -> void:
	horde_id = -1
	horde_role = "none"

func set_horde_target(target: Vector3) -> void:
	horde_target = target

# Damage from infection
func apply_infection_damage(amount: float) -> void:
	take_damage(amount)

# Sensory Callbacks (called from SensorySystem)
func on_sound_detected(source: String, position: Vector3, volume: float) -> void:
	_last_known_sound_pos = position
	_suspicion_level = min(1.0, _suspicion_level + volume * 0.5)
	
	if alert_state < AlertState.SUSPICIOUS:
		_set_alert_state(AlertState.SUSPICIOUS)
		_last_known_sound_pos = position

func on_smell_detected(smell_type: String, position: Vector3, intensity: float) -> void:
	_last_known_smell_pos = position
	_suspicion_level = min(1.0, _suspicion_level + intensity * 0.3)
	
	if alert_state < AlertState.SUSPICIOUS:
		_set_alert_state(AlertState.SUSPICIOUS)
		_last_known_smell_pos = position

# Player Detection by Sensory System
func on_player_detected(detection_type: String, confidence: float) -> void:
	_suspicion_level = min(1.0, _suspicion_level + confidence)
	
	if detection_type == "visual" and alert_state < AlertState.COMBAT:
		_set_alert_state(AlertState.COMBAT)
	elif detection_type == "sound" and alert_state < AlertState.ALERT:
		_set_alert_state(AlertState.ALERT)
	elif detection_type == "smell" and alert_state < AlertState.SUSPICIOUS:
		_set_alert_state(AlertState.SUSPICIOUS)

# Serialization
func serialize() -> Dictionary:
	return {
		"zombie_type": zombie_type,
		"current_health": current_health,
		"max_health": max_health,
		"current_state": current_state,
		"alert_state": alert_state,
		"horde_id": horde_id,
		"horde_role": horde_role,
		"suspicion_level": _suspicion_level
	}

func deserialize(data: Dictionary) -> void:
	zombie_type = data.get("zombie_type", zombie_type)
	current_health = data.get("current_health", max_health)
	max_health = data.get("max_health", max_health)
	current_state = data.get("current_state", ZombieState.IDLE)
	alert_state = data.get("alert_state", AlertState.UNAWARE)
	horde_id = data.get("horde_id", -1)
	horde_role = data.get("horde_role", "member")
	_suspicion_level = data.get("suspicion_level", 0.0)
	_apply_zombie_definition()

func get_zombie_type() -> String:
	return zombie_type

func get_sensory_profile() -> Dictionary:
	return sensory_profile.duplicate()

func is_alert() -> bool:
	return alert_state >= AlertState.ALERT

func is_in_combat() -> bool:
	return current_state == ZombieState.COMBAT or current_state == ZombieState.CHASE

func get_threat_level() -> float:
	return _suspicion_level
