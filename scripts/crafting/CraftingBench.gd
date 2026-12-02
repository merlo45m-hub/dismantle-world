class_name CraftingBench
extends Area3D

signal bench_available(bench: CraftingBench)
signal bench_unavailable(bench: CraftingBench)

@export var bench_title: String = "Salvage Workbench"

var _player_nearby: bool = false

func _ready() -> void:
	add_to_group("crafting_bench")
	collision_layer = 4
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_player_nearby = true
		bench_available.emit(self)

func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		_player_nearby = false
		bench_unavailable.emit(self)

func rest_and_save() -> void:
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0 and players[0].has_method("heal_full"):
		players[0].heal_full()
	var ts = get_node_or_null("/root/ToolSystem")
	if ts != null:
		if ts.has_method("repair_tool"):
			ts.repair_tool()
		if ts.has_method("recharge_tool"):
			ts.recharge_tool()
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.save_all()
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("pickup", 0.02)
	DebrisBurst.spawn(get_parent(), global_position + Vector3(0, 0.4, 0), Palette.SUCCESS, 10, 2.8, 0.6)
	FloatingText.spawn(get_parent(), global_position + Vector3(0, 2.2, 0), "+FULL HP & SAVED!", Palette.SUCCESS, 36)
