class_name SurvivalOverlayPanel
extends RefCounted

static func build(hud: CanvasLayer) -> Dictionary:
	var overlay := PanelContainer.new()
	overlay.name = "SurvivalOverlay"
	overlay.visible = false
	overlay.custom_minimum_size = Vector2(560, 380)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	overlay.add_child(scroll)
	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 10)
	scroll.add_child(vbox)
	var title := Label.new()
	title.text = "SURVIVAL · CRAFTING · QUESTS"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Palette.PRIMARY)
	vbox.add_child(title)
	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(body)
	var actions := GridContainer.new()
	actions.columns = 4
	actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_theme_constant_override("h_separation", 8)
	actions.add_theme_constant_override("v_separation", 8)
	var eat_btn := Button.new()
	eat_btn.text = "Eat Ration"
	eat_btn.pressed.connect(func():
		var inv = hud.get_node_or_null("/root/InventoryManager")
		var needs = hud.get_node_or_null("/root/NeedsSystem")
		if inv != null and needs != null and inv.get_item_count("ration_pack") > 0:
			inv.remove_item("ration_pack", 1)
			needs.eat(30.0)
			hud.show_banner("ATE RATION (+30 HUNGER)", Palette.SUCCESS)
		else:
			hud.show_banner("NO RATION PACKS", Palette.WARNING)
		hud._refresh_survival_overlay()
	)
	actions.add_child(eat_btn)
	var drink_btn := Button.new()
	drink_btn.text = "Drink Water"
	drink_btn.pressed.connect(func():
		var inv = hud.get_node_or_null("/root/InventoryManager")
		var needs = hud.get_node_or_null("/root/NeedsSystem")
		if inv != null and needs != null and inv.get_item_count("clean_water") > 0:
			inv.remove_item("clean_water", 1)
			needs.drink(35.0)
			hud.show_banner("DRANK CLEAN WATER (+35 THIRST)", Palette.INFO)
		else:
			hud.show_banner("NO CLEAN WATER", Palette.WARNING)
		hud._refresh_survival_overlay()
	)
	actions.add_child(drink_btn)
	var cure_btn := Button.new()
	cure_btn.text = "Cure Infection"
	cure_btn.pressed.connect(func():
		var inv = hud.get_node_or_null("/root/InventoryManager")
		var inf = hud.get_node_or_null("/root/InfectionSystem")
		if inv != null and inf != null and inv.get_item_count("antibiotics") > 0:
			if inf.use_cure_item("antibiotics"):
				inv.remove_item("antibiotics", 1)
				hud.show_banner("INFECTION TREATED!", Palette.SUCCESS)
			else:
				hud.show_banner("NO INFECTION TO TREAT", Palette.INFO)
		else:
			hud.show_banner("NO ANTIBIOTICS", Palette.WARNING)
		hud._refresh_survival_overlay()
	)
	actions.add_child(cure_btn)
	var collect_btn := Button.new()
	collect_btn.text = "Collect Storage"
	collect_btn.pressed.connect(func():
		var bs = hud.get_node_or_null("/root/BaseSystem")
		var wp = hud.get_node_or_null("/root/WorldProgression")
		var reg: int = int(wp.current_region) if wp != null else 1
		var bid: String = "base_r%d" % reg
		var col: Dictionary = bs.collect_storage(bid) if bs != null else {}
		if col.is_empty():
			hud.show_banner("CAMP STORAGE EMPTY", Palette.INFO)
		else:
			hud.show_banner("COLLECTED CAMP STORAGE!", Palette.SUCCESS)
		hud._refresh_survival_overlay()
	)
	actions.add_child(collect_btn)
	var craft_btn := Button.new()
	craft_btn.text = "Craft Medkit"
	craft_btn.pressed.connect(func():
		var inv = hud.get_node_or_null("/root/InventoryManager")
		var cs = hud.get_node_or_null("/root/CraftingSystem")
		if inv != null and cs != null and cs.craft("medkit", inv, 1, 1).get("success", false):
			hud.show_banner("CRAFTED MEDKIT", Palette.SUCCESS)
		else:
			hud.show_banner("NEED 3 WOOD + 2 METAL", Palette.WARNING)
		hud._refresh_survival_overlay()
	)
	actions.add_child(craft_btn)
	var base_btn := Button.new()
	base_btn.text = "Claim Base"
	base_btn.pressed.connect(func():
		var bs = hud.get_node_or_null("/root/BaseSystem")
		var wp = hud.get_node_or_null("/root/WorldProgression")
		var reg: int = int(wp.current_region) if wp != null else 1
		var bid: String = "base_r%d" % reg
		if bs != null and bs.claim_territory(bid, Vector3.ZERO, 18.0):
			hud.show_banner("CLAIMED BASE: %s" % bid.to_upper(), Palette.SUCCESS)
		else:
			hud.show_banner("BASE ALREADY CLAIMED", Palette.INFO)
		hud._refresh_survival_overlay()
	)
	actions.add_child(base_btn)
	var turret_btn := Button.new()
	turret_btn.text = "Deploy Turret"
	turret_btn.pressed.connect(func():
		_deploy_struct(hud, "auto_turret", "DEPLOYED AUTO TURRET!", "NEED 10 METAL + 2 BOARD", Palette.SUCCESS)
	)
	actions.add_child(turret_btn)
	var tesla_btn := Button.new()
	tesla_btn.text = "Deploy Tesla"
	tesla_btn.pressed.connect(func():
		_deploy_struct(hud, "tesla_turret", "DEPLOYED TESLA TURRET!", "NEED 4 TITANIUM + 2 SUPERCOND", Palette.INFO)
	)
	actions.add_child(tesla_btn)
	vbox.add_child(actions)
	var base_row := GridContainer.new()
	base_row.columns = 3
	base_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	base_row.add_theme_constant_override("h_separation", 8)
	base_row.add_theme_constant_override("v_separation", 8)
	for pair in [["Solar Panel", "solar_panel"], ["Purifier", "water_purifier"], ["Greenhouse", "greenhouse"], ["Steel Wall", "steel_wall"], ["Smelter", "auto_smelter"]]:
		var btn_label: String = pair[0]
		var struct_id: String = pair[1]
		var b := Button.new()
		b.text = btn_label
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func():
			_deploy_struct(hud, struct_id, "BUILT: %s!" % btn_label.to_upper(), "INSUFFICIENT MATERIALS", Palette.SUCCESS)
		)
		base_row.add_child(b)
	vbox.add_child(base_row)
	var trader_row := GridContainer.new()
	trader_row.columns = 3
	trader_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trader_row.add_theme_constant_override("h_separation", 8)
	trader_row.add_theme_constant_override("v_separation", 8)
	for offer in [["Trade: Board (Rex)", "mech_rex", "scrap_metal", 5, "electronic_board"], ["Trade: Medkit (Elena)", "doc_elena", "scrap_metal", 4, "medkit"]]:
		var t_label: String = offer[0]
		var npc_id: String = offer[1]
		var give_id: String = offer[2]
		var base_cost: int = int(offer[3])
		var recv_id: String = offer[4]
		var tb := Button.new()
		tb.text = t_label
		tb.pressed.connect(func():
			var npc = hud.get_node_or_null("/root/NPCSystem")
			if npc == null:
				return
			var res: Dictionary = npc.trade_with_npc(npc_id, give_id, base_cost, recv_id, 1)
			if res.get("success", false):
				hud.show_banner("TRADED %d SCRAP FOR %s!" % [int(res.get("cost", base_cost)), recv_id.to_upper()], Palette.SUCCESS)
			else:
				hud.show_banner("NEED %d SCRAP" % int(res.get("cost", base_cost)), Palette.WARNING)
			hud._refresh_survival_overlay()
		)
		trader_row.add_child(tb)
	var drop_btn := Button.new()
	drop_btn.text = "Supply Drop"
	drop_btn.pressed.connect(func():
		var evs = hud.get_node_or_null("/root/EventSystem")
		var wp = hud.get_node_or_null("/root/WorldProgression")
		var reg: int = int(wp.current_region) if wp != null else 1
		var pos: Vector3 = hud._player_ref.global_position if is_instance_valid(hud._player_ref) else Vector3.ZERO
		if evs != null:
			if evs.active_events.size() >= 2:
				hud.show_banner("CLEAR ACTIVE DROPS FIRST", Palette.WARNING)
			else:
				evs.trigger_supply_drop(reg, pos + Vector3(3.5, 0.0, 3.5))
		hud._refresh_survival_overlay()
	)
	trader_row.add_child(drop_btn)
	var opacity_btn := Button.new()
	opacity_btn.text = "Touch Opacity"
	opacity_btn.pressed.connect(func():
		if hud.has_method("cycle_touch_opacity"):
			hud.cycle_touch_opacity()
	)
	trader_row.add_child(opacity_btn)
	var kane_btn := Button.new()
	kane_btn.text = "Talk: Kane"
	kane_btn.pressed.connect(func():
		var npc = hud.get_node_or_null("/root/NPCSystem")
		var fs = hud.get_node_or_null("/root/FactionSystem")
		if npc != null:
			var res: Dictionary = npc.run_dialogue_check("cmdr_kane", "leadership", 3, 3)
			if bool(res.get("success", false)):
				if fs != null:
					fs.adjust_reputation("military", 8)
				hud.show_banner("KANE IMPRESSED (+8 MILITARY REP)", Palette.SUCCESS)
			else:
				hud.show_banner("KANE UNCONVINCED", Palette.WARNING)
		hud._refresh_survival_overlay()
	)
	trader_row.add_child(kane_btn)
	vbox.add_child(trader_row)
	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.pressed.connect(func():
		overlay.visible = false
		if hud.has_method("_sync_modal_pause"):
			hud._sync_modal_pause()
	)
	vbox.add_child(close_btn)
	hud.add_child(overlay)
	return {"overlay": overlay, "body": body}

