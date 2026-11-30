extends Node

signal game_saved()

const CHUNK_SIZE: float = 64.0
const SAVE_PATH: String = "user://save_game.json"
const TEMP_SAVE_PATH: String = "user://save_game.json.tmp"
const REGION_TOTAL_BREAKABLES: Dictionary = {1: 25, 2: 13, 3: 13}

## Map of "region_chunkX_chunkZ" to PackedByteArray bitset
var destroyed_bitsets: Dictionary = {}
var saved_inventory: Dictionary = {}
var saved_tool_tier: int = 1
var saved_tool_damage: float = 25.0
var saved_perks: Array[String] = []
var saved_has_rifle: bool = false
var saved_world_state: Dictionary = {}
var saved_muted: bool = false
var saved_volume_step: int = 2
var saved_haptics: bool = true
var saved_shake: bool = true
var saved_hazard_mode: bool = false
var stat_objects_dismantled: int = 0
var stat_enemies_defeated: int = 0
var stat_time_played: float = 0.0
var saved_stat_upgrades: Dictionary = {"hp_lv": 0, "stam_lv": 0, "dmg_lv": 0}
var explored_cells: Dictionary = {}

func _ready() -> void:
	load_from_disk()

func _process(delta: float) -> void:
	stat_time_played += delta

func get_formatted_time_played() -> String:
	var total_sec: int = int(stat_time_played)
	var hrs: int = total_sec / 3600
	var mins: int = (total_sec % 3600) / 60
	var secs: int = total_sec % 60
	if hrs > 0:
		return "%02d:%02d:%02d" % [hrs, mins, secs]
	return "%02d:%02d" % [mins, secs]

func get_chunk_coord(world_pos: Vector3) -> Vector2i:
	return Vector2i(
		int(floor(world_pos.x / CHUNK_SIZE)),
		int(floor(world_pos.z / CHUNK_SIZE))
	)

func _chunk_key(chunk_coord: Vector2i, region_id: int = 1) -> String:
	return "%d_%d_%d" % [region_id, chunk_coord.x, chunk_coord.y]

func is_object_destroyed(chunk_coord: Vector2i, object_id: int, region_id: int = 1) -> bool:
	var key = _chunk_key(chunk_coord, region_id)
	if not destroyed_bitsets.has(key):
		return false
	var bytes: PackedByteArray = destroyed_bitsets[key]
	var byte_index = object_id / 8
	var bit_index = object_id % 8
	if byte_index >= bytes.size():
		return false
	return (bytes[byte_index] & (1 << bit_index)) != 0

func mark_object_destroyed(chunk_coord: Vector2i, object_id: int, region_id: int = 1) -> void:
	var key = _chunk_key(chunk_coord, region_id)
	var bytes: PackedByteArray
	if destroyed_bitsets.has(key):
		bytes = destroyed_bitsets[key]
	else:
		bytes = PackedByteArray()
	
	var byte_index = object_id / 8
	var bit_index = object_id % 8
	
	if byte_index >= bytes.size():
		bytes.resize(byte_index + 1)
	
	bytes[byte_index] = bytes[byte_index] | (1 << bit_index)
	destroyed_bitsets[key] = bytes

func get_region_destroyed_count(region_id: int) -> int:
	var prefix: String = "%d_" % region_id
	var total: int = 0
	for k in destroyed_bitsets:
		if str(k).begins_with(prefix):
			var bytes: PackedByteArray = destroyed_bitsets[k]
			for b in bytes:
				var v: int = int(b)
				while v > 0:
					total += v & 1
					v >>= 1
	return total

func save_all() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null:
		saved_inventory = inv.inventory.duplicate(true)
		saved_tool_tier = inv.equipped_tool_tier
		saved_tool_damage = inv.equipped_tool_damage
		saved_perks.assign(inv.unlocked_perks)
		saved_has_rifle = inv.has_rifle
		saved_stat_upgrades = inv.stat_upgrades.duplicate(true)
	
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null and wp.has_method("serialize"):
		saved_world_state = wp.serialize()
	
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		saved_muted = audio.is_muted
	
	save_to_disk()

