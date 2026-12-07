class_name BreakableObject
extends StaticBody3D

const DebrisChunk = preload("res://scripts/dismantle/DebrisChunk.gd")

signal hit_received(damage: float, remaining_health: float)
signal deflected(required_tier: int)
signal broken()
signal damage_stage_changed(stage: int)

@export var object_id: int = 0
@export var hardness_tier: int = HardnessData.Tier.FRAGILE
@export var max_health: float = 50.0
@export var drop_item_id: String = "scrap_metal"
@export var drop_amount_min: int = 2
@export var drop_amount_max: int = 4
@export var bonus_drop_item_id: String = ""
@export var bonus_drop_amount: int = 0
@export var explosive_on_break: bool = false
@export var drops_medkit_on_break: bool = false
@export var regrow_on_hop: bool = false
@export var weak_spot_multiplier: float = 1.75
@export var contamination_type: String = ""
@export var structural_collapse_radius: float = 0.0
@export var mesh_path: NodePath

var current_health: float = 50.0
var structural_integrity: float = 100.0
var damage_stage: int = 0
var _last_hit_weak_spot: bool = false
var chunk_coord: Vector2i = Vector2i.ZERO
var _region_id: int = 1
var _subzone_id: String = ""
var _mesh_node: Node3D = null
var _hp_bar: WorldHealthBar = null
var _broken_started: bool = false
var _damaged_tilted: bool = false
var _stage1_dented: bool = false
static var _prop_detail_normal_tex: NoiseTexture2D = null

static func get_prop_detail_normal() -> NoiseTexture2D:
	if _prop_detail_normal_tex != null:
		return _prop_detail_normal_tex
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.065
	noise.fractal_octaves = 3
	var tex := NoiseTexture2D.new()
	tex.width = 128
	tex.height = 128
	tex.as_normal_map = true
	tex.bump_strength = 3.0
	tex.noise = noise
	_prop_detail_normal_tex = tex
	return _prop_detail_normal_tex

static func clear_caches() -> void:
	_prop_detail_normal_tex = null

func _get_prop_detail_normal() -> NoiseTexture2D:
	return get_prop_detail_normal()

