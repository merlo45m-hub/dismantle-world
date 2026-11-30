class_name BreakableObject
extends StaticBody3D

const DebrisChunk = preload("res://scripts/dismantle/DebrisChunk.gd")

signal hit_received(damage: float, remaining_health: float)
signal deflected(required_tier: int)
signal broken()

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
@export var mesh_path: NodePath

var current_health: float = 50.0
var chunk_coord: Vector2i = Vector2i.ZERO
var _region_id: int = 1
var _mesh_node: Node3D = null
var _hp_bar: WorldHealthBar = null
var _broken_started: bool = false
var _damaged_tilted: bool = false

func _ready() -> void:
	current_health = max_health
	add_to_group("breakable")
	
	if not mesh_path.is_empty():
		_mesh_node = get_node_or_null(mesh_path)
	
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null:
		_region_id = int(wp.current_region)
	
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		chunk_coord = save.get_chunk_coord(global_position)
		if not regrow_on_hop and save.is_object_destroyed(chunk_coord, object_id, _region_id):
			queue_free()
			return
	_hp_bar = WorldHealthBar.attach(self, 2.2, Palette.SECONDARY, 1.15)
	_refresh_hp_bar_color()
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null:
		inv.tool_upgraded.connect(func(_t): _refresh_hp_bar_color())

func _refresh_hp_bar_color() -> void:
	if _hp_bar == null:
		return
	var inv = get_node_or_null("/root/InventoryManager")
	var tier = inv.equipped_tool_tier if inv != null else 1
	var c = Palette.SECONDARY if tier >= hardness_tier else Palette.DANGER
	_hp_bar.set_color(c)

func hit(damage: float, attacker_hardness: int) -> Dictionary:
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
	
	current_health = max(0.0, current_health - damage)
	if not _damaged_tilted and current_health > 0.0 and current_health <= max_health * 0.5 and _mesh_node != null:
		_damaged_tilted = true
		_mesh_node.rotation_degrees.z = randf_range(-7.5, 7.5)
		_mesh_node.scale *= 0.94
	if _hp_bar != null:
		_hp_bar.set_ratio(current_health / max(max_health, 1.0))
	hit_received.emit(damage, current_health)
	_play_hit_squash()
	FloatingText.spawn(get_parent(), global_position + Vector3(0, 1.6, 0), "-%d" % int(damage), Palette.TEXT, 36)
	
	var debris_color = ItemCatalog.get_color(drop_item_id)
	if current_health <= 0.0:
		if audio != null:
			audio.play("break", 0.08)
		DebrisBurst.spawn(get_parent(), global_position + Vector3(0, 0.6, 0), debris_color, 10, 4.2, 0.9)
		DebrisChunk.spawn_burst(get_parent(), global_position, hardness_tier, drop_item_id, 3)
		_break_down()
		return {
			"success": true,
			"destroyed": true
		}
	
	if audio != null:
		var sfx = "hit_wood" if hardness_tier <= 1 else "hit_metal"
		audio.play(sfx, 0.1)
	DebrisBurst.spawn(get_parent(), global_position + Vector3(0, 0.6, 0), debris_color, 4, 2.4, 0.45)
	
	return {
		"success": true,
		"destroyed": false,
		"health": current_health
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
		save.trigger_haptic(36 if explosive_on_break else 18)
		if not regrow_on_hop:
			save.mark_object_destroyed(chunk_coord, object_id, _region_id)
			var req_total: int = int(SaveSystem.REGION_TOTAL_BREAKABLES.get(_region_id, 999))
			if save.get_region_destroyed_count(_region_id) >= req_total:
				var wp = get_node_or_null("/root/WorldProgression")
				if wp != null and not wp.has_milestone(_region_id, "region_mastered"):
					wp.complete_milestone(_region_id, "region_mastered")
					FloatingText.spawn(get_parent(), global_position + Vector3(0, 2.4, 0), "REGION 100% MASTERED!\n+10% DMG", Palette.SUCCESS, 42)
		save.save_all()
	
	if explosive_on_break:
		_detonate_barrel()
	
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

func _spawn_drops() -> void:
	var count = randi_range(drop_amount_min, drop_amount_max)
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null:
		if wp.hazard_mode:
			count = int(ceil(float(count) * 1.5))
		if wp.weather_scrap_bonus > 1.0:
			count = int(ceil(float(count) * wp.weather_scrap_bonus))
	for i in range(count):
		var jitter = Vector3(randf_range(-0.9, 0.9), 0.55, randf_range(-0.9, 0.9))
		LootPickup.spawn_loot(get_parent(), global_position + jitter, drop_item_id, 1)
	
	if not bonus_drop_item_id.is_empty() and bonus_drop_amount > 0:
		for i in range(bonus_drop_amount):
			var jitter = Vector3(randf_range(-0.5, 0.5), 0.75, randf_range(-0.5, 0.5))
			LootPickup.spawn_loot(get_parent(), global_position + jitter, bonus_drop_item_id, 1)
	if drops_medkit_on_break:
		LootPickup.spawn_loot(get_parent(), global_position + Vector3(0.0, 0.65, 0.0), "medkit", 1)
