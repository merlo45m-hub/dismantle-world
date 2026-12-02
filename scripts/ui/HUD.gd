class_name HUD
extends CanvasLayer

@onready var region_label: Label = $SafeMargin/TopBarPanel/TopBar/RegionLabel
@onready var hp_bar: ProgressBar = $SafeMargin/TopBarPanel/TopBar/HPBar
@onready var stamina_bar: ProgressBar = $SafeMargin/TopBarPanel/TopBar/StaminaBar
@onready var tool_label: Label = $SafeMargin/TopBarPanel/TopBar/ToolLabel
@onready var menu_button: Button = $SafeMargin/TopBarPanel/TopBar/MenuButton
@onready var objective_panel: PanelContainer = $ObjectivePanel
@onready var objective_label: Label = $ObjectivePanel/ObjectiveLabel
@onready var target_panel: PanelContainer = $TargetPanel
@onready var target_label: Label = $TargetPanel/TargetLabel
@onready var inventory_label: Label = $SafeMargin/InventoryPanel/InventoryLabel
@onready var notice_banner: Label = $NoticeBanner
@onready var damage_flash: ColorRect = $DamageFlash
@onready var hop_fade: ColorRect = $HopFade

@onready var pause_overlay: PanelContainer = $PauseOverlay
@onready var build_summary_label: Label = $PauseOverlay/Margin/VBox/BuildSummaryLabel
@onready var resume_button: Button = $PauseOverlay/Margin/VBox/ResumeButton
@onready var save_button: Button = $PauseOverlay/Margin/VBox/SaveButton
@onready var mute_button: Button = $PauseOverlay/Margin/VBox/MuteButton
@onready var haptics_button: Button = $PauseOverlay/Margin/VBox/HapticsButton
@onready var shake_button: Button = $PauseOverlay/Margin/VBox/ShakeButton
@onready var travel_r1_btn: Button = $PauseOverlay/Margin/VBox/TravelR1
@onready var travel_r2_btn: Button = $PauseOverlay/Margin/VBox/TravelR2
@onready var travel_r3_btn: Button = $PauseOverlay/Margin/VBox/TravelR3
@onready var hazard_button: Button = $PauseOverlay/Margin/VBox/HazardButton
@onready var reset_button: Button = $PauseOverlay/Margin/VBox/ResetButton

@onready var transport_prompt: PanelContainer = $TransportPrompt
@onready var transport_label: Label = $TransportPrompt/Margin/VBox/PromptLabel
@onready var repair_button: Button = $TransportPrompt/Margin/VBox/RepairButton
@onready var travel_button: Button = $TransportPrompt/Margin/VBox/TravelButton
@onready var close_transport_button: Button = $TransportPrompt/Margin/VBox/CloseTransportButton

@onready var bench_prompt: PanelContainer = $CraftingPrompt
@onready var bench_label: Label = $CraftingPrompt/Margin/VBox/BenchLabel
@onready var upgrade_button: Button = $CraftingPrompt/Margin/VBox/UpgradeButton
@onready var craft_perk_button: Button = $CraftingPrompt/Margin/VBox/CraftPerkButton
@onready var craft_grenade_button: Button = $CraftingPrompt/Margin/VBox/ActionGrid/CraftGrenadeButton
@onready var craft_rifle_button: Button = $CraftingPrompt/Margin/VBox/ActionGrid/CraftRifleButton
@onready var smelt_button: Button = $CraftingPrompt/Margin/VBox/ActionGrid/SmeltButton
@onready var craft_medkit_button: Button = $CraftingPrompt/Margin/VBox/ActionGrid/CraftMedkitButton
@onready var cook_button: Button = $CraftingPrompt/Margin/VBox/ActionGrid/CookButton
@onready var rest_button: Button = $CraftingPrompt/Margin/VBox/ActionGrid/RestButton
@onready var refine_titanium_button: Button = $CraftingPrompt/Margin/VBox/ActionGrid/RefineTitaniumButton
@onready var refine_super_button: Button = $CraftingPrompt/Margin/VBox/ActionGrid/RefineSuperButton
@onready var close_bench_button: Button = $CraftingPrompt/Margin/VBox/CloseBenchButton

@onready var boss_panel: PanelContainer = $BossBarPanel
@onready var boss_name_label: Label = $BossBarPanel/VBox/BossNameLabel
@onready var boss_hp_bar: ProgressBar = $BossBarPanel/VBox/BossHPBar

@onready var victory_overlay: PanelContainer = $VictoryOverlay
@onready var victory_summary: Label = $VictoryOverlay/Margin/VBox/Summary
@onready var continue_button: Button = $VictoryOverlay/Margin/VBox/ContinueButton
@onready var new_game_button: Button = $VictoryOverlay/Margin/VBox/NewGameButton

@onready var attack_button: Button = $SafeMargin/Controls/AttackButton
@onready var fire_button: Button = $SafeMargin/Controls/FireButton
@onready var dodge_button: Button = $SafeMargin/Controls/DodgeButton
@onready var grenade_button: Button = $SafeMargin/Controls/GrenadeButton
@onready var joystick: TouchVirtualJoystick = $SafeMargin/Controls/VirtualJoystick

var _active_hub: TransportHub = null
var _active_bench: CraftingBench = null
var _notice_tween: Tween = null
var _low_hp_warned: bool = false
var _reset_confirm_active: bool = false
var field_log_overlay: PanelContainer = null
var field_log_content_label: Label = null
var _player_ref: PlayerController = null

