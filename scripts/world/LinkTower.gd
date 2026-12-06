class_name LinkTower
extends Area3D

const GaussianSplat4DScript = preload("res://scripts/world/GaussianSplat4D.gd")

signal tower_activated(region_id: int)

@export var region_id: int = 1
@export var tower_name: String = "Regional Link Tower"

var is_active: bool = false
var _beacon_mat: StandardMaterial3D = null
var _label: Label3D = null
var _omni_light: OmniLight3D = null
var _splat_field: MultiMeshInstance3D = null

func _ready() -> void:
	add_to_group("link_tower")
	collision_layer = 4
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null and wp.has_milestone(region_id, "link_tower_active"):
		is_active = true
	_splat_field = GaussianSplat4DScript.new()
	_splat_field.name = "TowerSplatField"
	_splat_field.position = Vector3(0.0, 4.6, 0.0)
	_splat_field.splat_size = 0.11
	add_child(_splat_field)
	_update_visuals()

func setup_visual_refs(bmat: StandardMaterial3D, lbl: Label3D, light: OmniLight3D = null) -> void:
	_beacon_mat = bmat
	_label = lbl
	_omni_light = light
	_update_visuals()

func _on_body_entered(body: Node) -> void:
	if is_active:
		return
	if body.is_in_group("player"):
		activate()

func activate() -> void:
	if is_active:
		return
	is_active = true
	
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null:
		wp.complete_milestone(region_id, "link_tower_active")
	
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null:
		inv.add_item("scrap_grenade", 2)
		inv.add_item("scrap_metal", 6)
	
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("upgrade", 0.02)
	
	DebrisBurst.spawn(get_parent(), global_position + Vector3(0, 2.5, 0), Palette.SUCCESS, 14, 5.2, 0.9)
	FloatingText.spawn(get_parent(), global_position + Vector3(0, 3.2, 0), "LINK TOWER ONLINE!\nRADAR 24m +2 GRENADES", Palette.SUCCESS, 42)
	if is_inside_tree() and get_tree().current_scene != null:
		var hud = get_tree().current_scene.find_child("HUD", true, false)
		if hud != null and hud.has_method("show_banner"):
			hud.show_banner("LINK TOWER ONLINE: %s — FULL RADAR UNLOCKED!" % tower_name.to_upper(), Palette.SUCCESS)
	
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.save_all()
	
	_update_visuals()
	var parent = get_parent()
	if parent != null and parent.has_method("add_enemy"):
		parent.add_enemy("Relay Guard", global_position + Vector3(3.5, 0.2, 0.0), 65.0, 2.8, 10.0, Palette.DANGER, "electronic_board", 2)
	tower_activated.emit(region_id)

func _update_visuals() -> void:
	var c = Palette.SUCCESS if is_active else Palette.DANGER
	if _beacon_mat != null:
		_beacon_mat.albedo_color = c
		_beacon_mat.emission_enabled = true
		_beacon_mat.emission = c
		_beacon_mat.emission_energy_multiplier = 0.85
	if _omni_light != null:
		_omni_light.light_color = c
	if _label != null:
		_label.text = "%s\n[%s]" % [tower_name.to_upper(), "ONLINE" if is_active else "WALK UP TO LINK"]
		_label.modulate = c.lightened(0.2)
	if _splat_field != null:
		_splat_field.time_speed = 2.2 if is_active else 0.75
		_splat_field.populate_procedural_anomaly(48, 1.15, c)
