class_name RegionAssetCatalog
extends RefCounted

static var _scene_cache: Dictionary = {}

static func get_packed_scene(models_map: Dictionary, model_key: String) -> PackedScene:
	var path: String = str(models_map.get(model_key, ""))
	if path.is_empty():
		return null
	if _scene_cache.has(path):
		return _scene_cache[path] as PackedScene
	if not ResourceLoader.exists(path):
		return null
	var packed := load(path) as PackedScene
	if packed != null:
		_scene_cache[path] = packed
	return packed

static func get_cached_count() -> int:
	return _scene_cache.size()

static func clear_caches() -> void:
	_scene_cache.clear()