func _ready() -> void:
	var sm = get_node_or_null("SafeMargin")
	if sm is Control:
		(sm as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	var ctrl = get_node_or_null("SafeMargin/Controls")
	if ctrl is Control:
		(ctrl as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	_setup_field_log_overlay()
	_apply_industrial_style()
	notice_banner.modulate.a = 0.0
	transport_prompt.visible = false
	bench_prompt.visible = false
	victory_overlay.visible = false
	pause_overlay.visible = false
	
	menu_button.pressed.connect(_toggle_pause_menu)
	resume_button.pressed.connect(func():
		_cancel_reset_confirm()
		if field_log_overlay != null:
			field_log_overlay.visible = false
		pause_overlay.visible = false
	)
	
	var pause_vbox = pause_overlay.find_child("VBox", true, false)
	if pause_vbox != null and pause_vbox.find_child("FieldLogButton", true, false) == null:
		var flb = Button.new()
		flb.name = "FieldLogButton"
		flb.text = "Expedition Field Log & Codex"
		flb.pressed.connect(_toggle_field_log)
		pause_vbox.add_child(flb)
		pause_vbox.move_child(flb, resume_button.get_index() + 1)
	if pause_vbox != null and pause_vbox.find_child("SurvivalPanelButton", true, false) == null:
		var spb = Button.new()
		spb.name = "SurvivalPanelButton"
		spb.text = "Survival, Crafting & Quests"
		spb.pressed.connect(_toggle_survival_overlay)
		pause_vbox.add_child(spb)
		pause_vbox.move_child(spb, resume_button.get_index() + 2)
	_setup_survival_overlay()
	save_button.pressed.connect(_on_quick_save_pressed)
	if mute_button != null:
		mute_button.pressed.connect(_on_mute_pressed)
	if haptics_button != null:
		haptics_button.pressed.connect(_on_haptics_pressed)
	if shake_button != null:
		shake_button.pressed.connect(_on_shake_pressed)
	travel_r1_btn.pressed.connect(func(): _fast_travel(1))
	travel_r2_btn.pressed.connect(func(): _fast_travel(2))
	travel_r3_btn.pressed.connect(func(): _fast_travel(3))
	if hazard_button != null:
		hazard_button.pressed.connect(_on_hazard_pressed)
	reset_button.pressed.connect(_on_reset_button_pressed)
	
	repair_button.pressed.connect(_on_repair_pressed)
	travel_button.pressed.connect(_on_travel_pressed)
	upgrade_button.pressed.connect(_on_upgrade_pressed)
	craft_perk_button.pressed.connect(_on_craft_perk_pressed)
	craft_grenade_button.pressed.connect(_on_craft_grenade_pressed)
	craft_rifle_button.pressed.connect(_on_craft_rifle_pressed)
	if smelt_button != null:
		smelt_button.pressed.connect(_on_smelt_pressed)
	if craft_medkit_button != null:
		craft_medkit_button.pressed.connect(_on_craft_medkit_pressed)
	if cook_button != null:
		cook_button.pressed.connect(_on_cook_stat_pressed)
	rest_button.pressed.connect(_on_rest_pressed)
	if refine_titanium_button != null:
		refine_titanium_button.pressed.connect(_on_refine_titanium_pressed)
	if refine_super_button != null:
		refine_super_button.pressed.connect(_on_refine_super_pressed)
	if close_transport_button != null:
		close_transport_button.pressed.connect(func(): transport_prompt.visible = false)
	if close_bench_button != null:
		close_bench_button.pressed.connect(func(): bench_prompt.visible = false)
	
	var action_grid = find_child("ActionGrid", true, false)
	if action_grid != null:
		if action_grid.find_child("CraftTripmineButton", true, false) == null:
			var ctb = Button.new()
			ctb.name = "CraftTripmineButton"
			ctb.text = "Craft 2x Tripmine (4M, 1Board)"
			ctb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ctb.pressed.connect(_on_craft_tripmine_pressed)
			action_grid.add_child(ctb)
		if action_grid.find_child("SynthCompositeButton", true, false) == null:
			var scb = Button.new()
			scb.name = "SynthCompositeButton"
			scb.text = "Synth Titanium (4 Plastic, 2 Resin)"
			scb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			scb.pressed.connect(_on_synth_composite_pressed)
			action_grid.add_child(scb)
		if action_grid.find_child("ForgeFastenersButton", true, false) == null:
			var ffb = Button.new()
			ffb.name = "ForgeFastenersButton"
			ffb.text = "Forge Metal (4 Nails, 2 Wood)"
			ffb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ffb.pressed.connect(_on_forge_fasteners_pressed)
			action_grid.add_child(ffb)
	
	continue_button.pressed.connect(func(): victory_overlay.visible = false)
	new_game_button.pressed.connect(_on_new_game_pressed)
	
	var vic_vbox = victory_overlay.find_child("VBox", true, false)
	if vic_vbox != null and vic_vbox.find_child("CopyLogButton", true, false) == null:
		var clb = Button.new()
		clb.name = "CopyLogButton"
		clb.text = "Copy Expedition Log"
		clb.pressed.connect(_on_copy_log_pressed)
		vic_vbox.add_child(clb)
		vic_vbox.move_child(clb, continue_button.get_index())
	
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null:
		inv.item_added.connect(_on_inventory_changed)
		inv.item_removed.connect(_on_inventory_changed)
		inv.tool_upgraded.connect(_on_tool_upgraded)
		inv.rifle_unlocked.connect(_refresh_rifle_ui)
		_update_tool_display(inv.equipped_tool_tier)
		_update_inventory_display()
		_refresh_rifle_ui()
	
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null:
		wp.region_unlocked.connect(_on_region_unlocked)
		wp.transport_repaired.connect(_on_transport_repaired)
		wp.weather_changed.connect(_on_weather_changed)
		wp.milestone_completed.connect(func(_r, m):
			_update_objective()
			if m == "boss_defeated":
				show_banner("BOSS DEFEATED! OVERCHARGE CORE DROPPED!", Palette.SUCCESS)
		)
		wp.extraction_completed.connect(_on_extraction_completed)
		wp.extraction_countdown_started.connect(_on_extraction_countdown_started)
		wp.extraction_countdown_tick.connect(_on_extraction_countdown_tick)
		_update_region_display(wp.current_region)
		_update_objective()
	
	var whm = get_node_or_null("/root/WorldHopManager")
	if whm != null:
		whm.hop_started.connect(_on_hop_started)
		whm.hop_completed.connect(_on_hop_completed)
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.game_saved.connect(_on_game_saved)
		if save.stat_objects_dismantled == 0:
			show_banner("TIP: SMASH CRATES -> UPGRADE AT WORKBENCH -> ACTIVATE LINK TOWER", Palette.INFO)
	_apply_display_safe_area()

func _on_game_saved() -> void:
	if menu_button == null:
		return
	menu_button.modulate = Palette.SUCCESS
	var t = create_tween()
	t.tween_property(menu_button, "modulate", Color.WHITE, 0.55)

func _apply_display_safe_area() -> void:
	var safe_margin: MarginContainer = get_node_or_null("SafeMargin") as MarginContainer
	if safe_margin == null:
		return
	var safe_rect: Rect2i = DisplayServer.get_display_safe_area()
	var win_size: Vector2i = DisplayServer.window_get_size()
	if safe_rect.size.x <= 0 or win_size.x <= 0:
		return
	var left_pad: int = max(44, safe_rect.position.x + 12)
	var right_pad: int = max(44, (win_size.x - (safe_rect.position.x + safe_rect.size.x)) + 12)
	var top_pad: int = max(20, safe_rect.position.y + 8)
	safe_margin.add_theme_constant_override("margin_left", left_pad)
	safe_margin.add_theme_constant_override("margin_right", right_pad)
	safe_margin.add_theme_constant_override("margin_top", top_pad)

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			var save = get_node_or_null("/root/SaveSystem")
			if save != null:
				save.save_all()
			if pause_overlay != null and not victory_overlay.visible:
				pause_overlay.visible = true
				_refresh_pause_menu()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_handle_back_request()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_BACK:
			_handle_back_request()
			get_viewport().set_input_as_handled()

func _handle_back_request() -> void:
	if _reset_confirm_active:
		_cancel_reset_confirm()
		return
	if field_log_overlay != null and field_log_overlay.visible:
		field_log_overlay.visible = false
		return
	if transport_prompt != null and transport_prompt.visible:
		transport_prompt.visible = false
	elif bench_prompt != null and bench_prompt.visible:
		bench_prompt.visible = false
	elif pause_overlay != null:
		_toggle_pause_menu()

func _cancel_reset_confirm() -> void:
	_reset_confirm_active = false
	if reset_button != null:
		reset_button.text = "New Expedition (Reset Save)"
		reset_button.modulate = Color.WHITE

func is_modal_open() -> bool:
	if pause_overlay != null and pause_overlay.visible:
		return true
	if bench_prompt != null and bench_prompt.visible:
		return true
	if transport_prompt != null and transport_prompt.visible:
		return true
	if victory_overlay != null and victory_overlay.visible:
		return true
	if _survival_overlay != null and _survival_overlay.visible:
		return true
	return false

func setup_player(player: PlayerController) -> void:
	if player == null:
		return
	_player_ref = player
	if joystick != null:
		joystick.analog_moved.connect(func(v: Vector2): player.move_input = Vector2.ZERO if is_modal_open() else v)
	if attack_button != null:
		attack_button.button_down.connect(func(): player.set_attack_held(true))
		attack_button.button_up.connect(func(): player.set_attack_held(false))
	if dodge_button != null:
		dodge_button.pressed.connect(func(): player.dodge())
	if grenade_button != null:
		grenade_button.pressed.connect(func():
			if not player.throw_grenade():
				show_banner("NO SCRAP GRENADES - CRAFT AT WORKBENCH", Palette.WARNING)
		)
	if fire_button != null:
		fire_button.pressed.connect(func(): player.fire_rifle())
	
	var controls = find_child("Controls", true, false)
	if controls != null and controls.find_child("MineButton", true, false) == null:
		var mb = Button.new()
		mb.name = "MineButton"
		mb.text = "MINE (0)"
		mb.anchors_preset = Control.PRESET_BOTTOM_RIGHT
		mb.anchor_left = 1.0
		mb.anchor_top = 1.0
		mb.anchor_right = 1.0
		mb.anchor_bottom = 1.0
		mb.offset_left = -350.0
		mb.offset_top = -175.0
		mb.offset_right = -255.0
		mb.offset_bottom = -110.0
		mb.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		mb.grow_vertical = Control.GROW_DIRECTION_BEGIN
		mb.add_theme_font_size_override("font_size", 15)
		mb.add_theme_stylebox_override("normal", _make_box(Palette.SURFACE, Palette.BORDER, 16, 2))
		mb.add_theme_stylebox_override("pressed", _make_box(Palette.SURFACE_RAISED, Palette.BORDER, 16, 2))
		mb.add_theme_color_override("font_color", Palette.TEXT_MUTED)
		mb.pressed.connect(func():
			if not player.deploy_tripmine():
				show_banner("NO SCRAP TRIPMINES - CRAFT AT WORKBENCH", Palette.WARNING)
		)
		controls.add_child(mb)
	
	if controls != null and controls.find_child("MagButton", true, false) == null:
		var mag_btn = Button.new()
		mag_btn.name = "MagButton"
		mag_btn.text = "MAG [RDY]"
		mag_btn.anchors_preset = Control.PRESET_BOTTOM_RIGHT
		mag_btn.anchor_left = 1.0
		mag_btn.anchor_top = 1.0
		mag_btn.anchor_right = 1.0
		mag_btn.anchor_bottom = 1.0
		mag_btn.offset_left = -350.0
		mag_btn.offset_top = -248.0
		mag_btn.offset_right = -255.0
		mag_btn.offset_bottom = -183.0
		mag_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		mag_btn.grow_vertical = Control.GROW_DIRECTION_BEGIN
		mag_btn.add_theme_font_size_override("font_size", 14)
		mag_btn.add_theme_stylebox_override("normal", _make_box(Palette.SECONDARY, Palette.BORDER, 16, 2))
		mag_btn.add_theme_color_override("font_color", Palette.BG)
		mag_btn.pressed.connect(func():
			if player != null and player.has_method("pulse_magnet"):
				var res = player.pulse_magnet()
				if res.get("success", false):
					var count = res.get("pulled_count", 0)
					if count > 0:
						show_banner("MAGNET: %d ITEMS VACUUMED!" % count, Palette.SECONDARY)
				elif res.get("reason") == "cooldown":
					show_banner("MAGNET RECHARGING (%.1fs)" % res.get("cooldown_left", 0.0), Palette.WARNING)
		)
		controls.add_child(mag_btn)
	
	player.attack_performed.connect(_on_player_attack)
	player.health_changed.connect(_on_player_health_changed)
	player.stamina_changed.connect(_on_player_stamina_changed)
	player.target_changed.connect(_on_target_changed)
	player.combo_changed.connect(_on_combo_changed)
	player.overcharge_changed.connect(_on_overcharge_changed)
	player.dodge_cooldown_changed.connect(_on_dodge_cooldown_changed)
	player.rifle_cooldown_changed.connect(_on_rifle_cooldown_changed)
	player.streak_updated.connect(_on_streak_updated)
	player.grenade_cooldown_changed.connect(_on_grenade_cooldown_changed)
	player.damage_taken.connect(_on_player_damaged)
	player.player_respawned.connect(func(): show_banner("RESPAWNED AT REGIONAL CAMP", Palette.WARNING))
	_on_player_health_changed(player.current_health, player.max_health)
	_on_player_stamina_changed(player.current_stamina, player.max_stamina)
	_connect_world_systems()

var _survival_label: Label = null
var _quest_chip_label: Label = null
var _survival_overlay: PanelContainer = null
var _survival_body: Label = null

func _setup_survival_overlay() -> void:
	if _survival_overlay != null:
		return
	_survival_overlay = PanelContainer.new()
	_survival_overlay.name = "SurvivalOverlay"
	_survival_overlay.visible = false
	_survival_overlay.custom_minimum_size = Vector2(520, 340)
	_survival_overlay.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_survival_overlay.add_child(vbox)
	var title = Label.new()
	title.text = "SURVIVAL · CRAFTING · QUESTS"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Palette.PRIMARY)
	vbox.add_child(title)
	_survival_body = Label.new()
	_survival_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_survival_body)
	var actions = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	var eat_btn = Button.new()
	eat_btn.text = "Eat Ration"
	eat_btn.pressed.connect(func():
		var inv = get_node_or_null("/root/InventoryManager")
		var needs = get_node_or_null("/root/NeedsSystem")
		if inv != null and needs != null and inv.get_count("ration_pack") > 0:
			inv.remove_item("ration_pack", 1)
			needs.eat(30.0)
			show_banner("ATE RATION (+30 HUNGER)", Palette.SUCCESS)
		else:
			show_banner("NO RATION PACKS", Palette.WARNING)
		_refresh_survival_overlay()
	)
	actions.add_child(eat_btn)
	var craft_btn = Button.new()
	craft_btn.text = "Craft Medkit"
	craft_btn.pressed.connect(func():
		var inv = get_node_or_null("/root/InventoryManager")
		var cs = get_node_or_null("/root/CraftingSystem")
		if inv != null and cs != null and cs.craft("medkit", inv, 1, 1).get("success", false):
			show_banner("CRAFTED MEDKIT", Palette.SUCCESS)
		else:
			show_banner("NEED 3 WOOD + 2 METAL", Palette.WARNING)
		_refresh_survival_overlay()
	)
	actions.add_child(craft_btn)
	var base_btn = Button.new()
	base_btn.text = "Claim Base"
	base_btn.pressed.connect(func():
		var bs = get_node_or_null("/root/BaseSystem")
		var wp = get_node_or_null("/root/WorldProgression")
		var reg: int = int(wp.current_region) if wp != null else 1
		var bid: String = "base_r%d" % reg
		if bs != null and bs.claim_territory(bid, Vector3.ZERO, 18.0):
			show_banner("CLAIMED BASE: %s" % bid.to_upper(), Palette.SUCCESS)
		else:
			show_banner("BASE ALREADY CLAIMED", Palette.INFO)
		_refresh_survival_overlay()
	)
	actions.add_child(base_btn)
	var turret_btn = Button.new()
	turret_btn.text = "Deploy Turret"
	turret_btn.pressed.connect(func():
		var bs = get_node_or_null("/root/BaseSystem")
		var inv = get_node_or_null("/root/InventoryManager")
		var wp = get_node_or_null("/root/WorldProgression")
		var reg: int = int(wp.current_region) if wp != null else 1
		var bid: String = "base_r%d" % reg
		var pos: Vector3 = _player_ref.global_position if is_instance_valid(_player_ref) else Vector3.ZERO
		if bs == null or not bs.bases.has(bid):
			show_banner("CLAIM BASE FIRST", Palette.WARNING)
		elif inv != null and inv.spend_resources(bs.STRUCTURE_CATALOG["auto_turret"]["cost"]):
			var res: Dictionary = bs.place_structure(bid, "auto_turret", pos)
			if res.get("success", false):
				show_banner("DEPLOYED AUTO TURRET!", Palette.SUCCESS)
			else:
				show_banner("OUT OF BASE RANGE", Palette.WARNING)
		else:
			show_banner("NEED 10 METAL + 2 BOARD", Palette.WARNING)
		_refresh_survival_overlay()
	)
	actions.add_child(turret_btn)
	var tesla_btn = Button.new()
	tesla_btn.text = "Deploy Tesla"
	tesla_btn.pressed.connect(func():
		var bs = get_node_or_null("/root/BaseSystem")
		var inv = get_node_or_null("/root/InventoryManager")
		var wp = get_node_or_null("/root/WorldProgression")
		var reg: int = int(wp.current_region) if wp != null else 1
		var bid: String = "base_r%d" % reg
		var pos: Vector3 = _player_ref.global_position if is_instance_valid(_player_ref) else Vector3.ZERO
		if bs == null or not bs.bases.has(bid):
			show_banner("CLAIM BASE FIRST", Palette.WARNING)
		elif inv != null and inv.spend_resources(bs.STRUCTURE_CATALOG["tesla_turret"]["cost"]):
			var res: Dictionary = bs.place_structure(bid, "tesla_turret", pos)
			if res.get("success", false):
				show_banner("DEPLOYED TESLA TURRET!", Palette.INFO)
			else:
				show_banner("OUT OF BASE RANGE", Palette.WARNING)
		else:
			show_banner("NEED 4 TITANIUM + 2 SUPERCOND", Palette.WARNING)
		_refresh_survival_overlay()
	)
	actions.add_child(tesla_btn)
	vbox.add_child(actions)
	var base_row = HBoxContainer.new()
	base_row.add_theme_constant_override("separation", 8)
	for pair in [["Solar Panel", "solar_panel"], ["Purifier", "water_purifier"], ["Greenhouse", "greenhouse"], ["Steel Wall", "steel_wall"]]:
		var btn_label: String = pair[0]
		var struct_id: String = pair[1]
		var b = Button.new()
		b.text = btn_label
		b.pressed.connect(func():
			var bs = get_node_or_null("/root/BaseSystem")
			var inv = get_node_or_null("/root/InventoryManager")
			var wp = get_node_or_null("/root/WorldProgression")
			var reg: int = int(wp.current_region) if wp != null else 1
			var bid: String = "base_r%d" % reg
			var pos: Vector3 = _player_ref.global_position if is_instance_valid(_player_ref) else Vector3.ZERO
			if bs == null or not bs.bases.has(bid):
				show_banner("CLAIM BASE FIRST", Palette.WARNING)
			elif inv != null and inv.spend_resources(bs.STRUCTURE_CATALOG[struct_id]["cost"]):
				var res: Dictionary = bs.place_structure(bid, struct_id, pos)
				if res.get("success", false):
					show_banner("BUILT: %s!" % btn_label.to_upper(), Palette.SUCCESS)
				else:
					show_banner("OUT OF BASE RANGE", Palette.WARNING)
			else:
				show_banner("INSUFFICIENT MATERIALS", Palette.WARNING)
			_refresh_survival_overlay()
		)
		base_row.add_child(b)
	vbox.add_child(base_row)
	var trader_row = HBoxContainer.new()
	trader_row.add_theme_constant_override("separation", 8)
	for offer in [["Trade: Board (Rex)", "mech_rex", "scrap_metal", 5, "electronic_board"], ["Trade: Medkit (Elena)", "doc_elena", "scrap_metal", 4, "medkit"]]:
		var t_label: String = offer[0]
		var npc_id: String = offer[1]
		var give_id: String = offer[2]
		var base_cost: int = int(offer[3])
		var recv_id: String = offer[4]
		var tb = Button.new()
		tb.text = t_label
		tb.pressed.connect(func():
			var npc = get_node_or_null("/root/NPCSystem")
			if npc == null:
				return
			var res: Dictionary = npc.trade_with_npc(npc_id, give_id, base_cost, recv_id, 1)
			if res.get("success", false):
				show_banner("TRADED %d SCRAP FOR %s!" % [int(res.get("cost", base_cost)), recv_id.to_upper()], Palette.SUCCESS)
			else:
				show_banner("NEED %d SCRAP" % int(res.get("cost", base_cost)), Palette.WARNING)
			_refresh_survival_overlay()
		)
		trader_row.add_child(tb)
	var drop_btn = Button.new()
	drop_btn.text = "Supply Drop"
	drop_btn.pressed.connect(func():
		var evs = get_node_or_null("/root/EventSystem")
		var wp = get_node_or_null("/root/WorldProgression")
		var reg: int = int(wp.current_region) if wp != null else 1
		var pos: Vector3 = _player_ref.global_position if is_instance_valid(_player_ref) else Vector3.ZERO
		if evs != null:
			if evs.active_events.size() >= 2:
				show_banner("CLEAR ACTIVE DROPS FIRST", Palette.WARNING)
			else:
				evs.trigger_supply_drop(reg, pos + Vector3(3.5, 0.0, 3.5))
		_refresh_survival_overlay()
	)
	trader_row.add_child(drop_btn)
	vbox.add_child(trader_row)
	var close_btn = Button.new()
	close_btn.text = "Close"
	close_btn.pressed.connect(func(): _survival_overlay.visible = false)
	vbox.add_child(close_btn)
	add_child(_survival_overlay)