static func _deploy_struct(hud: CanvasLayer, struct_id: String, ok_msg: String, fail_msg: String, ok_col: Color) -> void:
	var bs = hud.get_node_or_null("/root/BaseSystem")
	var inv = hud.get_node_or_null("/root/InventoryManager")
	var wp = hud.get_node_or_null("/root/WorldProgression")
	var reg: int = int(wp.current_region) if wp != null else 1
	var bid: String = "base_r%d" % reg
	var pos: Vector3 = hud._player_ref.global_position if is_instance_valid(hud._player_ref) else Vector3.ZERO
	if bs == null or not bs.bases.has(bid):
		hud.show_banner("CLAIM BASE FIRST", Palette.WARNING)
	elif not bs.can_place_structure(bid, struct_id, pos):
		hud.show_banner("OUT OF BASE RANGE", Palette.WARNING)
	elif inv != null and inv.spend_resources(bs.STRUCTURE_CATALOG[struct_id]["cost"]):
		var res: Dictionary = bs.place_structure(bid, struct_id, pos)
		if res.get("success", false):
			hud.show_banner(ok_msg, ok_col)
		else:
			hud.show_banner("OUT OF BASE RANGE", Palette.WARNING)
	else:
		hud.show_banner(fail_msg, Palette.WARNING)
	hud._refresh_survival_overlay()
