class_name EnemyUnit
extends CharacterBody3D

signal enemy_defeated(enemy_name: String)

@export var enemy_name: String = "Scrap Drone"
@export var max_health: float = 75.0
@export var move_speed: float = 3.2
@export var aggro_range: float = 9.0
@export var attack_range: float = 1.9
@export var attack_damage: float = 12.0
@export var attack_cooldown: float = 1.3
@export var drop_item_id: String = "scrap_metal"
@export var drop_amount: int = 3
@export var bonus_drop_item_id: String = ""
@export var bonus_drop_amount: int = 0
@export var is_boss: bool = false
@export var is_ranged: bool = false
@export var is_exploder: bool = false

var current_health: float = 75.0
var _spawn_origin: Vector3 = Vector3.ZERO
var _wander_target: Vector3 = Vector3.ZERO
var _wander_timer: float = 0.0
var _attack_timer: float = 0.0
var _telegraph_timer: float = 0.0
var _stagger_timer: float = 0.0
var _is_telegraphing: bool = false
var _enraged: bool = false
var is_aggroed: bool = false
var _was_aggroed: bool = false
var _mesh_node: MeshInstance3D = null
var _hp_bar: WorldHealthBar = null
var _warn_ring: MeshInstance3D = null
var _boss_ring_mat: StandardMaterial3D = null

func _ready() -> void:
	current_health = max_health
	_spawn_origin = global_position
	_wander_target = _spawn_origin
	_wander_timer = randf_range(1.5, 3.5)
	add_to_group("enemy")
	if is_boss:
		add_to_group("boss")
		_setup_boss_ring()
	if is_ranged:
		attack_range = max(attack_range, 7.5)
		aggro_range = max(aggro_range, 11.5)
	collision_layer = 8
	collision_mask = 1 | 2
	_mesh_node = find_child("MeshInstance3D", true, false) as MeshInstance3D
	_hp_bar = WorldHealthBar.attach(self, 2.2, Palette.DANGER, 1.3)
	_setup_warn_ring()

func _setup_warn_ring() -> void:
	_warn_ring = MeshInstance3D.new()
	var torus = TorusMesh.new()
	torus.inner_radius = attack_range * 0.85
	torus.outer_radius = attack_range
	torus.rings = 18
	torus.ring_segments = 6
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Palette.DANGER
	mat.emission_enabled = true
	mat.emission = Palette.DANGER
	mat.emission_energy_multiplier = 0.85
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	torus.material = mat
	_warn_ring.mesh = torus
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
	mat.albedo_color = Palette.WARNING
	mat.emission_enabled = true
	mat.emission = Palette.WARNING
	mat.emission_energy_multiplier = 0.85
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	torus.material = mat
	ring.mesh = torus
	ring.position = Vector3(0, 0.06, 0)
	add_child(ring)
	_boss_ring_mat = mat

