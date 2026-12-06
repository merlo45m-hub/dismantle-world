class_name PointOfInterest
extends Area3D

signal poi_discovered(poi_id: String)

@export var poi_id: String = "cache_1"
@export var poi_title: String = "Hidden Supply Cache"
@export var reward_item_id: String = "electronic_board"
@export var reward_amount: int = 2

var discovered: bool = false
var _region_id: int = 1
var _beacon: MeshInstance3D = null

func _ready() -> void:
	add_to_group("poi")
	collision_layer = 4
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null:
		_region_id = wp.current_region
		if wp.has_milestone(_region_id, "poi_" + poi_id):
			discovered = true
	_update_visual()

func set_beacon(mesh_node: MeshInstance3D) -> void:
	_beacon = mesh_node
	if _beacon != null:
		_beacon.visibility_range_end = 95.0
		_beacon.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	_update_visual()

func _on_body_entered(body: Node) -> void:
	if not discovered and body.is_in_group("player"):
		discover()

func discover() -> void:
	if discovered:
		return
	discovered = true
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null:
		wp.complete_milestone(_region_id, "poi_" + poi_id)
	var qs = get_node_or_null("/root/QuestSystem")
	if qs != null:
		if not qs.active_quests.has("side_survivor_cache") and not qs.completed_quests.has("side_survivor_cache"):
			qs.start_quest("side_survivor_cache")
		qs.advance_objective("side_survivor_cache", "stealth")
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null:
		inv.add_item(reward_item_id, reward_amount)
		inv.add_item("scrap_metal", 4)
	var fac = get_node_or_null("/root/FactionSystem")
	if fac != null and fac.has_method("adjust_reputation"):
		fac.adjust_reputation("scavengers", 5)
	var cs = get_node_or_null("/root/CraftingSystem")
	if cs != null:
		for bp in ["antibiotics", "plasma_cell", "carbide_mod", "void_core", "exo_frame"]:
			if not cs.has_blueprint(bp):
				cs.unlock_blueprint(bp)
				FloatingText.spawn(get_parent(), global_position + Vector3(0, 3.1, 0), "BLUEPRINT: %s" % bp.to_upper(), Palette.INFO, 36)
				break
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play_cue("poi")
	var prefix: String = "LANDMARK DISCOVERED" if is_in_group("landmark_zone") else "POI FOUND"
	FloatingText.spawn(get_parent(), global_position + Vector3(0, 2.2, 0), "%s: %s!\n+%d %s" % [prefix, poi_title.to_upper(), reward_amount, ItemCatalog.get_display_name(reward_item_id)], Palette.ACCENT, 38)
	if is_in_group("landmark_zone") and is_inside_tree():
		var hud = get_tree().current_scene.find_child("HUD", true, false) if get_tree().current_scene != null else null
		if hud != null and hud.has_method("show_banner"):
			hud.show_banner("LANDMARK DISCOVERED: %s (+%d %s)" % [poi_title.to_upper(), reward_amount, ItemCatalog.get_display_name(reward_item_id)], Palette.ACCENT)
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.save_all()
	_update_visual()
	poi_discovered.emit(poi_id)

func _update_visual() -> void:
	if _beacon != null:
		_beacon.visible = not discovered