func _toggle_survival_overlay() -> void:
	if _survival_overlay == null:
		_setup_survival_overlay()
	_survival_overlay.visible = not _survival_overlay.visible
	if _survival_overlay.visible:
		_refresh_survival_overlay()

func _refresh_survival_overlay() -> void:
	if _survival_body == null:
		return
	var lines: Array[String] = []
	var needs = get_node_or_null("/root/NeedsSystem")
	if needs != null:
		var s: Dictionary = needs.get_snapshot()
		lines.append("Needs: Hunger %d%% | Thirst %d%% | Fatigue %d%% | Sanity %d%% | Temp %.1fC" % [
			int(s.get("hunger", 100)), int(s.get("thirst", 100)),
			int(s.get("fatigue", 0)), int(s.get("sanity", 100)),
			float(s.get("body_temp_c", 37.0))
		])
	var qs = get_node_or_null("/root/QuestSystem")
	if qs != null:
		lines.append("Active Quests: %d | Completed: %d" % [qs.active_quests.size(), qs.completed_quests.size()])
	var fac = get_node_or_null("/root/FactionSystem")
	if fac != null:
		lines.append("Factions: Survivors (%s) | Scavengers (%s) | Military (%s)" % [
			fac.get_standing("survivors"), fac.get_standing("scavengers"), fac.get_standing("military")
		])
	var bs = get_node_or_null("/root/BaseSystem")
	if bs != null:
		lines.append("Claimed Bases: %d" % bs.bases.size())
	_survival_body.text = "\n\n".join(lines)

