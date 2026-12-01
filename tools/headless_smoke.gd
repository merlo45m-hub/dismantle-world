extends SceneTree

func _init() -> void:
	var main_packed: PackedScene = load("res://scenes/main/main.tscn")
	if main_packed == null:
		push_error("SMOKE_FAIL: Could not load res://scenes/main/main.tscn")
		quit(1)
		return

	var main_node: Node = main_packed.instantiate()
	root.add_child(main_node)

	# Advance a few frames so _ready() and deferred world setup complete
	for _i in range(5):
		await process_frame

	var player: Node = root.find_child("Player", true, false)
	if player == null:
		var players := get_nodes_in_group("player")
		if players.size() > 0:
			player = players[0]

	if player == null:
		push_error("SMOKE_FAIL: Player node not found")
		quit(1)
		return

	var breakables := get_nodes_in_group("breakable")
	print("SMOKE_INFO: player=%s breakables=%d" % [player.name, breakables.size()])
	if breakables.size() == 0:
		push_error("SMOKE_FAIL: No breakable objects spawned in Rust Basin")
		quit(1)
		return

	# Test hitting a breakable object directly
	var target: Node = breakables[0]
	if target.has_method("take_damage"):
		target.take_damage(10.0, 1, Vector3.ZERO)
		print("SMOKE_INFO: Damaged breakable %s" % target.name)

	print("SMOKE_PASS")
	quit(0)
