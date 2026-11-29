extends Node

signal hop_started(from_region: int, to_region: int)
signal hop_completed(region_id: int)
signal hop_failed(reason: String)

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

const REGION_SCENES: Dictionary = {
	1: "res://scenes/world/rust_basin.tscn",
	2: "res://scenes/world/drowned_sector.tscn",
	3: "res://scenes/world/crater_colony.tscn"
}

func is_busy() -> bool:
	return state != HopState.IDLE and state != HopState.FAILED

func request_hop(target_region: int) -> void:
	if is_busy():
		return
	
	var wp = get_node_or_null("/root/WorldProgression")
	if wp == null:
		_fail("WorldProgression autoload missing")
		return
	
	if target_region == wp.current_region:
		return
	
	if not wp.can_hop(target_region):
		_fail("Region locked by transport milestone")
		return
	
	var scene_path: String = REGION_SCENES.get(target_region, "")
	if scene_path.is_empty():
		_fail("Unknown region path")
		return
	
	state = HopState.LOADING
	var from_region = wp.current_region
	hop_started.emit(from_region, target_region)
	
	# Transition: free old region node if present
	if current_region_node != null and is_instance_valid(current_region_node):
		current_region_node.queue_free()
		current_region_node = null
	
	# Instantiate target region scene
	if ResourceLoader.exists(scene_path):
		var packed = load(scene_path) as PackedScene
		if packed != null:
			var inst = packed.instantiate()
			var world_root = get_tree().current_scene.find_child("WorldRoot", true, false)
			if world_root != null:
				world_root.add_child(inst)
			else:
				get_tree().current_scene.add_child(inst)
			current_region_node = inst
			wp.current_region = target_region
			state = HopState.IDLE
			hop_completed.emit(target_region)
			return
	
	# Fallback if scene is not yet created
	wp.current_region = target_region
	state = HopState.IDLE
	hop_completed.emit(target_region)

func _fail(reason: String) -> void:
	state = HopState.FAILED
	hop_failed.emit(reason)
