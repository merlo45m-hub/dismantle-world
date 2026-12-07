extends Node

const DebrisChunk = preload("res://scripts/dismantle/DebrisChunk.gd")
const SubZonePortalScript = preload("res://scripts/world/SubZonePortal.gd")

signal hop_started(from_region: int, to_region: int)
signal hop_completed(region_id: int)
signal hop_failed(reason: String)
signal subzone_entered(subzone_id: String, parent_region: int)
signal subzone_exited(subzone_id: String, parent_region: int)

enum HopState {
	IDLE,
	CHECKING,
	LOADING,
	RELOCATING,
	ACTIVE,
	FAILED
}

var state: HopState = HopState.IDLE
var current_region_node: Node = null
var active_subzone_id: String = ""
var _return_region: int = 1
var _return_pos: Vector3 = Vector3.ZERO
var _world_root: Node = null
var _hud: Node = null

const REGION_SCENES: Dictionary = {
	1: "res://scenes/world/rust_basin.tscn",
	2: "res://scenes/world/drowned_sector.tscn",
	3: "res://scenes/world/crater_colony.tscn",
	4: "res://scenes/world/chicago.tscn"
}

const REGION_CLEAR_COLORS: Dictionary = {
	1: Palette.BG,
	2: Palette.BG,
	3: Palette.BG,
	4: Palette.BG
}

func is_busy() -> bool:
	return state != HopState.IDLE and state != HopState.FAILED

func is_in_subzone() -> bool:
	return not active_subzone_id.is_empty()

func register_host(world_root: Node, hud: Node) -> void:
	_world_root = world_root
	_hud = hud

func load_initial_region(region_id: int) -> void:
	active_subzone_id = ""
	_mount_region(region_id, false)

func request_hop(target_region: int) -> void:
	if is_busy():
		return
	
	var wp = get_node_or_null("/root/WorldProgression")
	if wp == null:
		_fail("WorldProgression autoload missing")
		return
	
	if not wp.can_hop(target_region):
		_fail("Region locked by transport milestone")
		return
	
	if target_region == wp.Region.EXTRACTION:
		wp.start_extraction_sequence(15.0)
		return
	
	if target_region == wp.current_region and active_subzone_id.is_empty() and current_region_node != null:
		return
	
	var from_region = wp.current_region
	active_subzone_id = ""
	state = HopState.LOADING
	hop_started.emit(from_region, target_region)
	
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("hop", 0.04)
	
	_mount_region(target_region, true)

func enter_subzone(subzone_id: String, scene_path: String, return_pos: Vector3 = Vector3.ZERO) -> bool:
	if is_busy():
		return false
	if subzone_id.is_empty() or scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		_fail("Sub-zone scene missing: %s" % scene_path)
		return false
	var wp = get_node_or_null("/root/WorldProgression")
	var parent_region: int = int(wp.current_region) if wp != null else 1
	_return_region = parent_region
	_return_pos = return_pos
	active_subzone_id = subzone_id
	state = HopState.LOADING
	hop_started.emit(parent_region, parent_region)

	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("hop", 0.04)

	_cleanup_active_world_nodes()
	var packed = load(scene_path) as PackedScene
	if packed == null:
		active_subzone_id = ""
		_fail("Failed to load sub-zone scene: %s" % scene_path)
		return false
	var inst = packed.instantiate()
	var target_parent: Node = _resolve_world_parent()
	if target_parent == null:
		active_subzone_id = ""
		_fail("No WorldRoot available to mount sub-zone")
		inst.queue_free()
		return false
	target_parent.add_child(inst)
	current_region_node = inst

	state = HopState.RELOCATING
	_relocate_player(inst, null)
	_bind_region_interactables(inst)

	state = HopState.IDLE
	subzone_entered.emit(subzone_id, parent_region)
	return true

func exit_subzone() -> bool:
	if is_busy() or active_subzone_id.is_empty():
		return false
	var prev_subzone: String = active_subzone_id
	var ret_region: int = _return_region
	var ret_pos: Vector3 = _return_pos
	active_subzone_id = ""
	state = HopState.LOADING
	hop_started.emit(ret_region, ret_region)

	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("hop", 0.04)

	_mount_region(ret_region, true, ret_pos)
	subzone_exited.emit(prev_subzone, ret_region)
	return true

func _cleanup_active_world_nodes() -> void:
	DebrisBurst.clear_pool()
	DebrisChunk.clear_all()
	FloatingText.clear_pool()
	for grp in ["grenade", "tripmine", "supply_drop_pod", "enemy_bolt"]:
		for n in get_tree().get_nodes_in_group(grp):
			if is_instance_valid(n):
				n.queue_free()
	if current_region_node != null and is_instance_valid(current_region_node):
		current_region_node.queue_free()
		current_region_node = null