func _apply_prop_pbr_and_lod(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.visibility_range_end = 85.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		if mi.material_override is StandardMaterial3D:
			var m := mi.material_override as StandardMaterial3D
			m.normal_enabled = true
			m.normal_texture = _get_prop_detail_normal()
			m.normal_scale = 0.35
		elif mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var sm := mi.mesh.surface_get_material(0)
			if sm is StandardMaterial3D:
				var m := sm as StandardMaterial3D
				m.normal_enabled = true
				m.normal_texture = _get_prop_detail_normal()
				m.normal_scale = 0.35
	for child in node.get_children():
		_apply_prop_pbr_and_lod(child)

func _ready() -> void:
	current_health = max_health
	add_to_group("breakable")
	
	if not mesh_path.is_empty():
		_mesh_node = get_node_or_null(mesh_path)
	_apply_prop_pbr_and_lod(_mesh_node if _mesh_node != null else self)
	
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null:
		_region_id = int(wp.current_region)
	var whm = get_node_or_null("/root/WorldHopManager")
	if whm != null and whm.get("active_subzone_id") is String:
		_subzone_id = str(whm.active_subzone_id)
	
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		chunk_coord = save.get_chunk_coord(global_position)
		var already_broken: bool = false
		if not _subzone_id.is_empty() and save.has_method("is_subzone_object_destroyed"):
			already_broken = save.is_subzone_object_destroyed(chunk_coord, object_id, _subzone_id)
		else:
			already_broken = save.is_object_destroyed(chunk_coord, object_id, _region_id)
		if not regrow_on_hop and already_broken:
			queue_free()
			return
	_hp_bar = WorldHealthBar.attach(self, 2.2, Palette.SECONDARY, 1.15)
	_refresh_hp_bar_color()
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null and not inv.tool_upgraded.is_connected(_on_tool_upgraded):
		inv.tool_upgraded.connect(_on_tool_upgraded)

func _exit_tree() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null and inv.tool_upgraded.is_connected(_on_tool_upgraded):
		inv.tool_upgraded.disconnect(_on_tool_upgraded)

func _on_tool_upgraded(_tier: int) -> void:
	_refresh_hp_bar_color()

func _refresh_hp_bar_color() -> void:
	if _hp_bar == null:
		return
	var inv = get_node_or_null("/root/InventoryManager")
	var tier = inv.equipped_tool_tier if inv != null else 1
	var c = Palette.SECONDARY if tier >= hardness_tier else Palette.DANGER
	_hp_bar.set_color(c)

func get_structural_analysis() -> Dictionary:
	var est_min: int = drop_amount_min
	var est_max: int = drop_amount_max
	var rec_tool: String = HardnessData.get_tool_name(hardness_tier)
	var ts = get_node_or_null("/root/ToolSystem")
	if ts != null and ts.has_method("recommend_tool_for_hardness"):
		var rec: Dictionary = ts.recommend_tool_for_hardness(hardness_tier)
		rec_tool = str(rec.get("name", rec_tool))
	return {
		"integrity_pct": int(round(structural_integrity)),
		"damage_stage": damage_stage,
		"weak_spot_multiplier": weak_spot_multiplier,
		"drop_item_id": drop_item_id,
		"estimated_yield": int(round(float(est_min + est_max) * 0.5)),
		"recommended_tool": rec_tool,
		"contamination": contamination_type
	}

func _update_damage_stage() -> void:
	var ratio: float = current_health / max(max_health, 1.0)
	structural_integrity = clampf(ratio * 100.0, 0.0, 100.0)
	var next_stage: int = 0
	if ratio <= 0.25:
		next_stage = 3
	elif ratio <= 0.50:
		next_stage = 2
	elif ratio <= 0.75:
		next_stage = 1
	if next_stage != damage_stage:
		damage_stage = next_stage
		damage_stage_changed.emit(damage_stage)
		if _mesh_node != null and damage_stage == 1 and not _stage1_dented:
			_stage1_dented = true
			_mesh_node.scale *= Vector3(1.02, 0.96, 1.02)
		if _mesh_node != null and damage_stage >= 2 and not _damaged_tilted:
			_damaged_tilted = true
			_mesh_node.rotation_degrees.z = randf_range(-7.5, 7.5)
			_mesh_node.scale *= 0.93

func hit(damage: float, attacker_hardness: int, weak_spot: bool = false) -> Dictionary:
	var audio = get_node_or_null("/root/AudioManager")
	if attacker_hardness < hardness_tier:
		deflected.emit(hardness_tier)
		_play_deflect_effect()
		if audio != null:
			audio.play("deflect", randf_range(0.08, 0.16))
		DebrisBurst.spawn(get_parent(), global_position + Vector3(0, 0.7, 0), Palette.PRIMARY, 12, 4.2, 0.28)
		FloatingText.spawn(get_parent(), global_position + Vector3(0, 1.8, 0), "DEFLECT (T%d)" % hardness_tier, Palette.DANGER, 34)
		if is_inside_tree():
			for host in get_tree().get_nodes_in_group("camera_host"):
				if host.has_method("shake_camera"):
					host.shake_camera(0.08, 0.06)
					break
		return {
			"success": false,
			"deflected": true,
			"required_tier": hardness_tier
		}
	
	_last_hit_weak_spot = weak_spot
	var effective_damage: float = damage * (weak_spot_multiplier if weak_spot else 1.0)
	current_health = max(0.0, current_health - effective_damage)
	_update_damage_stage()
	if _hp_bar != null:
		_hp_bar.set_ratio(current_health / max(max_health, 1.0))
	hit_received.emit(effective_damage, current_health)
	_play_hit_squash()
	var dmg_label: String = "-%d WEAK!" % int(effective_damage) if weak_spot else "-%d" % int(effective_damage)
	FloatingText.spawn(get_parent(), global_position + Vector3(0, 1.6, 0), dmg_label, Palette.PRIMARY if weak_spot else Palette.TEXT, 36)
	
	var debris_color = ItemCatalog.get_color(drop_item_id)
	if current_health > 0.0:
		if audio != null:
			audio.play("hit_wood" if hardness_tier <= 1 else "hit_metal", 0.08)
		DebrisBurst.spawn(get_parent(), global_position + Vector3(0, 0.5, 0), debris_color, 4, 2.8, 0.45)
	if current_health <= 0.0:
		if audio != null:
			audio.play("break", 0.08)
		DebrisBurst.spawn(get_parent(), global_position + Vector3(0, 0.6, 0), debris_color, 10, 4.2, 0.9)
		DebrisChunk.spawn_burst(get_parent(), global_position, hardness_tier, drop_item_id, 3)
		_break_down()
		return {
			"success": true,
			"destroyed": true,
			"weak_spot": weak_spot,
			"damage_stage": damage_stage
		}
	
	return {
		"success": true,
		"destroyed": false,
		"health": current_health,
		"integrity": structural_integrity,
		"damage_stage": damage_stage
	}

func _play_hit_squash() -> void:
	if _mesh_node == null:
		return
	var orig_pos = _mesh_node.position
	var orig_scale = _mesh_node.scale
	var tween = create_tween()
	var squash_scale = orig_scale * Vector3(1.12, 0.85, 1.12)
	var jitter = Vector3(randf_range(-0.07, 0.07), 0.0, randf_range(-0.07, 0.07))
	tween.tween_property(_mesh_node, "scale", squash_scale, 0.04)
	tween.parallel().tween_property(_mesh_node, "position", orig_pos + jitter, 0.04)
	tween.tween_property(_mesh_node, "scale", orig_scale, 0.06)
	tween.parallel().tween_property(_mesh_node, "position", orig_pos, 0.06)

func _play_deflect_effect() -> void:
	if _mesh_node == null:
		return
	var orig_pos = _mesh_node.position
	var tween = create_tween()
	tween.tween_property(_mesh_node, "position", orig_pos + Vector3(0, 0.05, 0), 0.03)
	tween.tween_property(_mesh_node, "position", orig_pos, 0.03)

func _break_down() -> void:
	if _broken_started:
		return
	_broken_started = true
	broken.emit()
	if is_inside_tree():
		for host in get_tree().get_nodes_in_group("camera_host"):
			if host.has_method("shake_camera"):
				host.shake_camera(0.32 if explosive_on_break else 0.14, 0.22 if explosive_on_break else 0.12)
				break
	
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.stat_objects_dismantled += 1
		if save.stat_objects_dismantled == 3:
			var qs_b = get_node_or_null("/root/QuestSystem")
			if qs_b != null and qs_b.active_quests.has("act1_arrival"):
				qs_b.advance_objective("act1_arrival", "combat")
		save.trigger_haptic(36 if explosive_on_break else 18)
		if not regrow_on_hop:
			if not _subzone_id.is_empty() and save.has_method("mark_subzone_object_destroyed"):
				save.mark_subzone_object_destroyed(chunk_coord, object_id, _subzone_id)
			else:
				save.mark_object_destroyed(chunk_coord, object_id, _region_id)
				var req_total: int = int(SaveSystem.REGION_TOTAL_BREAKABLES.get(_region_id, 999))
				if save.get_region_destroyed_count(_region_id) >= req_total:
					var wp = get_node_or_null("/root/WorldProgression")
					if wp != null and not wp.has_milestone(_region_id, "region_mastered"):
						wp.complete_milestone(_region_id, "region_mastered")
						FloatingText.spawn(get_parent(), global_position + Vector3(0, 2.4, 0), "REGION 100% MASTERED!\n+10% DMG", Palette.SUCCESS, 42)
		save.request_autosave()
	
	if explosive_on_break:
		_detonate_barrel()
	elif structural_collapse_radius > 0.0 and is_inside_tree():
		for b in get_tree().get_nodes_in_group("breakable"):
			if b is BreakableObject and b != self and is_instance_valid(b) and not b._broken_started:
				if global_position.distance_to(b.global_position) <= structural_collapse_radius:
					b.hit(round(max_health * 0.45), hardness_tier)
	
	_spawn_drops()
	queue_free()

func _detonate_barrel() -> void:
	var pos = global_position
	var parent = get_parent()
	DebrisBurst.spawn(parent, pos + Vector3(0, 0.6, 0), Palette.PRIMARY, 14, 5.5, 0.9)
	DebrisChunk.spawn_burst(parent, pos, 4, "scrap_metal", 5)
	FloatingText.spawn(parent, pos + Vector3(0, 1.8, 0), "BARREL BOOM!", Palette.DANGER, 44)
	if not is_inside_tree():
		return
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is EnemyUnit and is_instance_valid(e):
			if pos.distance_to(e.global_position) <= 4.8:
				e.hit(120.0, 6)
	for b in get_tree().get_nodes_in_group("breakable"):
		if b is BreakableObject and b != self and is_instance_valid(b) and not b._broken_started:
			if pos.distance_to(b.global_position) <= 4.8:
				b.hit(120.0, 4)

func get_night_salvage_multiplier() -> float:
	if not is_inside_tree():
		return 1.0
	var dnc = get_node_or_null("/root/DayNightCycle")
	if dnc != null and dnc.has_method("is_night") and dnc.is_night():
		return 1.25
	return 1.0

func _spawn_drops() -> void:
	var count = randi_range(drop_amount_min, drop_amount_max)
	if _last_hit_weak_spot:
		count = int(ceil(float(count) * 1.25))
	var ts = get_node_or_null("/root/ToolSystem")
	if ts != null and ts.has_method("get_effective_stats"):
		var eff: float = float(ts.get_effective_stats().get("efficiency", 1.0))
		if eff > 1.0:
			count = int(ceil(float(count) * eff))
		ts.add_mastery_xp(10 * hardness_tier)
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null:
		if wp.hazard_mode:
			count = int(ceil(float(count) * 1.5))
		if wp.weather_scrap_bonus > 1.0:
			count = int(ceil(float(count) * wp.weather_scrap_bonus))
	var night_mult: float = get_night_salvage_multiplier()
	if night_mult > 1.0:
		count = int(ceil(float(count) * night_mult))
	var tree := get_tree()
	var p_node = tree.get_first_node_in_group("player") if tree != null else null
	if p_node != null and p_node.get("streak_count") != null and int(p_node.get("streak_count")) >= 4:
		count += 1
	for i in range(count):
		var jitter = Vector3(randf_range(-0.9, 0.9), 0.55, randf_range(-0.9, 0.9))
		LootPickup.spawn_loot(get_parent(), global_position + jitter, drop_item_id, 1)
	
	if not bonus_drop_item_id.is_empty() and bonus_drop_amount > 0:
		for i in range(bonus_drop_amount):
			var jitter = Vector3(randf_range(-0.5, 0.5), 0.75, randf_range(-0.5, 0.5))
			LootPickup.spawn_loot(get_parent(), global_position + jitter, bonus_drop_item_id, 1)
	if drops_medkit_on_break:
		LootPickup.spawn_loot(get_parent(), global_position + Vector3(0.0, 0.65, 0.0), "medkit", 1)
