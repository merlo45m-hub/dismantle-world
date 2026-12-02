class_name EnemyBossBehaviors
extends RefCounted

static func trigger_phase2_special(boss: Node3D, player_ref: Node3D) -> void:
	var parent_node := boss.get_parent()
	if parent_node == null:
		return
	var ztype: String = str(boss.get("zombie_type"))
	var ranged_flag: bool = bool(boss.get("is_ranged"))
	if ranged_flag or "tech" in ztype or "harbor" in ztype:
		for ang in [-0.45, 0.0, 0.45]:
			var burst_pos := boss.global_position + Vector3(sin(ang) * 2.5, 0.8, cos(ang) * 2.5)
			DebrisBurst.spawn(parent_node, burst_pos, Palette.WARNING, 8, 6.0, 0.45)
		FloatingText.spawn(parent_node, boss.global_position + Vector3(0, 3.0, 0), "BARRAGE!", Palette.WARNING, 38)
		var audio_bar = boss.get_node_or_null("/root/AudioManager")
		if audio_bar != null:
			audio_bar.play_cue("laser")
		if player_ref != null and boss.global_position.distance_to(player_ref.global_position) <= 7.5 and player_ref.has_method("take_damage"):
			player_ref.take_damage(10.0)
	else:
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
		var audio_sum = boss.get_node_or_null("/root/AudioManager")
		if audio_sum != null:
			audio_sum.play_cue("boss_summon")
		FloatingText.spawn(parent_node, boss.global_position + Vector3(0, 3.0, 0), "MINION SUMMONED!", Palette.WARNING, 36)

static func trigger_phase3_pulse(boss: Node3D, player_ref: Node3D) -> void:
	var parent_node := boss.get_parent()
	if parent_node == null:
		return
	var audio_p3 = boss.get_node_or_null("/root/AudioManager")
	if audio_p3 != null:
		audio_p3.play_cue("boss_enrage")
	FloatingText.spawn(parent_node, boss.global_position + Vector3(0, 3.2, 0), "OVERDRIVE PULSE!", Palette.DANGER, 44)
	DebrisBurst.spawn(parent_node, boss.global_position + Vector3(0, 0.6, 0), Palette.DANGER, 18, 6.5, 0.65)
	if player_ref != null and boss.global_position.distance_to(player_ref.global_position) <= 5.5 and player_ref.has_method("take_damage"):
		player_ref.take_damage(18.0)
