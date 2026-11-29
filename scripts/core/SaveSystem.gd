extends Node

const CHUNK_SIZE: float = 64.0
const SAVE_PATH: String = "user://save_game.json"

## Map of chunk coordinate Vector2i string ("X_Z") to PackedByteArray bitset
var destroyed_bitsets: Dictionary = {}

func _ready() -> void:
	load_from_disk()

func get_chunk_coord(world_pos: Vector3) -> Vector2i:
	return Vector2i(
		int(floor(world_pos.x / CHUNK_SIZE)),
		int(floor(world_pos.z / CHUNK_SIZE))
	)

func _chunk_key(chunk_coord: Vector2i) -> String:
	return "%d_%d" % [chunk_coord.x, chunk_coord.y]

func is_object_destroyed(chunk_coord: Vector2i, object_id: int) -> bool:
	var key = _chunk_key(chunk_coord)
	if not destroyed_bitsets.has(key):
		return false
	var bytes: PackedByteArray = destroyed_bitsets[key]
	var byte_index = object_id / 8
	var bit_index = object_id % 8
	if byte_index >= bytes.size():
		return false
	return (bytes[byte_index] & (1 << bit_index)) != 0

func mark_object_destroyed(chunk_coord: Vector2i, object_id: int) -> void:
	var key = _chunk_key(chunk_coord)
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

func save_to_disk() -> void:
	var serializable_chunks: Dictionary = {}
	for k in destroyed_bitsets:
		serializable_chunks[k] = Marshalls.raw_to_base64(destroyed_bitsets[k])
	
	var data: Dictionary = {
		"chunks": serializable_chunks,
		"version": 1
	}
	
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data))
		file.close()

func load_from_disk() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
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