func save_to_disk() -> void:
	var serializable_chunks: Dictionary = {}
	for k in destroyed_bitsets:
		serializable_chunks[k] = Marshalls.raw_to_base64(destroyed_bitsets[k])
	
	var data: Dictionary = {
		"version": 8,
		"chunks": serializable_chunks,
		"inventory": saved_inventory,
		"tool_tier": saved_tool_tier,
		"tool_damage": saved_tool_damage,
		"perks": saved_perks,
		"has_rifle": saved_has_rifle,
		"world": saved_world_state,
		"muted": saved_muted,
		"volume_step": saved_volume_step,
		"haptics": saved_haptics,
		"shake": saved_shake,
		"hazard_mode": saved_hazard_mode,
		"stat_objects_dismantled": stat_objects_dismantled,
		"stat_enemies_defeated": stat_enemies_defeated,
		"stat_time_played": stat_time_played,
		"stat_upgrades": saved_stat_upgrades,
		"explored_cells": explored_cells
	}
	
	# Atomic write: write to temp file first, then atomically swap
	var file = FileAccess.open(TEMP_SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data))
		file.close()
		var dir = DirAccess.open("user://")
		if dir != null:
			if dir.file_exists("save_game.json"):
				dir.remove("save_game.json")
			dir.rename("save_game.json.tmp", "save_game.json")
		game_saved.emit()

func load_from_disk() -> void:
	var path_to_load = SAVE_PATH
	if not FileAccess.file_exists(path_to_load):
		if FileAccess.file_exists(TEMP_SAVE_PATH):
			path_to_load = TEMP_SAVE_PATH
		else:
			return
	var file = FileAccess.open(path_to_load, FileAccess.READ)
	if file == null:
		return
	var text = file.get_as_text()
	file.close()
	
	var parsed = JSON.parse_string(text)
	if not parsed is Dictionary:
		return
	
	var chunks = parsed.get("chunks", {})
	destroyed_bitsets.clear()
	for k in chunks:
		destroyed_bitsets[k] = Marshalls.base64_to_raw(chunks[k])
	
	var inv_data = parsed.get("inventory", {})
	if inv_data is Dictionary:
		saved_inventory = inv_data.duplicate(true)
	saved_tool_tier = int(parsed.get("tool_tier", 1))
	saved_tool_damage = float(parsed.get("tool_damage", 25.0))
	saved_perks.clear()
	for p in parsed.get("perks", []):
		saved_perks.append(str(p))
	saved_has_rifle = bool(parsed.get("has_rifle", false))
	
	var w_data = parsed.get("world", {})
	if w_data is Dictionary:
		saved_world_state = w_data.duplicate(true)
	saved_muted = bool(parsed.get("muted", false))
	saved_volume_step = int(parsed.get("volume_step", 0 if saved_muted else 2))
	saved_haptics = bool(parsed.get("haptics", true))
	saved_shake = bool(parsed.get("shake", true))
	saved_hazard_mode = bool(parsed.get("hazard_mode", false))
	stat_objects_dismantled = int(parsed.get("stat_objects_dismantled", 0))
	stat_enemies_defeated = int(parsed.get("stat_enemies_defeated", 0))
	stat_time_played = float(parsed.get("stat_time_played", 0.0))
	var su_data = parsed.get("stat_upgrades", {})
	if su_data is Dictionary and not su_data.is_empty():
		saved_stat_upgrades = su_data.duplicate(true)
	var ec_data = parsed.get("explored_cells", {})
	if ec_data is Dictionary:
		explored_cells = ec_data.duplicate(true)

func reset_save() -> void:
	destroyed_bitsets.clear()
	saved_inventory.clear()
	saved_tool_tier = 1
	saved_tool_damage = 25.0
	saved_perks.clear()
	saved_has_rifle = false
	saved_world_state.clear()
	saved_muted = false
	saved_volume_step = 2
	saved_hazard_mode = false
	stat_objects_dismantled = 0
	stat_enemies_defeated = 0
	stat_time_played = 0.0
	saved_stat_upgrades = {"hp_lv": 0, "stam_lv": 0, "dmg_lv": 0}
	explored_cells.clear()
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)
	if FileAccess.file_exists(TEMP_SAVE_PATH):
		DirAccess.remove_absolute(TEMP_SAVE_PATH)

func trigger_haptic(duration_ms: int = 20) -> void:
	if saved_haptics:
		Input.vibrate_handheld(duration_ms)