func _connect_world_systems() -> void:
	if _survival_label == null:
		_survival_label = Label.new()
		_survival_label.name = "SurvivalStatusLabel"
		_survival_label.position = Vector2(18, 260)
		_survival_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_survival_label.add_theme_font_size_override("font_size", 14)
		_survival_label.add_theme_constant_override("outline_size", 4)
		_survival_label.add_theme_color_override("font_color", Palette.TEXT_MUTED)
		add_child(_survival_label)
	var needs = get_node_or_null("/root/NeedsSystem")
	if needs != null:
		needs.needs_changed.connect(func(snap: Dictionary):
			if _survival_label != null:
				var h: int = int(snap.get("hunger", 100))
				var t: int = int(snap.get("thirst", 100))
				var min_need: int = mini(h, t)
				var col: Color = Palette.DANGER if min_need < 25 else (Palette.WARNING if min_need < 50 else Palette.TEXT_MUTED)
				_survival_label.add_theme_color_override("font_color", col)
				_survival_label.text = "HUNGER %d%%  |  THIRST %d%%  |  TEMP %.1fC" % [
					h,
					t,
					float(snap.get("body_temp_c", 37.0))
				]
		)
		needs.critical_need.connect(func(need_name: String, _val: float):
			show_banner("CRITICAL: %s" % need_name.to_upper(), Palette.DANGER)
		)
	var evs = get_node_or_null("/root/EventSystem")
	if evs != null:
		evs.event_started.connect(func(_eid: String, data: Dictionary):
			show_banner("WORLD EVENT: %s" % str(data.get("type", "event")).replace("_", " ").to_upper(), Palette.WARNING)
		)
		evs.event_resolved.connect(func(_eid: String, success: bool, _rew: Dictionary):
			if success:
				show_banner("WORLD EVENT CLEARED!", Palette.SUCCESS)
		)
	var zhd = get_node_or_null("/root/ZombieHordeDirector")
	if zhd != null:
		zhd.horde_event_started.connect(func(_rid: int, intensity: float):
			var audio_h = get_node_or_null("/root/AudioManager")
			if audio_h != null:
				audio_h.play_cue("klaxon")
			show_banner("HORDE INBOUND! (x%.1f)" % intensity, Palette.DANGER)
		)
		zhd.horde_event_ended.connect(func(_rid: int):
			show_banner("HORDE REPELLED", Palette.SUCCESS)
		)
	var qs = get_node_or_null("/root/QuestSystem")
	if qs != null:
		if _quest_chip_label == null:
			_quest_chip_label = Label.new()
			_quest_chip_label.name = "QuestChipLabel"
			_quest_chip_label.position = Vector2(18, 286)
			_quest_chip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_quest_chip_label.add_theme_font_size_override("font_size", 14)
			_quest_chip_label.add_theme_constant_override("outline_size", 4)
			_quest_chip_label.add_theme_color_override("font_color", Palette.INFO)
			add_child(_quest_chip_label)
		_refresh_quest_chip()
		qs.quest_started.connect(func(qid: String):
			show_banner("QUEST STARTED: %s" % qid.replace("_", " ").to_upper(), Palette.INFO)
			_refresh_quest_chip()
		)
		qs.quest_updated.connect(func(_qid: String, _step: int):
			_refresh_quest_chip()
		)
		qs.quest_completed.connect(func(qid: String, _end: String):
			show_banner("QUEST COMPLETE: %s" % qid.replace("_", " ").to_upper(), Palette.SUCCESS)
			_refresh_quest_chip()
		)

func _refresh_quest_chip() -> void:
	if _quest_chip_label == null:
		return
	var qs = get_node_or_null("/root/QuestSystem")
	if qs == null or qs.active_quests.is_empty():
		_quest_chip_label.text = ""
		return
	var qid: String = str(qs.active_quests.keys()[0])
	var q: Dictionary = qs.active_quests[qid]
	_quest_chip_label.text = "QUEST: %s (%d/%d)" % [
		qid.replace("_", " ").to_upper(),
		int(q.get("step", 0)),
		int(q.get("total_steps", 1))
	]

func _on_target_changed(info: Dictionary) -> void:
	if target_panel == null or target_label == null:
		return
	if not info.get("active", false):
		target_panel.visible = false
		return
	target_panel.visible = true
	var t_name = str(info.get("name", "Target"))
	var tier = int(info.get("tier", 0))
	var hp = int(info.get("hp", 0))
	var max_hp = int(info.get("max_hp", 0))
	var can_hit = bool(info.get("can_hit", true))
	if tier > 0:
		var text: String = "%s (T%d)  |  HP %d/%d" % [t_name, tier, hp, max_hp]
		if info.has("structural_analysis"):
			var sa: Dictionary = info["structural_analysis"]
			var yield_amt: int = int(sa.get("estimated_yield", 0))
			if can_hit:
				text += "  |  %d%%  |  ~%d yield" % [int(sa.get("integrity_pct", 100)), yield_amt]
			else:
				text += "  |  Need %s" % str(sa.get("recommended_tool", "Upgrade"))
		target_label.text = text
	else:
		target_label.text = "%s  |  HP %d/%d" % [t_name, hp, max_hp]
	target_label.add_theme_color_override("font_color", Palette.SECONDARY if can_hit else Palette.DANGER)

func _on_overcharge_changed(remaining: float) -> void:
	if notice_banner == null:
		return
	if remaining > 0.0:
		notice_banner.text = "OVERCHARGE: %.1fs (2x DMG)" % remaining
		notice_banner.modulate = Palette.PRIMARY
		notice_banner.visible = true
	else:
		notice_banner.visible = false

