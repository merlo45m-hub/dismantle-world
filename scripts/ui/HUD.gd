class_name HUD
extends CanvasLayer

@onready var region_label: Label = $SafeMargin/TopBar/RegionLabel
@onready var hp_bar: ProgressBar = $SafeMargin/TopBar/HPBar
@onready var tool_label: Label = $SafeMargin/TopBar/ToolLabel
@onready var inventory_label: Label = $SafeMargin/InventoryPanel/InventoryLabel
@onready var notice_banner: Label = $NoticeBanner

@onready var transport_prompt: PanelContainer = $TransportPrompt
@onready var transport_label: Label = $TransportPrompt/Margin/VBox/PromptLabel
@onready var repair_button: Button = $TransportPrompt/Margin/VBox/RepairButton
@onready var travel_button: Button = $TransportPrompt/Margin/VBox/TravelButton

@onready var bench_prompt: PanelContainer = $CraftingPrompt
@onready var bench_label: Label = $CraftingPrompt/Margin/VBox/BenchLabel
@onready var upgrade_button: Button = $CraftingPrompt/Margin/VBox/UpgradeButton
@onready var rest_button: Button = $CraftingPrompt/Margin/VBox/RestButton

@onready var victory_overlay: PanelContainer = $VictoryOverlay
@onready var continue_button: Button = $VictoryOverlay/Margin/VBox/ContinueButton
@onready var new_game_button: Button = $VictoryOverlay/Margin/VBox/NewGameButton

@onready var attack_button: Button = $SafeMargin/Controls/AttackButton
@onready var dodge_button: Button = $SafeMargin/Controls/DodgeButton
@onready var joystick: TouchVirtualJoystick = $SafeMargin/Controls/VirtualJoystick

var _active_hub: TransportHub = null
var _active_bench: CraftingBench = null
var _notice_tween: Tween = null

func _ready() -> void:
	notice_banner.modulate.a = 0.0
	transport_prompt.visible = false
	bench_prompt.visible = false
	victory_overlay.visible = false
	
	repair_button.pressed.connect(_on_repair_pressed)
	travel_button.pressed.connect(_on_travel_pressed)
	upgrade_button.pressed.connect(_on_upgrade_pressed)
	rest_button.pressed.connect(_on_rest_pressed)
	continue_button.pressed.connect(func(): victory_overlay.visible = false)
	new_game_button.pressed.connect(_on_new_game_pressed)
	
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null:
		inv.item_added.connect(_on_inventory_changed)
		inv.item_removed.connect(_on_inventory_changed)
		inv.tool_upgraded.connect(_on_tool_upgraded)
		_update_tool_display(inv.equipped_tool_tier)
		_update_inventory_display()
	
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null:
		wp.region_unlocked.connect(_on_region_unlocked)
		wp.transport_repaired.connect(_on_transport_repaired)
		wp.extraction_completed.connect(_on_extraction_completed)
		_update_region_display(wp.current_region)
	
	var whm = get_node_or_null("/root/WorldHopManager")
	if whm != null:
		whm.hop_completed.connect(_on_hop_completed)

func setup_player(player: PlayerController) -> void:
	if player == null:
		return
	if joystick != null:
		joystick.analog_moved.connect(func(v: Vector2): player.move_input = v)
	if attack_button != null:
		attack_button.button_down.connect(func(): player.set_attack_held(true))
		attack_button.button_up.connect(func(): player.set_attack_held(false))
	if dodge_button != null:
		dodge_button.pressed.connect(func(): player.dodge())
	
	player.attack_performed.connect(_on_player_attack)
	player.health_changed.connect(_on_player_health_changed)
	player.player_respawned.connect(func(): show_banner("RESPAWNED AT REGIONAL CAMP", Color(1.0, 0.7, 0.25)))
	_on_player_health_changed(player.current_health, player.max_health)

func _on_player_attack(res: Dictionary) -> void:
	if res.get("deflected", false):
		show_deflection_notice(int(res.get("required_tier", 1)))

func _on_player_health_changed(current: float, max_hp: float) -> void:
	if hp_bar != null:
		hp_bar.max_value = max_hp
		hp_bar.value = current

func show_banner(msg: String, color: Color = Color(1.0, 0.35, 0.35)) -> void:
	notice_banner.text = msg
	notice_banner.add_theme_color_override("font_color", color)
	if _notice_tween != null:
		_notice_tween.kill()
	notice_banner.modulate.a = 1.0
	_notice_tween = create_tween()
	_notice_tween.tween_interval(1.8)
	_notice_tween.tween_property(notice_banner, "modulate:a", 0.0, 0.4)

func show_deflection_notice(required_tier: int) -> void:
	var tool_name = HardnessData.get_tool_name(required_tier)
	show_banner("HARDNESS TOO HIGH - REQUIRES %s (TIER %d)" % [tool_name.to_upper(), required_tier], Color(1.0, 0.32, 0.32))

func show_transport_hub(hub: TransportHub) -> void:
	_active_hub = hub
	transport_prompt.visible = true
	_refresh_transport_ui()

func hide_transport_hub(hub: TransportHub) -> void:
	if _active_hub == hub:
		_active_hub = null
		transport_prompt.visible = false

func show_crafting_bench(bench: CraftingBench) -> void:
	_active_bench = bench
	bench_prompt.visible = true
	_refresh_bench_ui()