func _resolve_world_parent() -> Node:
	if _world_root != null and is_instance_valid(_world_root):
		return _world_root
	var current_scene = get_tree().current_scene
	if current_scene != null:
		var wr = current_scene.find_child("WorldRoot", true, false)
		return wr if wr != null else current_scene
	return null

func _relocate_player(inst: Node, spawn_override: Variant = null) -> void:
	var spawn_pos: Vector3 = Vector3(0, 1.0, 0)
	if spawn_override is Vector3:
		var ov: Vector3 = spawn_override as Vector3
		spawn_pos = Vector3(ov.x, maxf(ov.y, 1.0), ov.z)
	else:
		var spawn_marker = inst.find_child("SpawnPoint", true, false)
		if spawn_marker is Node3D:
			spawn_pos = spawn_marker.global_position if spawn_marker.is_inside_tree() else spawn_marker.position
	
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0 and players[0] is Node3D:
		var p = players[0] as Node3D
		p.global_position = spawn_pos
		if p is CharacterBody3D:
			p.velocity = Vector3.ZERO

func _mount_region(target_region: int, save_after: bool, spawn_override: Variant = null) -> void:
	var wp = get_node_or_null("/root/WorldProgression")
	var scene_path: String = REGION_SCENES.get(target_region, "")
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		_fail("Region scene missing: %s" % scene_path)
		return
	
	# Set current_region BEFORE instantiating so BreakableObject._ready() queries the right region bitset
	if wp != null:
		wp.current_region = target_region
		wp.active_weather = "CLEAR"
		wp.weather_scrap_bonus = 1.0
	
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null and audio.has_method("update_ambient_region"):
		audio.update_ambient_region(target_region)
	
	_cleanup_active_world_nodes()
	
	var packed = load(scene_path) as PackedScene
	if packed == null:
		_fail("Failed to load scene: %s" % scene_path)
		return
	
	var inst = packed.instantiate()
	var target_parent: Node = _resolve_world_parent()
	if target_parent == null:
		_fail("No WorldRoot available to mount region")
		inst.queue_free()
		return
	target_parent.add_child(inst)
	current_region_node = inst
	
	# Apply regional sky/clear color
	if REGION_CLEAR_COLORS.has(target_region):
		RenderingServer.set_default_clear_color(REGION_CLEAR_COLORS[target_region])
	
	# Relocate player to SpawnPoint (or return position when exiting a sub-zone)
	state = HopState.RELOCATING
	_relocate_player(inst, spawn_override)
	
	# Bind regional TransportHubs, CraftingBenches, RegionalNPCs, and SubZonePortals to HUD
	_bind_region_interactables(inst)
	
	state = HopState.IDLE
	if save_after:
		var save = get_node_or_null("/root/SaveSystem")
		if save != null:
			save.save_all()
	hop_completed.emit(target_region)

func _bind_region_interactables(region_root: Node) -> void:
	var hud: Node = _hud if (_hud != null and is_instance_valid(_hud)) else null
	if hud == null:
		var current_scene = get_tree().current_scene
		if current_scene != null:
			hud = current_scene.find_child("HUD", true, false)
	if hud == null:
		return
	
	for node in region_root.find_children("*", "", true, false):
		if node is TransportHub:
			if not node.interact_available.is_connected(hud.show_transport_hub):
				node.interact_available.connect(hud.show_transport_hub)
			if not node.interact_unavailable.is_connected(hud.hide_transport_hub):
				node.interact_unavailable.connect(hud.hide_transport_hub)
		elif node is CraftingBench:
			if not node.bench_available.is_connected(hud.show_crafting_bench):
				node.bench_available.connect(hud.show_crafting_bench)
			if not node.bench_unavailable.is_connected(hud.hide_crafting_bench):
				node.bench_unavailable.connect(hud.hide_crafting_bench)
		elif node is RegionalNPC:
			if hud.has_method("show_npc_prompt") and not node.npc_available.is_connected(hud.show_npc_prompt):
				node.npc_available.connect(hud.show_npc_prompt)
			if hud.has_method("hide_npc_prompt") and not node.npc_unavailable.is_connected(hud.hide_npc_prompt):
				node.npc_unavailable.connect(hud.hide_npc_prompt)
		elif node is SubZonePortalScript:
			if hud.has_method("show_subzone_prompt") and not node.portal_available.is_connected(hud.show_subzone_prompt):
				node.portal_available.connect(hud.show_subzone_prompt)
			if hud.has_method("hide_subzone_prompt") and not node.portal_unavailable.is_connected(hud.hide_subzone_prompt):
				node.portal_unavailable.connect(hud.hide_subzone_prompt)

func _fail(reason: String) -> void:
	state = HopState.FAILED
	hop_failed.emit(reason)