func _on_dodge_cooldown_changed(ready: bool) -> void:
	if dodge_button == null:
		return
	dodge_button.disabled = not ready
	dodge_button.text = "DODGE" if ready else "WAIT"

func _on_rifle_cooldown_changed(ready: bool) -> void:
	if fire_button == null:
		return
	fire_button.disabled = not ready
	fire_button.text = "FIRE" if ready else "..."

func _on_grenade_cooldown_changed(ready: bool) -> void:
	if grenade_button != null:
		grenade_button.disabled = not ready

func _on_streak_updated(count: int, multiplier: float) -> void:
	if count >= 2:
		var bonus_pct = int((multiplier - 1.0) * 100)
		show_banner("%dx SALVAGE STREAK (+%d%% BONUS)" % [count, bonus_pct], Palette.WARNING if count < 4 else Palette.PRIMARY)

func _on_player_damaged(_amount: float) -> void:
	if damage_flash == null:
		return
	damage_flash.color = Palette.DANGER
	damage_flash.color.a = 0.34
	var t = create_tween()
	t.tween_property(damage_flash, "color:a", 0.0, 0.28)

func _on_combo_changed(step: int) -> void:
	if attack_button == null:
		return
	attack_button.text = "SMASH\n[CRIT!]" if step == 2 else "SMASH"

func _on_player_attack(res: Dictionary) -> void:
	if res.get("deflected", false):
		show_deflection_notice(int(res.get("required_tier", 1)))

func _on_player_health_changed(current: float, max_hp: float) -> void:
	if hp_bar != null:
		hp_bar.max_value = max_hp
		hp_bar.value = current
		var ratio = current / max(max_hp, 1.0)
		if ratio < 0.25:
			hp_bar.modulate = Palette.DANGER
			if not _low_hp_warned:
				_low_hp_warned = true
				show_banner("LOW HP! FIND MEDKIT OR REST", Palette.DANGER)
		elif ratio < 0.50:
			hp_bar.modulate = Palette.WARNING
			_low_hp_warned = false
		else:
			hp_bar.modulate = Color.WHITE
			_low_hp_warned = false

func _on_player_stamina_changed(current: float, max_stam: float) -> void:
	if stamina_bar != null:
		stamina_bar.max_value = max_stam
		stamina_bar.value = current
		stamina_bar.modulate = Palette.WARNING if current < 28.0 else Color.WHITE

func show_banner(msg: String, color: Color = Palette.DANGER) -> void:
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
	show_banner("HARDNESS TOO HIGH - REQUIRES %s (TIER %d)" % [tool_name.to_upper(), required_tier], Palette.DANGER)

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
		var text = "%s\nNext Tool: %s (Tier %d | DMG %d -> %d)\nRequired:\n" % [
			_active_bench.bench_title,
			str(next_up["name"]),
			int(next_up["tier"]),
			int(inv.equipped_tool_damage),
			int(next_up["damage"])
		]
		var cost: Dictionary = next_up.get("cost", {})
		for item in cost:
			var have = inv.get_item_count(item)
			var needed = int(cost[item])
			text += "- %s: %d / %d\n" % [item.replace("_", " ").capitalize(), have, needed]
		bench_label.text = text
		upgrade_button.visible = true
		upgrade_button.disabled = not inv.can_afford(cost)
	
	if craft_perk_button != null:
		var next_p = inv.get_next_perk()
		if next_p.is_empty():
			craft_perk_button.visible = false
		else:
			craft_perk_button.visible = true
			var pcost: Dictionary = next_p.get("cost", {})
			var parts: Array[String] = []
			for k in pcost:
				parts.append("%d %s" % [int(pcost[k]), str(k).replace("_", " ").capitalize()])
			craft_perk_button.text = "Craft %s (%s)" % [str(next_p["name"]), ", ".join(parts)]
			craft_perk_button.disabled = not inv.can_afford(pcost)
	if smelt_button != null:
		smelt_button.disabled = not inv.can_afford(inv.SMELT_COST)
	if craft_medkit_button != null:
		craft_medkit_button.disabled = not inv.can_afford(inv.MEDKIT_CRAFT_COST)
	if cook_button != null:
		var rec: Dictionary = inv.get_next_stat_recipe()
		var rcost: Dictionary = rec.get("cost", {})
		var rparts: Array[String] = []
		for k in rcost:
			rparts.append("%d %s" % [int(rcost[k]), ItemCatalog.get_display_name(str(k))])
		cook_button.text = "%s (%s)" % [str(rec["name"]), ", ".join(rparts)]
		cook_button.disabled = not inv.can_afford(rcost)
	if refine_titanium_button != null:
		refine_titanium_button.disabled = not inv.can_afford(inv.REFINE_TITANIUM_COST)
	if refine_super_button != null:
		refine_super_button.disabled = not inv.can_afford(inv.REFINE_SUPERCONDUCTOR_COST)
	var ctb = find_child("CraftTripmineButton", true, false) as Button
	if ctb != null:
		ctb.disabled = not inv.can_afford(inv.TRIPMINE_COST)
	var scb = find_child("SynthCompositeButton", true, false) as Button
	if scb != null:
		scb.disabled = not inv.can_synthesize_composite()
	var ffb = find_child("ForgeFastenersButton", true, false) as Button
	if ffb != null:
		ffb.disabled = not inv.can_forge_fasteners()

func _on_craft_tripmine_pressed() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null and inv.try_craft_tripmine():
		_refresh_bench_ui()
		show_banner("CRAFTED +2 SCRAP TRIPMINES", Palette.WARNING)
	else:
		show_banner("NEED 4 SCRAP METAL & 1 ELECTRONIC BOARD", Palette.DANGER)

func _on_synth_composite_pressed() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null and inv.try_synthesize_composite():
		_refresh_bench_ui()
		show_banner("SYNTHESIZED +1 TITANIUM PLATE", Palette.SECONDARY)
	else:
		show_banner("NEED 4 SCRAP PLASTIC & 2 SCRAP RESIN", Palette.DANGER)

func _on_forge_fasteners_pressed() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null and inv.try_forge_fasteners():
		_refresh_bench_ui()
		show_banner("FORGED +3 SCRAP METAL", Palette.PRIMARY)
	else:
		show_banner("NEED 4 INDUSTRIAL NAILS & 2 SCRAP WOOD", Palette.DANGER)

func _on_weather_changed(wname: String, desc: String, _bonus: float) -> void:
	if wname != "CLEAR":
		show_banner("WEATHER SHIFT: %s" % desc, Palette.WARNING)
	else:
		show_banner("ATMOSPHERE CLEAR: NORMAL SALVAGE CONDITIONS", Palette.SECONDARY)
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null:
		_update_region_display(wp.current_region)

func _on_craft_perk_pressed() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null and inv.try_craft_next_perk():
		_refresh_bench_ui()
		show_banner("PASSIVE PERK UNLOCKED!", Palette.SUCCESS)

func _on_upgrade_pressed() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null and inv.try_upgrade_next_tool():
		_refresh_bench_ui()
		show_banner("TOOL UPGRADED TO TIER %d!" % inv.equipped_tool_tier, Palette.SUCCESS)

func _on_craft_grenade_pressed() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null and inv.try_craft_grenade():
		_refresh_bench_ui()
		show_banner("CRAFTED +2 SCRAP GRENADES", Palette.PRIMARY)
	else:
		show_banner("NEED 4 SCRAP METAL & 1 COPPER WIRE", Palette.DANGER)

func _on_craft_rifle_pressed() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null and inv.try_craft_rifle():
		_refresh_rifle_ui()
		_refresh_bench_ui()
		show_banner("SCRAP RIFLE UNLOCKED! USE FIRE BUTTON", Palette.INFO)
	else:
		show_banner("NEED 12 SCRAP METAL & 4 COPPER WIRE", Palette.DANGER)

func _on_smelt_pressed() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null and inv.try_smelt_wood_to_metal():
		_refresh_bench_ui()
		show_banner("SMELTED +2 SCRAP METAL", Palette.ACCENT)
	else:
		show_banner("NEED 4 SCRAP WOOD", Palette.DANGER)

func _on_craft_medkit_pressed() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null and inv.try_craft_medkit():
		_refresh_bench_ui()
		show_banner("FIELD PATCH APPLIED (+45 HP)", Palette.SUCCESS)
	else:
		show_banner("NEED 3 SCRAP WOOD & 2 SCRAP METAL", Palette.DANGER)

func _on_cook_stat_pressed() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null and inv.try_cook_next_stat():
		_refresh_bench_ui()
		show_banner("PERMANENT STAT UPGRADED!", Palette.SUCCESS)
	else:
		show_banner("INSUFFICIENT MATERIALS TO COOK", Palette.DANGER)

