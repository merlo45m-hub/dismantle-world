class_name SupplyDropPod
extends Area3D

signal collected(event_id: String, bonus_item: String)

const REGION_BONUS_ITEM: Dictionary = {
	1: "electronic_board",
	2: "titanium_plate",
	3: "superconductor",
	4: "fusion_cell"
}

var event_id: String = ""
var region_id: int = 1
var is_collected: bool = false
var _beacon_beam: MeshInstance3D = null

static func spawn(parent_node: Node, pos: Vector3, eid: String, rid: int = 1) -> SupplyDropPod:
	if parent_node == null:
		return null
	var existing = parent_node.find_child("SupplyDrop_" + eid, false, false)
	if existing is SupplyDropPod:
		return existing as SupplyDropPod
	var pod := SupplyDropPod.new()
	pod.name = "SupplyDrop_" + eid
	pod.event_id = eid
	pod.region_id = rid
	pod.position = Vector3(pos.x, 0.0, pos.z)
	parent_node.add_child(pod)
	return pod

func _ready() -> void:
	add_to_group("supply_drop_pod")
	collision_layer = 4
	collision_mask = 2
	body_entered.connect(_on_body_entered)

	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 2.6
	cyl.height = 2.4
	col.shape = cyl
	col.position = Vector3(0.0, 1.2, 0.0)
	add_child(col)

	var crate := MeshInstance3D.new()
	var cbox := BoxMesh.new()
	cbox.size = Vector3(1.25, 0.95, 1.25)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Palette.SURFACE_RAISED
	cmat.metallic = 0.55
	cmat.roughness = 0.38
	cbox.material = cmat
	crate.mesh = cbox
	crate.position = Vector3(0.0, 0.48, 0.0)
	add_child(crate)

	var band := MeshInstance3D.new()
	var bbox := BoxMesh.new()
	bbox.size = Vector3(1.30, 0.18, 1.30)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Palette.ACCENT
	bmat.emission_enabled = true
	bmat.emission = Palette.ACCENT
	bmat.emission_energy_multiplier = 0.9
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bbox.material = bmat
	band.mesh = bbox
	band.position = Vector3(0.0, 0.62, 0.0)
	add_child(band)

	_beacon_beam = MeshInstance3D.new()
	var beam_mesh := CylinderMesh.new()
	beam_mesh.top_radius = 0.12
	beam_mesh.bottom_radius = 0.28
	beam_mesh.height = 12.0
	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color(Palette.ACCENT.r, Palette.ACCENT.g, Palette.ACCENT.b, 0.28)
	beam_mat.emission_enabled = true
	beam_mat.emission = Palette.ACCENT
	beam_mat.emission_energy_multiplier = 1.0
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mesh.material = beam_mat
	_beacon_beam.mesh = beam_mesh
	_beacon_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beacon_beam.visibility_range_end = 110.0
	_beacon_beam.position = Vector3(0.0, 6.4, 0.0)
	add_child(_beacon_beam)

	var light := OmniLight3D.new()
	light.shadow_enabled = false
	light.light_color = Palette.ACCENT
	light.light_energy = 1.15
	light.omni_range = 6.5
	light.position = Vector3(0.0, 1.6, 0.0)
	add_child(light)

	var lbl := Label3D.new()
	lbl.text = "SUPPLY DROP\n[WALK TO CLAIM]"
	lbl.position = Vector3(0.0, 2.35, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 34
	lbl.modulate = Palette.ACCENT
	lbl.outline_size = 8
	lbl.visibility_range_end = 70.0
	add_child(lbl)

func _on_body_entered(body: Node) -> void:
	if not is_collected and body.is_in_group("player"):
		collect()

func collect() -> Dictionary:
	if is_collected:
		return {"success": false, "reason": "already_collected"}
	is_collected = true
	var bonus_item: String = str(REGION_BONUS_ITEM.get(region_id, "electronic_board"))
	var bonus_amt: int = 2
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null:
		inv.add_item(bonus_item, bonus_amt)
	var evs = get_node_or_null("/root/EventSystem")
	if evs != null and not event_id.is_empty():
		evs.resolve_event(event_id, true)
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play_cue("poi")
	if get_parent() != null:
		DebrisBurst.spawn(get_parent(), global_position + Vector3(0.0, 0.9, 0.0), Palette.ACCENT, 14, 5.0, 0.6)
		FloatingText.spawn(
			get_parent(),
			global_position + Vector3(0.0, 2.5, 0.0),
			"SUPPLY DROP CLAIMED!\n+%d %s" % [bonus_amt, ItemCatalog.get_display_name(bonus_item)],
			Palette.ACCENT,
			40
		)
	collected.emit(event_id, bonus_item)
	queue_free()
	return {"success": true, "event_id": event_id, "bonus_item": bonus_item, "bonus_amount": bonus_amt}
