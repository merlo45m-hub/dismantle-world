class_name SubZonePortal
extends Area3D

signal portal_available(portal: SubZonePortal)
signal portal_unavailable(portal: SubZonePortal)

@export var subzone_id: String = ""
@export var target_scene_path: String = ""
@export var portal_label: String = "Bunker Hatch"
@export var is_exit: bool = false
@export var required_tool_tier: int = 1
@export var return_offset: Vector3 = Vector3(0.0, 0.0, 2.2)

func _ready() -> void:
	add_to_group("subzone_portal")
	collision_layer = 4
	collision_mask = 2
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node) -> void:
	if body != null and body.is_in_group("player"):
		portal_available.emit(self)

func _on_body_exited(body: Node) -> void:
	if body != null and body.is_in_group("player"):
		portal_unavailable.emit(self)

func can_activate() -> bool:
	if is_exit:
		return true
	var inv = get_node_or_null("/root/InventoryManager")
	var tier: int = int(inv.equipped_tool_tier) if inv != null else 1
	return tier >= required_tool_tier

func activate() -> Dictionary:
	if not can_activate():
		return {
			"success": false,
			"reason": "tier_locked",
			"required_tier": required_tool_tier
		}
	var whm = get_node_or_null("/root/WorldHopManager")
	if whm == null:
		return {"success": false, "reason": "no_world_hop_manager"}
	if is_exit:
		var exited: bool = whm.exit_subzone()
		return {"success": exited, "action": "exit"}
	var ret_pos: Vector3 = global_position + return_offset
	var entered: bool = whm.enter_subzone(subzone_id, target_scene_path, ret_pos)
	return {"success": entered, "action": "enter", "subzone_id": subzone_id}