func hide_crafting_bench(bench: CraftingBench) -> void:
	if _active_bench == bench:
		_active_bench = null
		bench_prompt.visible = false

func _refresh_bench_ui() -> void:
	if _active_bench == null:
		return
	var inv = get_node_or_null("/root/InventoryManager")
	if inv == null:
		return
	var next_up = inv.get_next_upgrade()
	if next_up.is_empty():
		bench_label.text = "%s\nTool at Maximum Tier (Tier 6 Thermal Lance)." % _active_bench.bench_title
		upgrade_button.visible = false
	else:
		var text = "%s\nNext Tool: %s (Tier %d)\nRequired:\n" % [
			_active_bench.bench_title,
			str(next_up["name"]),
			int(next_up["tier"])
		]
		var cost: Dictionary = next_up.get("cost", {})
		for item in cost:
			var have = inv.get_item_count(item)
			var needed = int(cost[item])
			text += "- %s: %d / %d\n" % [item.replace("_", " ").capitalize(), have, needed]
		bench_label.text = text
		upgrade_button.visible = true
		upgrade_button.disabled = not inv.can_afford(cost)

func _on_upgrade_pressed() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null and inv.try_upgrade_next_tool():
		_refresh_bench_ui()
		show_banner("TOOL UPGRADED TO TIER %d!" % inv.equipped_tool_tier, Color(0.3, 0.95, 0.45))

func _on_rest_pressed() -> void:
	if _active_bench != null:
		_active_bench.rest_and_save()
		show_banner("HP RESTORED & PROGRESS SAVED", Color(0.35, 0.85, 1.0))

func _refresh_transport_ui() -> void:
	if _active_hub == null:
		return
	if _active_hub.is_repaired():
		var verb = "Launch Orbital Extraction" if _active_hub.target_region == 4 else "Travel to Next Region"
		transport_label.text = "%s [OPERATIONAL]\nReady for departure." % _active_hub.hub_title
		travel_button.text = verb
		repair_button.visible = false
		travel_button.visible = true
	else:
		var reqs = _active_hub.get_requirements()
		var text = "%s [DAMAGED]\nRequired Parts:\n" % _active_hub.hub_title
		var inv = get_node_or_null("/root/InventoryManager")
		for item in reqs:
			var have = inv.get_item_count(item) if inv != null else 0
			var needed = int(reqs[item])
			text += "- %s: %d / %d\n" % [item.replace("_", " ").capitalize(), have, needed]
		transport_label.text = text
		repair_button.visible = true
		repair_button.disabled = (inv == null or not inv.can_afford(reqs))
		travel_button.visible = false

func _on_repair_pressed() -> void:
	if _active_hub != null and _active_hub.try_repair():
		_refresh_transport_ui()
		show_banner("TRANSPORT REPAIRED! ROUTE UNLOCKED.", Color(0.3, 0.95, 0.45))

func _on_travel_pressed() -> void:
	if _active_hub != null:
		_active_hub.travel()

func _on_extraction_completed() -> void:
	transport_prompt.visible = false
	bench_prompt.visible = false
	victory_overlay.visible = true

func _on_new_game_pressed() -> void:
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.reset_save()
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null:
		inv.inventory.clear()
		inv.upgrade_tool(1, 25.0)
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null:
		wp.unlocked_regions = [1]
		wp.repaired_transports.clear()
		wp.completed_milestones.clear()
		wp.game_completed = false
		wp.current_region = 1
	victory_overlay.visible = false
	var whm = get_node_or_null("/root/WorldHopManager")
	if whm != null:
		whm.load_initial_region(1)
	_update_inventory_display()
	show_banner("NEW EXPEDITION STARTED", Color(0.95, 0.85, 0.3))

func _update_tool_display(tier: int) -> void:
	var tool_name = HardnessData.get_tool_name(tier)
	tool_label.text = "Tool: %s (T%d)" % [tool_name, tier]

func _update_region_display(region_id: int) -> void:
	match region_id:
		1: region_label.text = "Region 1: Rust Basin"
		2: region_label.text = "Region 2: Drowned Sector"
		3: region_label.text = "Region 3: Crater Colony"
		_: region_label.text = "Region: Unknown"

func _update_inventory_display() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv == null:
		return
	var text = "Scrap:\n"
	if inv.inventory.is_empty():
		text += "(empty)"
	else:
		var keys = inv.inventory.keys()
		keys.sort()
		for item in keys:
			text += "%s: %d\n" % [str(item).replace("_", " ").capitalize(), int(inv.inventory[item])]
	inventory_label.text = text

func _on_inventory_changed(_item: String, _amt: int, _total: int) -> void:
	_update_inventory_display()
	if _active_hub != null:
		_refresh_transport_ui()
	if _active_bench != null:
		_refresh_bench_ui()

func _on_tool_upgraded(tier: int) -> void:
	_update_tool_display(tier)

func _on_region_unlocked(_region_id: int) -> void:
	_refresh_transport_ui()

func _on_transport_repaired(_region_id: int) -> void:
	_refresh_transport_ui()

func _on_hop_completed(region_id: int) -> void:
	_update_region_display(region_id)
	transport_prompt.visible = false
	bench_prompt.visible = false
	_active_hub = null
	_active_bench = null
	show_banner("ARRIVED: %s" % region_label.text.to_upper(), Color(0.35, 0.88, 1.0))
