class_name TransportHub
extends Area3D

signal interact_available(hub: TransportHub)
signal interact_unavailable(hub: TransportHub)

@export var target_region: int = 2
@export var hub_title: String = "Armored Rail Tram"
@export var repair_prompt_text: String = "Requires Tram Engine Repairs"

var _player_nearby: bool = false

func _ready() -> void:
	add_to_group("transport_hub")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_player_nearby = true
		interact_available.emit(self)

func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		_player_nearby = false
		interact_unavailable.emit(self)

func is_repaired() -> bool:
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null:
		return wp.can_hop(target_region)
	return false

func get_requirements() -> Dictionary:
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null:
		return wp.get_transport_requirements(target_region)
	return {}

func try_repair() -> bool:
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null:
		return wp.repair_transport(target_region)
	return false

func travel() -> void:
	var whm = get_node_or_null("/root/WorldHopManager")
	if whm != null:
		whm.request_hop(target_region)
