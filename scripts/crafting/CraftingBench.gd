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
	var bs = get_node_or_null("/root/BaseSystem")
	var wp = get_node_or_null("/root/WorldProgression")
	var inv = get_node_or_null("/root/InventoryManager")
	if bs != null and wp != null and inv != null:
		var bid: String = "base_r%d" % int(wp.current_region)
		bs.tick_automation(bid, 2.0)
		bs.collect_storage(bid)
	var needs = get_node_or_null("/root/NeedsSystem")
	if needs != null and needs.has_method("rest"):
		needs.rest(4.0, 1.25)
	var rested_to_dawn: bool = false
	var dnc = get_node_or_null("/root/DayNightCycle")
	if dnc != null and (dnc.is_night() or dnc.is_dusk()):
		dnc.set_time(6.5)
		rested_to_dawn = true
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.save_all()
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("pickup", 0.02)
	DebrisBurst.spawn(get_parent(), global_position + Vector3(0, 0.4, 0), Palette.SUCCESS, 10, 2.8, 0.6)
	var rest_msg: String = "+FULL HP, RESTED TO DAWN!" if rested_to_dawn else "+FULL HP & SAVED!"
	FloatingText.spawn(get_parent(), global_position + Vector3(0, 2.2, 0), rest_msg, Palette.SUCCESS, 36)
