extends Node

signal game_saved()

const CHUNK_SIZE: float = 64.0
const SAVE_PATH: String = "user://save_game.json"
const TEMP_SAVE_PATH: String = "user://save_game.json.tmp"
const REGION_TOTAL_BREAKABLES: Dictionary = {1: 34, 2: 30, 3: 23, 4: 32}

var current_slot: int = 1

static func get_slot_path(slot: int = 1) -> String:
	if slot <= 1:
		return "user://save_game.json"
	return "user://save_game_slot%d.json" % slot

static func get_slot_temp_path(slot: int = 1) -> String:
	if slot <= 1:
		return "user://save_game.json.tmp"
	return "user://save_game_slot%d.json.tmp" % slot

func get_active_save_path() -> String:
	return get_slot_path(current_slot)

func get_active_temp_save_path() -> String:
	return get_slot_temp_path(current_slot)

func select_slot(slot_idx: int) -> void:
	current_slot = clampi(slot_idx, 1, 3)
	load_from_disk()

static func get_slot_summary(slot: int) -> Dictionary:
	var path = get_slot_path(slot)
	if not FileAccess.file_exists(path):
		return {"has_save": false, "slot": slot}
	var f = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"has_save": false, "slot": slot}
	var txt = f.get_as_text()
	f.close()
	var d = JSON.parse_string(txt)
	if not d is Dictionary:
		return {"has_save": false, "slot": slot}
	var w = d.get("world", {})
	var r = int(w.get("current_region", 1)) if w is Dictionary else 1
	var t = int(d.get("tool_tier", 1))
	var dis = int(d.get("stat_objects_dismantled", 0))
	var time_p = float(d.get("stat_time_played", 0.0))
	var total_sec = int(time_p)
	var time_str = "%02d:%02d" % [(total_sec % 3600) / 60, total_sec % 60]
	return {
		"has_save": true,
		"slot": slot,
		"region": r,
		"tool_tier": t,
		"dismantled": dis,
		"time_str": time_str
	}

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
var saved_touch_opacity: float = 1.0
var saved_hazard_mode: bool = false
var stat_objects_dismantled: int = 0
var stat_enemies_defeated: int = 0
var stat_time_played: float = 0.0
var saved_stat_upgrades: Dictionary = {"hp_lv": 0, "stam_lv": 0, "dmg_lv": 0}
var explored_cells: Dictionary = {}
var _autosave_dirty: bool = false
var _autosave_timer: float = 0.0
const AUTOSAVE_DEBOUNCE_SEC: float = 3.0

func _ready() -> void:
	load_from_disk()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		flush_autosave()

func _exit_tree() -> void:
	flush_autosave()

func request_autosave() -> void:
	_autosave_dirty = true
	if _autosave_timer <= 0.0:
		_autosave_timer = AUTOSAVE_DEBOUNCE_SEC

func flush_autosave() -> void:
	if _autosave_dirty:
		_autosave_dirty = false
		_autosave_timer = 0.0
		save_all()

func _process(delta: float) -> void:
	var tree = get_tree()
	if tree != null and not tree.paused and tree.get_nodes_in_group("player").size() > 0:
		stat_time_played += delta
	if _autosave_dirty:
		_autosave_timer -= delta
		if _autosave_timer <= 0.0:
			flush_autosave()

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

func _subzone_chunk_key(chunk_coord: Vector2i, subzone_id: String) -> String:
	return "sub_%s_%d_%d" % [subzone_id, chunk_coord.x, chunk_coord.y]

func is_subzone_object_destroyed(chunk_coord: Vector2i, object_id: int, subzone_id: String) -> bool:
	var key := _subzone_chunk_key(chunk_coord, subzone_id)
	if not destroyed_bitsets.has(key):
		return false
	var bytes: PackedByteArray = destroyed_bitsets[key]
	var byte_index := object_id / 8
	var bit_index := object_id % 8
	if byte_index >= bytes.size():
		return false
	return (bytes[byte_index] & (1 << bit_index)) != 0

func mark_subzone_object_destroyed(chunk_coord: Vector2i, object_id: int, subzone_id: String) -> void:
	var key := _subzone_chunk_key(chunk_coord, subzone_id)
	var bytes: PackedByteArray = destroyed_bitsets[key] if destroyed_bitsets.has(key) else PackedByteArray()
	var byte_index := object_id / 8
	var bit_index := object_id % 8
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
		if audio.get("volume_step") != null:
			saved_volume_step = int(audio.volume_step)
	_autosave_dirty = false
	_autosave_timer = 0.0
	save_to_disk()