func _on_refine_titanium_pressed() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null and inv.try_refine_titanium():
		_refresh_bench_ui()
		show_banner("REFINED +1 TITANIUM PLATE!", Palette.INFO)
	else:
		show_banner("NEED 10 SCRAP METAL TO REFINE", Palette.DANGER)

func _on_refine_super_pressed() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null and inv.try_refine_superconductor():
		_refresh_bench_ui()
		show_banner("SYNTHESIZED +1 SUPERCONDUCTOR!", Palette.ACCENT)
	else:
		show_banner("NEED 8 COPPER WIRE TO SYNTHESIZE", Palette.DANGER)

func _refresh_rifle_ui() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	var unlocked = inv != null and inv.has_rifle
	if fire_button != null:
		fire_button.visible = unlocked
	if craft_rifle_button != null:
		craft_rifle_button.visible = not unlocked
		if not unlocked and inv != null:
			craft_rifle_button.disabled = not inv.can_afford(inv.RIFLE_COST)

func _on_rest_pressed() -> void:
	if _active_bench != null:
		_active_bench.rest_and_save()
		show_banner("HP RESTORED & PROGRESS SAVED", Palette.SUCCESS)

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
		if _active_hub.target_region == 4:
			var audio = get_node_or_null("/root/AudioManager")
			if audio != null:
				audio.play_cue("klaxon")
			show_banner("SHUTTLE CARRIER RESTORED — EXTRACTION READY!", Palette.WARNING)
		else:
			show_banner("TRANSPORT REPAIRED! ROUTE UNLOCKED.", Palette.SUCCESS)

func _on_travel_pressed() -> void:
	if _active_hub != null:
		if _active_hub.target_region == 4:
			var audio = get_node_or_null("/root/AudioManager")
			if audio != null:
				audio.play_cue("klaxon")
			show_banner("ORBITAL EXTRACTION INITIATED — STAND BY!", Palette.WARNING)
		_active_hub.travel()

func _on_extraction_completed() -> void:
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play_cue("poi")
	transport_prompt.visible = false
	bench_prompt.visible = false
	if victory_summary != null:
		var wp = get_node_or_null("/root/WorldProgression")
		if wp != null:
			var eval: Dictionary = wp.evaluate_expedition_rating()
			victory_summary.text = "%s\n\nVeteran Scavenger (+25%% DMG) Unlocked — Continue Exploring!" % eval.get("summary_text", "")
	victory_overlay.visible = true
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null:
		_update_tool_display(inv.equipped_tool_tier)

func _on_copy_log_pressed() -> void:
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null:
		var eval: Dictionary = wp.evaluate_expedition_rating()
		var log_text = eval.get("summary_text", "DISMANTLE WORLD EXTRACTION COMPLETE")
		if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
			DisplayServer.clipboard_set(log_text)
		show_banner("EXPEDITION LOG COPIED TO CLIPBOARD!", Palette.SUCCESS)

func _on_reset_button_pressed() -> void:
	if not _reset_confirm_active:
		_reset_confirm_active = true
		reset_button.text = "CONFIRM RESET? (TAP AGAIN)"
		reset_button.modulate = Palette.DANGER
		show_banner("TAP AGAIN TO RESET EXPEDITION PROGRESS", Palette.WARNING)
		return
	_cancel_reset_confirm()
	_on_new_game_pressed()

func _on_new_game_pressed() -> void:
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.reset_save()
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null:
		inv.inventory.clear()
		inv.unlocked_perks.clear()
		inv.has_rifle = false
		inv.upgrade_tool(1, 25.0)
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null:
		wp.reset_state()
	victory_overlay.visible = false
	pause_overlay.visible = false
	var whm = get_node_or_null("/root/WorldHopManager")
	if whm != null:
		whm.load_initial_region(1)
	if inv != null:
		inv.add_item("scrap_grenade", 2)
	_refresh_rifle_ui()
	_update_inventory_display()
	_update_objective()
	show_banner("NEW EXPEDITION STARTED", Palette.ACCENT)

func _toggle_pause_menu() -> void:
	_cancel_reset_confirm()
	if field_log_overlay != null:
		field_log_overlay.visible = false
	pause_overlay.visible = not pause_overlay.visible
	if pause_overlay.visible:
		_refresh_pause_menu()

func _setup_field_log_overlay() -> void:
	field_log_overlay = PanelContainer.new()
	field_log_overlay.name = "FieldLogOverlay"
	field_log_overlay.visible = false
	field_log_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 60)
	margin.add_theme_constant_override("margin_right", 60)
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_bottom", 40)
	field_log_overlay.add_child(margin)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)
	
	var title_lbl = Label.new()
	title_lbl.text = "EXPEDITION FIELD LOG & SALVAGE CODEX"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_color_override("font_color", Palette.ACCENT)
	vbox.add_child(title_lbl)
	
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)
	
	field_log_content_label = Label.new()
	field_log_content_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field_log_content_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll.add_child(field_log_content_label)
	
	var close_btn = Button.new()
	close_btn.name = "CloseFieldLogButton"
	close_btn.text = "Return to Expedition Menu"
	close_btn.pressed.connect(func(): field_log_overlay.visible = false)
	vbox.add_child(close_btn)
	
	add_child(field_log_overlay)
	field_log_overlay.add_theme_stylebox_override("panel", _make_box(Color(Palette.BG.r, Palette.BG.g, Palette.BG.b, 0.95), Palette.BORDER, 12, 2))

func _toggle_field_log() -> void:
	if field_log_overlay == null:
		return
	field_log_overlay.visible = not field_log_overlay.visible
	if field_log_overlay.visible:
		_refresh_field_log()

func _refresh_field_log() -> void:
	if field_log_content_label == null:
		return
	var wp = get_node_or_null("/root/WorldProgression")
	var save = get_node_or_null("/root/SaveSystem")
	var inv = get_node_or_null("/root/InventoryManager")
	
	var lines: Array[String] = []
	lines.append("=== REGIONAL DISMANTLE PROGRESS ===")
	var r_names = {1: "Rust Basin", 2: "Drowned Sector", 3: "Crater Colony"}
	for rid in [1, 2, 3]:
		var r_name = r_names.get(rid, "Unknown")
		var tower_on = wp != null and wp.has_milestone(rid, "link_tower_active")
		var boss_down = wp != null and wp.has_milestone(rid, "boss_defeated")
		var destroyed = save.get_region_destroyed_count(rid) if save != null else 0
		var total_b = int(SaveSystem.REGION_TOTAL_BREAKABLES.get(rid, 0))
		var pct = int((float(destroyed) / max(total_b, 1)) * 100.0)
		lines.append("• Region %d: %s | Tower: %s | Boss: %s | Salvaged: %d/%d (%d%%)" % [
			rid, r_name,
			"ONLINE" if tower_on else "OFFLINE",
			"DEFEATED" if boss_down else "ACTIVE",
			destroyed, total_b, pct
		])
	
	lines.append("\n=== SALVAGE MATERIAL CODEX ===")
	var materials = [
		"scrap_metal", "scrap_wood", "rubber_scrap", "copper_wire",
		"electronic_board", "induction_motor", "titanium_plate",
		"superconductor", "fusion_cell", "overcharge", "scrap_grenade", "scrap_tripmine"
	]
	for m in materials:
		var held = inv.get_item_count(m) if inv != null else 0
		var display_name = ItemCatalog.get_display_name(m)
		var desc = ItemCatalog.get_description(m)
		var rare_tag = " [RARE]" if ItemCatalog.is_rare(m) else ""
		lines.append("• %s%s (In Pack: %d)\n   %s" % [display_name, rare_tag, held, desc])
	
	field_log_content_label.text = "\n".join(lines)

