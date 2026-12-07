class_name TransportModalController
extends RefCounted

static func refresh(hud: CanvasLayer) -> void:
	if hud._active_hub == null:
		return
	if hud._active_hub.is_repaired():
		var verb = "Launch Orbital Extraction" if hud._active_hub.target_region == 5 else "Travel to Next Region"
		hud.transport_label.text = "%s [OPERATIONAL]\nReady for departure." % hud._active_hub.hub_title
		hud.travel_button.text = verb
		hud.repair_button.visible = false
		hud.travel_button.visible = true
	else:
		var reqs = hud._active_hub.get_requirements()
		var text = "%s [DAMAGED]\nRequired Parts:\n" % hud._active_hub.hub_title
		var inv = hud.get_node_or_null("/root/InventoryManager")
		for item in reqs:
			var have = inv.get_item_count(item) if inv != null else 0
			var needed = int(reqs[item])
			text += "- %s: %d / %d\n" % [item.replace("_", " ").capitalize(), have, needed]
		hud.transport_label.text = text
		hud.repair_button.visible = true
		hud.repair_button.disabled = (inv == null or not inv.can_afford(reqs))
		hud.travel_button.visible = false