func save_to_disk() -> void:
	var serializable_chunks: Dictionary = {}
	for k in destroyed_bitsets:
		serializable_chunks[k] = Marshalls.raw_to_base64(destroyed_bitsets[k])
	
	var data: Dictionary = {
		"version": 9,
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
		"touch_opacity": saved_touch_opacity,
		"hazard_mode": saved_hazard_mode,
		"stat_objects_dismantled": stat_objects_dismantled,
		"stat_enemies_defeated": stat_enemies_defeated,
		"stat_time_played": stat_time_played,
		"stat_upgrades": saved_stat_upgrades,
		"explored_cells": explored_cells,
		"systems": _collect_system_states()
	}
	
	# Atomic write: write to temp file first, then atomically swap
	var active_temp = get_active_temp_save_path()
	var active_save = get_active_save_path()
	var file = FileAccess.open(active_temp, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data))
		file.close()
		if FileAccess.file_exists(active_save):
			DirAccess.remove_absolute(active_save)
		var dir = DirAccess.open("user://")
		if dir != null:
			var temp_fname = active_temp.get_file()
			var save_fname = active_save.get_file()
			dir.rename(temp_fname, save_fname)
		game_saved.emit()

func _clear_memory_state() -> void:
	destroyed_bitsets.clear()
	saved_inventory.clear()
	saved_tool_tier = 1
	saved_tool_damage = 25.0
	saved_perks.clear()
	saved_has_rifle = false
	saved_world_state.clear()
	saved_hazard_mode = false
	stat_objects_dismantled = 0
	stat_enemies_defeated = 0
	stat_time_played = 0.0
	saved_stat_upgrades = {"hp_lv": 0, "stam_lv": 0, "dmg_lv": 0}
	explored_cells.clear()
	_autosave_dirty = false
	_autosave_timer = 0.0

func _reset_secondary_systems() -> void:
	for sys_name in ["NeedsSystem", "BaseSystem", "FactionSystem", "EventSystem", "QuestSystem", "NPCSystem", "DayNightCycle", "ToolSystem"]:
		var node = get_node_or_null("/root/" + sys_name)
		if node != null:
			if node.has_method("reset_state"):
				node.reset_state()
			elif node.has_method("from_dict"):
				node.from_dict({})
	var inf = get_node_or_null("/root/InfectionSystem")
	if inf != null:
		if inf.get("infection_level") != null:
			inf.infection_level = 0.0
		if inf.get("current_stage") != null:
			inf.current_stage = 0
	var cs = get_node_or_null("/root/CraftingSystem")
	if cs != null and cs.get("unlocked_blueprints") is Array:
		cs.unlocked_blueprints.clear()

func load_from_disk() -> void:
	_clear_memory_state()
	var path_to_load = get_active_save_path()
	if not FileAccess.file_exists(path_to_load):
		var temp_path = get_active_temp_save_path()
		if FileAccess.file_exists(temp_path):
			path_to_load = temp_path
		else:
			_reset_secondary_systems()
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
	saved_touch_opacity = clampf(float(parsed.get("touch_opacity", 1.0)), 0.45, 1.0)
	saved_hazard_mode = bool(parsed.get("hazard_mode", false))
	stat_objects_dismantled = int(parsed.get("stat_objects_dismantled", 0))
	stat_enemies_defeated = int(parsed.get("stat_enemies_defeated", 0))
	stat_time_played = float(parsed.get("stat_time_played", 0.0))
	var su_data = parsed.get("stat_upgrades", {})
	if su_data is Dictionary and not su_data.is_empty():
		saved_stat_upgrades = su_data.duplicate(true)
	var ec_data = parsed.get("explored_cells", {})
	if ec_data is Dictionary:
		explored_cells = {}
		for rkey in ec_data:
			var raw = ec_data[rkey]
			var cell_dict: Dictionary = {}
			if raw is Dictionary:
				for ck in raw:
					cell_dict[str(ck)] = true
			elif raw is Array:
				for ck in raw:
					cell_dict[str(ck)] = true
			explored_cells[str(rkey)] = cell_dict
	var sys_data = parsed.get("systems", {})
	if sys_data is Dictionary:
		_restore_system_states(sys_data)

func _collect_system_states() -> Dictionary:
	var out: Dictionary = {}
	for sys_name in ["NeedsSystem", "BaseSystem", "FactionSystem", "EventSystem", "QuestSystem", "NPCSystem", "DayNightCycle", "ToolSystem", "CraftingSystem", "InfectionSystem"]:
		var node = get_node_or_null("/root/" + sys_name)
		if node != null and node.has_method("to_dict"):
			out[sys_name] = node.to_dict()
	return out

func _restore_system_states(sys_data: Dictionary) -> void:
	for sys_name in sys_data:
		var node = get_node_or_null("/root/" + str(sys_name))
		if node != null and node.has_method("from_dict") and sys_data[sys_name] is Dictionary:
			node.from_dict(sys_data[sys_name])

func reset_save() -> void:
	_clear_memory_state()
	saved_muted = false
	saved_volume_step = 2
	_reset_secondary_systems()
	var active_save = get_active_save_path()
	var active_temp = get_active_temp_save_path()
	if FileAccess.file_exists(active_save):
		DirAccess.remove_absolute(active_save)
	if FileAccess.file_exists(active_temp):
		DirAccess.remove_absolute(active_temp)

func trigger_haptic(duration_ms: int = 20) -> void:
	if saved_haptics:
		Input.vibrate_handheld(duration_ms)