func _refresh_pause_menu() -> void:
	var wp = get_node_or_null("/root/WorldProgression")
	if wp == null:
		return
	var r2_open = wp.can_hop(2)
	var r3_open = wp.can_hop(3)
	travel_r1_btn.disabled = (wp.current_region == 1)
	travel_r2_btn.disabled = (not r2_open) or (wp.current_region == 2)
	travel_r3_btn.disabled = (not r3_open) or (wp.current_region == 3)
	travel_r2_btn.text = "Fast-Travel: Drowned Sector" if r2_open else "Fast-Travel: Drowned Sector [LOCKED]"
	travel_r3_btn.text = "Fast-Travel: Crater Colony" if r3_open else "Fast-Travel: Crater Colony [LOCKED]"
	if build_summary_label != null:
		var inv = get_node_or_null("/root/InventoryManager")
		var perks_str = "None"
		var rifle_str = "Locked"
		if inv != null:
			if not inv.unlocked_perks.is_empty():
				var names: Array[String] = []
				for p in inv.unlocked_perks:
					names.append(str(p).replace("_", " ").capitalize())
				perks_str = ", ".join(names)
			if inv.has_rifle:
				rifle_str = "Scrap Rifle"
		var save = get_node_or_null("/root/SaveSystem")
		var time_str = save.get_formatted_time_played() if save != null else "00:00"
		var d_cnt = save.stat_objects_dismantled if save != null else 0
		var e_cnt = save.stat_enemies_defeated if save != null else 0
		var b_cnt = wp.get_bosses_defeated_count()
		var m_cnt = wp.get_mastered_regions_count()
		var p_cnt = wp.get_discovered_pois_count()
		var reg_done = save.get_region_destroyed_count(wp.current_region) if save != null else 0
		var reg_tot = int(SaveSystem.REGION_TOTAL_BREAKABLES.get(wp.current_region, 0))
		var tier_n = inv.equipped_tool_tier if inv != null else 1
		var cook_str = inv.get_cook_summary() if inv != null else "+0HP +0Stam +0%DMG"
		build_summary_label.text = "Region %d (%d/%d)  |  Time: %s  |  Tool T%d  |  Cooked: %s\nPerks: %s  |  Ranged: %s\nDismantled: %d  |  Defeated: %d  |  Bosses: %d/3  |  Mastery: %d/3  |  POIs: %d/4" % [wp.current_region, reg_done, reg_tot, time_str, tier_n, cook_str, perks_str, rifle_str, d_cnt, e_cnt, b_cnt, m_cnt, p_cnt]
	if mute_button != null:
		var audio = get_node_or_null("/root/AudioManager")
		mute_button.text = audio.get_volume_label() if audio != null else "Audio: 100%"
	var save_opt = get_node_or_null("/root/SaveSystem")
	if haptics_button != null:
		var hap = save_opt == null or save_opt.saved_haptics
		haptics_button.text = "Haptics: ON" if hap else "Haptics: OFF"
	if shake_button != null:
		var shk = save_opt == null or save_opt.saved_shake
		shake_button.text = "Camera Shake: ON" if shk else "Camera Shake: OFF"
	if hazard_button != null:
		if wp.game_completed:
			hazard_button.disabled = false
			hazard_button.text = "Hazard Protocol: %s (+50%% Scrap, 1.5x Dmg)" % ("ON" if wp.hazard_mode else "OFF")
		else:
			hazard_button.disabled = true
			hazard_button.text = "Hazard Protocol [Locked: Complete Extraction]"

func _on_hazard_pressed() -> void:
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null:
		var active = wp.toggle_hazard_mode()
		_refresh_pause_menu()
		var inv = get_node_or_null("/root/InventoryManager")
		if inv != null:
			_update_tool_display(inv.equipped_tool_tier)
		show_banner("HAZARD PROTOCOL: %s!" % ("ACTIVATED (+50% SCRAP, 1.5x DMG)" if active else "DEACTIVATED"), Palette.WARNING if active else Palette.TEXT_MUTED)

func _on_haptics_pressed() -> void:
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.saved_haptics = not save.saved_haptics
		save.save_all()
	_refresh_pause_menu()

func _on_shake_pressed() -> void:
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.saved_shake = not save.saved_shake
		save.save_all()
	_refresh_pause_menu()

func _on_mute_pressed() -> void:
	var audio = get_node_or_null("/root/AudioManager")
	var save = get_node_or_null("/root/SaveSystem")
	if audio != null:
		var step = audio.cycle_volume()
		if save != null:
			save.saved_volume_step = step
			save.saved_muted = audio.is_muted
			save.save_all()
	elif save != null:
		save.save_all()
	_refresh_pause_menu()

func _on_extraction_countdown_started(duration: float) -> void:
	show_banner("ORBITAL SHUTTLE CHARGING — DEFEND THE PAD (%ds)!" % int(duration), Palette.WARNING)

func _on_extraction_countdown_tick(seconds_left: int) -> void:
	if seconds_left <= 5 and seconds_left > 0:
		show_banner("ORBITAL LAUNCH IN %d SECONDS..." % seconds_left, Palette.DANGER)

func _on_quick_save_pressed() -> void:
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.save_all()
	pause_overlay.visible = false
	show_banner("PROGRESS SAVED", Palette.SUCCESS)

func _fast_travel(region_id: int) -> void:
	pause_overlay.visible = false
	var whm = get_node_or_null("/root/WorldHopManager")
	if whm != null:
		whm.request_hop(region_id)

func _update_objective() -> void:
	if objective_label == null:
		return
	var wp = get_node_or_null("/root/WorldProgression")
	if wp == null:
		return
	var linked = wp.has_milestone(wp.current_region, "link_tower_active")
	var link_str = "Link Tower: ONLINE" if linked else "Link Tower: OFFLINE"
	match wp.current_region:
		1:
			var goal = "Board Armored Rail Tram" if wp.can_hop(2) else "Upgrade Tool & Repair Armored Rail Tram"
			objective_label.text = "OBJECTIVE: %s  |  %s" % [goal, link_str]
		2:
			var goal = "Board Cargo Submersible" if wp.can_hop(3) else "Scavenge Titanium & Repair Submersible"
			objective_label.text = "OBJECTIVE: %s  |  %s" % [goal, link_str]
		3:
			var goal = "Launch Orbital Shuttle!" if wp.can_hop(4) else "Gather Fusion Cells & Repair Orbital Shuttle"
			objective_label.text = "OBJECTIVE: %s  |  %s" % [goal, link_str]
		_:
			objective_label.text = "OBJECTIVE: Explore & Dismantle"

func _update_tool_display(tier: int) -> void:
	var tool_name = HardnessData.get_tool_name(tier)
	var wp = get_node_or_null("/root/WorldProgression")
	var vet_tag = " [VET]" if (wp != null and wp.game_completed) else ""
	var haz_tag = " [HAZARD]" if (wp != null and wp.hazard_mode) else ""
	var inv = get_node_or_null("/root/InventoryManager")
	var up_tag = ""
	if inv != null:
		var next_up = inv.get_next_upgrade()
		if not next_up.is_empty() and inv.can_afford(next_up.get("cost", {})):
			up_tag = " [UP!]"
	tool_label.text = "T%d %s%s%s%s" % [tier, tool_name, vet_tag, haz_tag, up_tag]
	var col = Palette.TEXT_MUTED
	match tier:
		2: col = Palette.TEXT
		3: col = Palette.SECONDARY
		4: col = Palette.INFO
		5: col = Palette.ACCENT
		6: col = Palette.PRIMARY
	tool_label.add_theme_color_override("font_color", col)

func _update_region_display(region_id: int) -> void:
	var base_txt = ""
	match region_id:
		1: base_txt = "Region 1: Rust Basin"
		2: base_txt = "Region 2: Drowned Sector"
		3: base_txt = "Region 3: Crater Colony"
		_: base_txt = "Region: Unknown"
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null and wp.active_weather != "CLEAR":
		base_txt += " [%s]" % wp.active_weather.replace("_", " ")
	region_label.text = base_txt

func _update_inventory_display() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv == null:
		return
	if grenade_button != null:
		var gcount = inv.get_item_count("scrap_grenade")
		grenade_button.text = "BOMB (%d)" % gcount
	if craft_grenade_button != null:
		craft_grenade_button.disabled = not inv.can_afford(inv.GRENADE_COST)
	if craft_rifle_button != null and not inv.has_rifle:
		craft_rifle_button.disabled = not inv.can_afford(inv.RIFLE_COST)
	if smelt_button != null:
		smelt_button.disabled = not inv.can_afford(inv.SMELT_COST)
	if craft_medkit_button != null:
		craft_medkit_button.disabled = not inv.can_afford(inv.MEDKIT_CRAFT_COST)
	if cook_button != null:
		var rec: Dictionary = inv.get_next_stat_recipe()
		var rcost: Dictionary = rec.get("cost", {})
		var rparts: Array[String] = []
		for k in rcost:
			rparts.append("%d %s" % [int(rcost[k]), ItemCatalog.get_display_name(str(k))])
		cook_button.text = "%s (%s)" % [str(rec["name"]), ", ".join(rparts)]
		cook_button.disabled = not inv.can_afford(rcost)
	if refine_titanium_button != null:
		refine_titanium_button.disabled = not inv.can_afford(inv.REFINE_TITANIUM_COST)
	if refine_super_button != null:
		refine_super_button.disabled = not inv.can_afford(inv.REFINE_SUPERCONDUCTOR_COST)
	var ctb = find_child("CraftTripmineButton", true, false) as Button
	if ctb != null:
		ctb.disabled = not inv.can_afford(inv.TRIPMINE_COST)
	var scb = find_child("SynthCompositeButton", true, false) as Button
	if scb != null:
		scb.disabled = not inv.can_synthesize_composite()
	var ffb = find_child("ForgeFastenersButton", true, false) as Button
	if ffb != null:
		ffb.disabled = not inv.can_forge_fasteners()
	var mb = find_child("MineButton", true, false) as Button
	if mb != null:
		var mcount = inv.get_item_count("scrap_tripmine")
		mb.text = "MINE (%d)" % mcount
		if mcount > 0:
			mb.add_theme_stylebox_override("normal", _make_box(Palette.WARNING, Palette.BORDER, 16, 2))
			mb.add_theme_color_override("font_color", Palette.BG)
		else:
			mb.add_theme_stylebox_override("normal", _make_box(Palette.SURFACE, Palette.BORDER, 16, 2))
			mb.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	
	var total_items := 0
	for k in inv.inventory:
		total_items += int(inv.inventory[k])
	var text = "Scrap (%d):\n" % total_items
	if inv.inventory.is_empty():
		text += "(empty)"
	else:
		var keys = inv.inventory.keys()
		keys.sort_custom(func(a, b): return int(inv.inventory[a]) > int(inv.inventory[b]))
		var shown := 0
		for item in keys:
			if shown >= 4:
				text += "+%d more...\n" % (keys.size() - 4)
				break
			text += "%s: %d\n" % [ItemCatalog.get_display_name(str(item)), int(inv.inventory[item])]
			shown += 1
	inventory_label.text = text