func _physics_process(delta: float) -> void:
	if is_boss and _enraged and _boss_ring_mat != null:
		var p_pulse = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.016)
		_boss_ring_mat.albedo_color = Palette.DANGER
		_boss_ring_mat.emission = Palette.DANGER
		_boss_ring_mat.emission_energy_multiplier = 0.7 + 0.3 * p_pulse
	
	if _attack_timer > 0.0:
		_attack_timer = max(0.0, _attack_timer - delta)
	if _stagger_timer > 0.0:
		_stagger_timer = max(0.0, _stagger_timer - delta)
		velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 18.0 * delta)
		move_and_slide()
		return
	
	if not is_on_floor():
		velocity.y -= 9.8 * delta
	else:
		velocity.y = 0.0
	
	var player = _get_player()
	if player == null:
		is_aggroed = false
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return
	
	var to_player = player.global_position - global_position
	to_player.y = 0.0
	var dist = to_player.length()
	
	if _is_telegraphing:
		is_aggroed = true
		velocity.x = 0.0
		velocity.z = 0.0
		if _warn_ring != null:
			var pulse = 1.0 + 0.14 * sin(Time.get_ticks_msec() * 0.028)
			_warn_ring.scale = Vector3(pulse, 1.0, pulse)
		_telegraph_timer -= delta
		if _telegraph_timer <= 0.0:
			_is_telegraphing = false
			if _warn_ring != null:
				_warn_ring.scale = Vector3.ONE
			_execute_strike(player)
		move_and_slide()
		return
	
	if dist <= attack_range and _attack_timer <= 0.0:
		is_aggroed = true
		_is_telegraphing = true
		_telegraph_timer = 0.35
		_play_telegraph_flash()
		velocity.x = 0.0
		velocity.z = 0.0
	elif dist <= aggro_range and dist > attack_range * 0.85:
		is_aggroed = true
		var dir = to_player.normalized()
		velocity.x = dir.x * move_speed
		velocity.z = dir.z * move_speed
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 8.0 * delta)
	else:
		is_aggroed = false
		# Return toward patrol origin if too far, otherwise wander idle
		var to_home = _spawn_origin - global_position
		to_home.y = 0.0
		if to_home.length() > 4.5:
			_wander_target = _spawn_origin
		
		_wander_timer -= delta
		if _wander_timer <= 0.0:
			_wander_timer = randf_range(2.0, 4.5)
			var offset = Vector3(randf_range(-2.2, 2.2), 0.0, randf_range(-2.2, 2.2))
			_wander_target = _spawn_origin + offset
		
		var to_wander = _wander_target - global_position
		to_wander.y = 0.0
		if to_wander.length() > 0.45:
			var wdir = to_wander.normalized()
			velocity.x = wdir.x * (move_speed * 0.40)
			velocity.z = wdir.z * (move_speed * 0.40)
			rotation.y = lerp_angle(rotation.y, atan2(wdir.x, wdir.z), 4.5 * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, move_speed)
			velocity.z = move_toward(velocity.z, 0.0, move_speed)
		
		if _mesh_node != null:
			_mesh_node.position.y = 0.05 * sin(Time.get_ticks_msec() * 0.004)
	
	if is_aggroed and not _was_aggroed:
		_spawn_alert_cue()
	_was_aggroed = is_aggroed
	
	move_and_slide()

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
	lbl.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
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

func _get_player() -> Node3D:
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0 and is_instance_valid(players[0]):
		return players[0] as Node3D
	return null

func _play_telegraph_flash() -> void:
	if _warn_ring != null:
		_warn_ring.visible = true
	if _mesh_node == null:
		return
	var tween = create_tween()
	tween.tween_property(_mesh_node, "scale", Vector3(1.22, 1.22, 1.22), 0.16)
	tween.tween_property(_mesh_node, "scale", Vector3.ONE, 0.16)

func _execute_strike(player: Node3D) -> void:
	if _warn_ring != null:
		_warn_ring.visible = false
	_attack_timer = attack_cooldown
	if player != null and is_instance_valid(player):
		var wp = get_node_or_null("/root/WorldProgression")
		var eff_dmg: float = attack_damage * (1.5 if (wp != null and wp.hazard_mode) else 1.0)
		if is_exploder:
			var pos: Vector3 = global_position
			var parent: Node = get_parent()
			DebrisBurst.spawn(parent, pos + Vector3(0, 0.6, 0), Palette.PRIMARY, 14, 5.2, 0.85)
			FloatingText.spawn(parent, pos + Vector3(0, 1.8, 0), "DRONE BOOM!", Palette.DANGER, 42)
			if pos.distance_to(player.global_position) <= 4.2 and player.has_method("take_damage"):
				player.take_damage(eff_dmg)
			for b in get_tree().get_nodes_in_group("breakable"):
				if b is BreakableObject and is_instance_valid(b) and pos.distance_to(b.global_position) <= 4.2:
					b.hit(100.0, 4)
			queue_free()
			return
		if is_ranged:
			var aim: Vector3 = player.global_position - global_position
			aim.y = 0.0
			if aim.length_squared() > 0.001:
				EnemyBolt.spawn(get_parent(), global_position, aim.normalized(), eff_dmg)
				var audio_r = get_node_or_null("/root/AudioManager")
				if audio_r != null:
					audio_r.play_cue("laser")
		else:
			var dist = global_position.distance_to(player.global_position)
			if dist <= attack_range + 0.6 and player.has_method("take_damage"):
				player.take_damage(eff_dmg)

func apply_knockback(impulse: Vector3) -> void:
	if is_boss:
		velocity += impulse * 0.25
		_stagger_timer = max(_stagger_timer, 0.08)
	else:
		velocity += impulse
		_stagger_timer = max(_stagger_timer, 0.22)

