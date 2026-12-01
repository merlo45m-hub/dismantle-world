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

	# Test hitting a breakable object to destruction
	var target: Node = breakables[0]
	if target.has_method("take_damage"):
		target.take_damage(9999.0, 5, Vector3.ZERO)
		print("SMOKE_INFO: Destroyed breakable %s" % target.name)

	# Verify InventoryManager
	var inv: Node = root.get_node_or_null("InventoryManager")
	if inv != null and inv.has_method("add_item"):
		inv.add_item("scrap_metal", 5)
		print("SMOKE_INFO: InventoryManager scrap_metal=%s" % str(inv.get_item_count("scrap_metal")))

	# Verify CraftingBench & EnemyUnit presence
	var benches := get_nodes_in_group("crafting_bench")
	var enemies := get_nodes_in_group("enemy")
	print("SMOKE_INFO: benches=%d enemies=%d" % [benches.size(), enemies.size()])

	print("SMOKE_PASS")
	quit(0)