func update_inventory() -> void:
	_update_inventory_display()

func _on_inventory_changed(_item: String, _amt: int, _total: int) -> void:
	_update_inventory_display()
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null:
		_update_tool_display(inv.equipped_tool_tier)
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

func _on_hop_started(_from_region: int, _to_region: int) -> void:
	if hop_fade != null:
		hop_fade.color = Palette.BG
		hop_fade.color.a = 0.72

func _on_hop_completed(region_id: int) -> void:
	if hop_fade != null:
		var ft = create_tween()
		ft.tween_property(hop_fade, "color:a", 0.0, 0.35)
	_update_region_display(region_id)
	_update_objective()
	transport_prompt.visible = false
	bench_prompt.visible = false
	pause_overlay.visible = false
	_active_hub = null
	_active_bench = null
	show_banner("ARRIVED: %s" % region_label.text.to_upper(), Palette.INFO)

func _make_box(bg: Color, border: Color, radius: int = 10, border_w: int = 2) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

func _apply_industrial_style() -> void:
	var panel_sb = _make_box(Color(Palette.SURFACE.r, Palette.SURFACE.g, Palette.SURFACE.b, 0.92), Palette.BORDER, 10, 2)
	for p in [transport_prompt, bench_prompt, victory_overlay, pause_overlay, $SafeMargin/InventoryPanel, $SafeMargin/TopBarPanel]:
		if p is PanelContainer:
			p.add_theme_stylebox_override("panel", panel_sb)
	if objective_panel != null:
		objective_panel.add_theme_stylebox_override("panel", _make_box(Color(Palette.SURFACE.r, Palette.SURFACE.g, Palette.SURFACE.b, 0.88), Palette.BORDER, 8, 1))
	if target_panel != null:
		target_panel.add_theme_stylebox_override("panel", _make_box(Color(Palette.SURFACE.r, Palette.SURFACE.g, Palette.SURFACE.b, 0.88), Palette.BORDER, 8, 1))
	if boss_panel != null:
		boss_panel.add_theme_stylebox_override("panel", _make_box(Color(Palette.SURFACE_RAISED.r, Palette.SURFACE_RAISED.g, Palette.SURFACE_RAISED.b, 0.92), Palette.DANGER, 10, 2))
	if boss_hp_bar != null:
		boss_hp_bar.add_theme_stylebox_override("background", _make_box(Color(Palette.BG.r, Palette.BG.g, Palette.BG.b, 0.92), Palette.BORDER, 6, 1))
		boss_hp_bar.add_theme_stylebox_override("fill", _make_box(Palette.DANGER, Palette.DANGER, 6, 1))
	
	if hp_bar != null:
		hp_bar.add_theme_stylebox_override("background", _make_box(Color(Palette.BG.r, Palette.BG.g, Palette.BG.b, 0.92), Palette.BORDER, 6, 2))
		hp_bar.add_theme_stylebox_override("fill", _make_box(Palette.SECONDARY, Palette.SECONDARY, 6, 1))
	if stamina_bar != null:
		stamina_bar.add_theme_stylebox_override("background", _make_box(Color(Palette.BG.r, Palette.BG.g, Palette.BG.b, 0.92), Palette.BORDER, 5, 1))
		stamina_bar.add_theme_stylebox_override("fill", _make_box(Palette.INFO, Palette.INFO, 5, 1))
	
	if attack_button != null:
		attack_button.add_theme_stylebox_override("normal", _make_box(Palette.PRIMARY, Palette.PRIMARY, 28, 3))
		attack_button.add_theme_stylebox_override("pressed", _make_box(Color(Palette.PRIMARY.r * 0.75, Palette.PRIMARY.g * 0.75, Palette.PRIMARY.b * 0.75, 1.0), Palette.TEXT, 28, 3))
		attack_button.add_theme_stylebox_override("hover", _make_box(Color(Palette.PRIMARY.r * 1.1, Palette.PRIMARY.g * 1.1, Palette.PRIMARY.b * 1.1, 1.0), Palette.TEXT, 28, 3))
	
	if fire_button != null:
		fire_button.add_theme_stylebox_override("normal", _make_box(Palette.INFO, Palette.INFO, 20, 2))
		fire_button.add_theme_stylebox_override("pressed", _make_box(Color(Palette.INFO.r * 0.75, Palette.INFO.g * 0.75, Palette.INFO.b * 0.75, 1.0), Palette.TEXT, 20, 2))
		fire_button.add_theme_stylebox_override("hover", _make_box(Color(Palette.INFO.r * 1.1, Palette.INFO.g * 1.1, Palette.INFO.b * 1.1, 1.0), Palette.TEXT, 20, 2))
	
	if dodge_button != null:
		dodge_button.add_theme_stylebox_override("normal", _make_box(Palette.SURFACE_RAISED, Palette.BORDER, 20, 2))
		dodge_button.add_theme_stylebox_override("pressed", _make_box(Palette.SURFACE, Palette.BORDER, 20, 2))
		dodge_button.add_theme_stylebox_override("hover", _make_box(Palette.METAL_MID, Palette.BORDER, 20, 2))
	
	if grenade_button != null:
		grenade_button.add_theme_stylebox_override("normal", _make_box(Palette.WARNING, Palette.WARNING, 18, 2))
		grenade_button.add_theme_stylebox_override("pressed", _make_box(Color(Palette.WARNING.r * 0.75, Palette.WARNING.g * 0.75, Palette.WARNING.b * 0.75, 1.0), Palette.TEXT, 18, 2))
		grenade_button.add_theme_stylebox_override("hover", _make_box(Color(Palette.WARNING.r * 1.1, Palette.WARNING.g * 1.1, Palette.WARNING.b * 1.1, 1.0), Palette.TEXT, 18, 2))

func _process(_delta: float) -> void:
	if _player_ref != null and is_instance_valid(_player_ref):
		var mag_btn = find_child("MagButton", true, false) as Button
		if mag_btn != null:
			if _player_ref._magnet_cooldown > 0.0:
				mag_btn.text = "MAG (%.0fs)" % ceil(_player_ref._magnet_cooldown)
				mag_btn.disabled = true
			else:
				mag_btn.text = "MAG [RDY]"
				mag_btn.disabled = false
	
	if boss_panel == null:
		return
	var players = get_tree().get_nodes_in_group("player")
	if players.is_empty() or not (players[0] is Node3D):
		boss_panel.visible = false
		return
	var ppos = (players[0] as Node3D).global_position
	var active_boss: EnemyUnit = null
	for b in get_tree().get_nodes_in_group("boss"):
		if b is EnemyUnit and is_instance_valid(b):
			if b.global_position.distance_to(ppos) <= 13.5 or b.current_health < b.max_health:
				active_boss = b
				break
	if active_boss != null:
		boss_panel.visible = true
		var enraged: bool = active_boss.current_health <= active_boss.max_health * 0.5
		var tag: String = "BOSS [ENRAGED]" if enraged else "BOSS"
		boss_name_label.text = "%s: %s (%d / %d)" % [tag, active_boss.enemy_name.to_upper(), int(active_boss.current_health), int(active_boss.max_health)]
		boss_hp_bar.modulate = Palette.WARNING if enraged else Color.WHITE
		boss_hp_bar.max_value = active_boss.max_health
		boss_hp_bar.value = active_boss.current_health
	else:
		boss_panel.visible = false
