class_name WorkbenchModalController
extends RefCounted

static func refresh(hud: CanvasLayer) -> void:
	if hud._active_bench == null:
		return
	var inv = hud.get_node_or_null("/root/InventoryManager")
	if inv == null:
		return
	var next_up = inv.get_next_upgrade()
	if next_up.is_empty():
		hud.bench_label.text = "%s\nTool at Maximum Tier (Tier 6 Thermal Lance)." % hud._active_bench.bench_title
		hud.upgrade_button.visible = false
	else:
		var text = "%s\nNext Tool: %s (Tier %d | DMG %d -> %d)\nRequired:\n" % [
			hud._active_bench.bench_title,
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
		hud.bench_label.text = text
		hud.upgrade_button.visible = true
		hud.upgrade_button.disabled = not inv.can_afford(cost)

	if hud.craft_perk_button != null:
		var next_p = inv.get_next_perk()
		if next_p.is_empty():
			hud.craft_perk_button.visible = false
		else:
			hud.craft_perk_button.visible = true
			var pcost: Dictionary = next_p.get("cost", {})
			var parts: Array[String] = []
			for k in pcost:
				parts.append("%d %s" % [int(pcost[k]), str(k).replace("_", " ").capitalize()])
			hud.craft_perk_button.text = "Craft %s (%s)" % [str(next_p["name"]), ", ".join(parts)]
			hud.craft_perk_button.disabled = not inv.can_afford(pcost)
	if hud.smelt_button != null:
		hud.smelt_button.disabled = not inv.can_afford(inv.SMELT_COST)
	if hud.craft_medkit_button != null:
		hud.craft_medkit_button.disabled = not inv.can_afford(inv.MEDKIT_CRAFT_COST)
	if hud.cook_button != null:
		var rec: Dictionary = inv.get_next_stat_recipe()
		var rcost: Dictionary = rec.get("cost", {})
		var rparts: Array[String] = []
		for k in rcost:
			rparts.append("%d %s" % [int(rcost[k]), ItemCatalog.get_display_name(str(k))])
		hud.cook_button.text = "%s (%s)" % [str(rec["name"]), ", ".join(rparts)]
		hud.cook_button.disabled = not inv.can_afford(rcost)
	if hud.refine_titanium_button != null:
		hud.refine_titanium_button.disabled = not inv.can_afford(inv.REFINE_TITANIUM_COST)
	if hud.refine_super_button != null:
		hud.refine_super_button.disabled = not inv.can_afford(inv.REFINE_SUPERCONDUCTOR_COST)
	var ctb = hud.find_child("CraftTripmineButton", true, false) as Button
	if ctb != null:
		ctb.disabled = not inv.can_afford(inv.TRIPMINE_COST)
	var scb = hud.find_child("SynthCompositeButton", true, false) as Button
	if scb != null:
		scb.disabled = not inv.can_synthesize_composite()
	var ffb = hud.find_child("ForgeFastenersButton", true, false) as Button
	if ffb != null:
		ffb.disabled = not inv.can_forge_fasteners()