func hit(damage: float, _attacker_hardness: int) -> Dictionary:
	current_health = max(0.0, current_health - damage)
	if not is_boss and current_health > 0.0:
		_stagger_timer = 0.14
		if _is_telegraphing:
			_is_telegraphing = false
			if _warn_ring != null:
				_warn_ring.visible = false
				_warn_ring.scale = Vector3.ONE
	if is_boss and not _enraged and current_health > 0.0 and current_health <= max_health * 0.5:
		_enraged = true
		move_speed *= 1.35
		attack_cooldown *= 0.65
		FloatingText.spawn(get_parent(), global_position + Vector3(0, 2.3, 0), "PHASE 2: ENRAGED!", Palette.DANGER, 44)
		DebrisBurst.spawn(get_parent(), global_position + Vector3(0, 1.2, 0), Palette.DANGER, 14, 5.0, 0.8)
		var audio_e = get_node_or_null("/root/AudioManager")
		if audio_e != null:
			audio_e.play_cue("boss_enrage")
	if _hp_bar != null:
		_hp_bar.set_ratio(current_health / max(max_health, 1.0))
	var audio = get_node_or_null("/root/AudioManager")
	FloatingText.spawn(get_parent(), global_position + Vector3(0, 1.8, 0), "-%d" % int(damage), Palette.TEXT, 40)
	
	DebrisBurst.spawn(get_parent(), global_position + Vector3(0, 0.8, 0), Palette.DANGER, 5, 3.0, 0.45)
	
	# Apply directional knockback impulse away from player + hit squash
	var player = _get_player()
	if player != null:
		var push = global_position - player.global_position
		push.y = 0.0
		if push.length_squared() > 0.001:
			var kb_mag = 2.0 if is_boss else (4.5 + float(_attacker_hardness) * 0.7)
			apply_knockback(push.normalized() * kb_mag)
	if _mesh_node != null:
		var fmat = StandardMaterial3D.new()
		fmat.albedo_color = Palette.TEXT
		fmat.emission_enabled = true
		fmat.emission = Palette.DANGER
		fmat.emission_energy_multiplier = 0.85
		_mesh_node.material_override = fmat
		var t = create_tween()
		t.tween_property(_mesh_node, "scale", Vector3(1.18, 0.85, 1.18), 0.05)
		t.tween_property(_mesh_node, "scale", Vector3.ONE, 0.08)
		t.tween_callback(func():
			if is_instance_valid(_mesh_node):
				_mesh_node.material_override = null
		)
	
	if current_health <= 0.0:
		is_aggroed = false
		if audio != null:
			audio.play("break", 0.08)
		DebrisBurst.spawn(get_parent(), global_position + Vector3(0, 0.7, 0), Palette.PRIMARY, 12, 4.5, 0.9)
		var save = get_node_or_null("/root/SaveSystem")
		if save != null:
			save.stat_enemies_defeated += 1
		if is_boss:
			var wp = get_node_or_null("/root/WorldProgression")
			if wp != null:
				wp.complete_milestone(wp.current_region, "boss_defeated")
			FloatingText.spawn(get_parent(), global_position + Vector3(0, 2.4, 0), "BOSS DEFEATED!", Palette.SUCCESS, 48)
			Engine.time_scale = 0.25
			var tree = get_tree()
			if tree != null:
				var tween = tree.create_tween()
				tween.tween_interval(0.35 * 0.25)
				tween.tween_callback(func():
					Engine.time_scale = 1.0
				)
			if audio != null:
				audio.play("upgrade", 0.05)
		_drop_loot()
		enemy_defeated.emit(enemy_name)
		queue_free()
		return {"success": true, "destroyed": true, "enemy": true}
	
	if audio != null:
		audio.play("hit_metal", 0.12)
	return {"success": true, "destroyed": false, "enemy": true, "health": current_health}

func _drop_loot() -> void:
	var wp = get_node_or_null("/root/WorldProgression")
	var eff_drop: int = drop_amount * (2 if (wp != null and wp.hazard_mode) else 1)
	for i in range(eff_drop):
		var jitter = Vector3(randf_range(-0.7, 0.7), 0.55, randf_range(-0.7, 0.7))
		LootPickup.spawn_loot(get_parent(), global_position + jitter, drop_item_id, 1)
	if not bonus_drop_item_id.is_empty() and bonus_drop_amount > 0:
		for i in range(bonus_drop_amount):
			var jitter = Vector3(randf_range(-0.4, 0.4), 0.75, randf_range(-0.4, 0.4))
			LootPickup.spawn_loot(get_parent(), global_position + jitter, bonus_drop_item_id, 1)
	if is_boss:
		LootPickup.spawn_loot(get_parent(), global_position + Vector3(0.0, 0.8, 0.0), "overcharge", 1)
		LootPickup.spawn_loot(get_parent(), global_position + Vector3(0.4, 0.7, -0.3), "scrap_grenade", 2)
