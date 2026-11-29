class_name HUD
extends CanvasLayer

@onready var region_label: Label = $SafeMargin/TopBar/RegionLabel
@onready var tool_label: Label = $SafeMargin/TopBar/ToolLabel
@onready var inventory_label: Label = $SafeMargin/InventoryPanel/InventoryLabel
@onready var notice_banner: Label = $NoticeBanner
@onready var transport_prompt: PanelContainer = $TransportPrompt
@onready var transport_label: Label = $TransportPrompt/Margin/VBox/PromptLabel
@onready var repair_button: Button = $TransportPrompt/Margin/VBox/RepairButton
@onready var travel_button: Button = $TransportPrompt/Margin/VBox/TravelButton
@onready var attack_button: Button = $SafeMargin/Controls/AttackButton
@onready var joystick: TouchVirtualJoystick = $SafeMargin/Controls/VirtualJoystick

var _active_hub: TransportHub = null
var _notice_tween: Tween = null

func _ready() -> void:
	notice_banner.modulate.a = 0.0
	transport_prompt.visible = false
	
	repair_button.pressed.connect(_on_repair_pressed)
	travel_button.pressed.connect(_on_travel_pressed)
	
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
		attack_button.pressed.connect(func():
			var res = player.attack()
			if res.get("deflected", false):
				show_deflection_notice(res.get("required_tier", 1))
		)

func show_deflection_notice(required_tier: int) -> void:
	var tool_name = HardnessData.get_tool_name(required_tier)
	notice_banner.text = "HARDNESS TOO HIGH - REQUIRES %s (TIER %d)" % [tool_name.to_upper(), required_tier]
	
	if _notice_tween != null:
		_notice_tween.kill()
	
	notice_banner.modulate.a = 1.0
	_notice_tween = create_tween()
	_notice_tween.tween_interval(1.8)
	_notice_tween.tween_property(notice_banner, "modulate:a", 0.0, 0.4)

func show_transport_hub(hub: TransportHub) -> void:
	_active_hub = hub
	transport_prompt.visible = true
	_refresh_transport_ui()

func hide_transport_hub(hub: TransportHub) -> void:
	if _active_hub == hub:
		_active_hub = null
		transport_prompt.visible = false

func _refresh_transport_ui() -> void:
	if _active_hub == null:
		return
	
	if _active_hub.is_repaired():
		transport_label.text = "%s [OPERATIONAL]\nReady for regional departure." % _active_hub.hub_title
		repair_button.visible = false
		travel_button.visible = true
	else:
		var reqs = _active_hub.get_requirements()
		var text = "%s [DAMAGED]\nRequired Parts:\n" % _active_hub.hub_title
		var inv = get_node_or_null("/root/InventoryManager")
		for item in reqs:
			var have = inv.get_item_count(item) if inv != null else 0
			var needed = reqs[item]
			text += "- %s: %d / %d\n" % [item.replace("_", " ").capitalize(), have, needed]
		transport_label.text = text
		repair_button.visible = true
		travel_button.visible = false

func _on_repair_pressed() -> void:
	if _active_hub != null and _active_hub.try_repair():
		_refresh_transport_ui()
		notice_banner.text = "TRANSPORT REPAIRED! NEXT REGION UNLOCKED."
		notice_banner.modulate.a = 1.0

func _on_travel_pressed() -> void:
	if _active_hub != null:
		_active_hub.travel()

func _update_tool_display(tier: int) -> void:
	var tool_name = HardnessData.get_tool_name(tier)
	tool_label.text = "Tool: %s (Tier %d)" % [tool_name, tier]

func _update_region_display(region_id: int) -> void:
	match region_id:
		1: region_label.text = "Region: Rust Basin (Retro-Industrial)"
		2: region_label.text = "Region: Drowned Sector (Flooded Ruins)"
		3: region_label.text = "Region: Crater Colony (Exo-Habitat)"
		_: region_label.text = "Region: Unknown"

func _update_inventory_display() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv == null:
		return
	var text = "Scrap Inventory:\n"
	if inv.inventory.is_empty():
		text += "(empty)"
	else:
		for item in inv.inventory:
			text += "%s: %d\n" % [item.replace("_", " ").capitalize(), inv.inventory[item]]
	inventory_label.text = text

func _on_inventory_changed(_item: String, _amt: int, _total: int) -> void:
	_update_inventory_display()
	if _active_hub != null:
		_refresh_transport_ui()

func _on_tool_upgraded(tier: int) -> void:
	_update_tool_display(tier)

func _on_region_unlocked(region_id: int) -> void:
	_update_region_display(region_id)

func _on_transport_repaired(_region_id: int) -> void:
	_refresh_transport_ui()

func _on_hop_completed(region_id: int) -> void:
	_update_region_display(region_id)
	transport_prompt.visible = false
