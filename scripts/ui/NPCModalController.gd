class_name NPCModalController
extends RefCounted

static func build(hud: CanvasLayer) -> Dictionary:
	var prompt := PanelContainer.new()
	prompt.name = "NPCPrompt"
	prompt.visible = false
	prompt.custom_minimum_size = Vector2(460, 210)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	prompt.add_child(vbox)
	var lbl := Label.new()
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(lbl)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)

	var quest_btn := Button.new()
	quest_btn.name = "NPCQuestButton"
	quest_btn.text = "Quest"
	quest_btn.pressed.connect(func():
		if hud._active_npc != null:
			var res: Dictionary = hud._active_npc.interact_quest()
			var status: String = str(res.get("status", "updated"))
			if res.get("completed", false):
				hud.show_banner("QUEST COMPLETED: %s!" % hud._active_npc.quest_id.replace("_", " ").to_upper(), Palette.SUCCESS)
			elif status == "started":
				hud.show_banner("QUEST ACCEPTED: %s" % hud._active_npc.quest_id.replace("_", " ").to_upper(), Palette.INFO)
			elif status == "already_completed":
				hud.show_banner("QUEST ALREADY COMPLETE", Palette.SECONDARY)
			elif status == "needs_field_progress":
				hud.show_banner("SALVAGE MORE OBJECTS FIRST!", Palette.WARNING)
			else:
				hud.show_banner("QUEST OBJECTIVE ADVANCED!", Palette.ACCENT)
			refresh(hud)
	)
	row.add_child(quest_btn)

	var trade_btn := Button.new()
	trade_btn.name = "NPCTradeButton"
	trade_btn.text = "Trade"
	trade_btn.pressed.connect(func():
		if hud._active_npc != null:
			var res: Dictionary = hud._active_npc.execute_trade()
			if res.get("success", false):
				hud.show_banner("TRADED FOR +%d %s" % [int(res.get("amount", 1)), ItemCatalog.get_display_name(str(res.get("received", ""))).to_upper()], Palette.SUCCESS)
			else:
				hud.show_banner("NEED %d %s" % [int(res.get("cost", hud._active_npc.trade_give_cost)), ItemCatalog.get_display_name(hud._active_npc.trade_give_item).to_upper()], Palette.WARNING)
			refresh(hud)
	)
	row.add_child(trade_btn)

	var close_btn := Button.new()
	close_btn.name = "CloseNPCButton"
	close_btn.text = "Close"
	close_btn.pressed.connect(func():
		prompt.visible = false
		if hud.has_method("_sync_modal_pause"):
			hud._sync_modal_pause()
	)
	row.add_child(close_btn)
	vbox.add_child(row)
	hud.add_child(prompt)
	return {"prompt": prompt, "label": lbl, "quest_btn": quest_btn, "trade_btn": trade_btn}

static func refresh(hud: CanvasLayer) -> void:
	if hud._active_npc == null or hud._npc_label == null:
		return
	var qs = hud.get_node_or_null("/root/QuestSystem")
	var q_status := "Available"
	if qs != null:
		if qs.completed_quests.has(hud._active_npc.quest_id):
			q_status = "Completed"
		elif qs.active_quests.has(hud._active_npc.quest_id):
			var q: Dictionary = qs.active_quests[hud._active_npc.quest_id]
			q_status = "In Progress (%d/%d)" % [int(q.get("step", 0)), int(q.get("total_steps", 2))]
	hud._npc_label.text = "%s — %s\n\"%s\"\nQuest [%s]: %s" % [
		hud._active_npc.display_name, hud._active_npc.role_title, hud._active_npc.greeting_line,
		hud._active_npc.quest_id.replace("_", " ").capitalize(), q_status
	]
	if hud._npc_trade_btn != null:
		hud._npc_trade_btn.text = "Trade %d %s -> %s" % [
			hud._active_npc.trade_give_cost,
			ItemCatalog.get_display_name(hud._active_npc.trade_give_item),
			ItemCatalog.get_display_name(hud._active_npc.trade_receive_item)
		]
