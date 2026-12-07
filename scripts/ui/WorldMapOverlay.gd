class_name WorldMapOverlay
extends RefCounted

const REGION_LANDMARK_IDS: Dictionary = {
	1: ["lm_rust_depot", "lm_rust_overlook"],
	2: ["lm_sm_pier", "lm_sm_ferris"],
	3: ["lm_crater_biosphere", "lm_crater_hangar"],
	4: ["lm_chi_cloud_gate", "lm_chi_willis_plaza", "lm_chi_riverwalk"]
}

const REGION_META: Array[Dictionary] = [
	{
		"id": 1,
		"name": "Rust Basin",
		"subtitle": "Industrial Scrapyard",
		"accent": Palette.PRIMARY
	},
	{
		"id": 2,
		"name": "Santa Monica Coast",
		"subtitle": "Boardwalk, Pier & Flooded Docks",
		"accent": Palette.SECONDARY
	},
	{
		"id": 3,
		"name": "Crater Colony",
		"subtitle": "Derelict Exo-Habitat",
		"accent": Palette.INFO
	},
	{
		"id": 4,
		"name": "Chicago (Windy City)",
		"subtitle": "Blue Hour Skyline & Landmarks",
		"accent": Palette.ACCENT
	}
]

static func build(hud: CanvasLayer) -> Dictionary:
	var overlay := PanelContainer.new()
	overlay.name = "WorldMapOverlay"
	overlay.visible = false
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_top", 32)
	margin.add_theme_constant_override("margin_bottom", 32)
	overlay.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "WORLD-HOPPING ATLAS — 4 EXPEDITION REGIONS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Palette.ACCENT)
	vbox.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var cards_box := VBoxContainer.new()
	cards_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_box.add_theme_constant_override("separation", 10)
	scroll.add_child(cards_box)

	var cards: Dictionary = {}
	for meta in REGION_META:
		var rid: int = int(meta["id"])
		var card := PanelContainer.new()
		card.name = "WorldMapCard_%d" % rid
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		var info_lbl := Label.new()
		info_lbl.name = "InfoLabel"
		info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(info_lbl)

		var hop_btn := Button.new()
		hop_btn.name = "HopButton_%d" % rid
		hop_btn.custom_minimum_size = Vector2(140, 44)
		hop_btn.pressed.connect(func():
			overlay.visible = false
			if hud.has_method("_sync_modal_pause"):
				hud._sync_modal_pause()
			var whm = hud.get_node_or_null("/root/WorldHopManager")
			if whm != null:
				whm.request_hop(rid)
		)
		row.add_child(hop_btn)

		cards_box.add_child(card)
		cards[rid] = {"label": info_lbl, "button": hop_btn, "meta": meta}

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)

	var explorer_btn := Button.new()
	explorer_btn.name = "ExplorerUnlockButton"
	explorer_btn.text = "Explorer Mode: Unlock All 4 Worlds"
	explorer_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var state: Dictionary = {"overlay": overlay, "cards": cards, "explorer_btn": explorer_btn, "explorer_confirm": false}
	explorer_btn.pressed.connect(func():
		if not bool(state.get("explorer_confirm", false)):
			state["explorer_confirm"] = true
			explorer_btn.text = "CONFIRM UNLOCK ALL 4 WORLDS? (TAP AGAIN)"
			explorer_btn.modulate = Palette.WARNING
			if hud.has_method("show_banner"):
				hud.show_banner("TAP AGAIN TO UNLOCK ALL 4 WORLDS", Palette.WARNING)
			return
		state["explorer_confirm"] = false
		explorer_btn.text = "Explorer Mode: Unlock All 4 Worlds"
		explorer_btn.modulate = Color.WHITE
		unlock_all_worlds(hud, state)
	)
	footer.add_child(explorer_btn)

	var codex_btn := Button.new()
	codex_btn.name = "WorldMapCodexButton"
	codex_btn.text = "Field Log & Badges"
	codex_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	codex_btn.pressed.connect(func():
		overlay.visible = false
		if hud.has_method("_toggle_field_log"):
			hud._toggle_field_log()
		elif hud.has_method("_sync_modal_pause"):
			hud._sync_modal_pause()
	)
	footer.add_child(codex_btn)

	var close_btn := Button.new()
	close_btn.name = "CloseWorldMapButton"
	close_btn.text = "Close World Map"
	close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_btn.pressed.connect(func():
		state["explorer_confirm"] = false
		explorer_btn.text = "Explorer Mode: Unlock All 4 Worlds"
		explorer_btn.modulate = Color.WHITE
		overlay.visible = false
		if hud.has_method("_sync_modal_pause"):
			hud._sync_modal_pause()
	)
	footer.add_child(close_btn)

	vbox.add_child(footer)

	hud.add_child(overlay)
	return state

static func unlock_all_worlds(hud: CanvasLayer, state: Dictionary) -> void:
	var wp = hud.get_node_or_null("/root/WorldProgression")
	if wp != null:
		for rid in [1, 2, 3, 4]:
			if not (rid in wp.unlocked_regions):
				wp.unlocked_regions.append(rid)
			if rid > 1 and not (rid in wp.repaired_transports):
				wp.repaired_transports.append(rid)
		var save = hud.get_node_or_null("/root/SaveSystem")
		if save != null:
			save.save_all()
	if hud.has_method("show_banner"):
		hud.show_banner("EXPLORER MODE: ALL 4 WORLDS UNLOCKED!", Palette.ACCENT)
	refresh(hud, state)

static func format_compass_bearing(from_pos: Vector3, to_pos: Vector3) -> String:
	var dx: float = to_pos.x - from_pos.x
	var dz: float = to_pos.z - from_pos.z
	var dist_m: int = int(round(Vector2(dx, dz).length()))
	var dirs: Array[String] = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	var angle_deg: float = fposmod(rad_to_deg(atan2(dx, -dz)) + 22.5, 360.0)
	var idx: int = int(floor(angle_deg / 45.0)) % 8
	return "%dm %s" % [dist_m, dirs[idx]]

static func refresh(hud: CanvasLayer, state: Dictionary) -> void:
	if state.is_empty():
		return
	state["explorer_confirm"] = false
	var ebtn := state.get("explorer_btn") as Button
	if ebtn != null:
		ebtn.text = "Explorer Mode: Unlock All 4 Worlds"
		ebtn.modulate = Color.WHITE
	var wp = hud.get_node_or_null("/root/WorldProgression")
	var save = hud.get_node_or_null("/root/SaveSystem")
	var cards: Dictionary = state.get("cards", {})
	var cur_reg: int = int(wp.current_region) if wp != null else 1

	for rid in cards:
		var entry: Dictionary = cards[rid]
		var lbl := entry["label"] as Label
		var btn := entry["button"] as Button
		var meta: Dictionary = entry["meta"]
		var unlocked: bool = (wp != null and wp.can_hop(rid)) or rid == 1
		var tower_on: bool = wp != null and wp.has_milestone(rid, "link_tower_active")
		var boss_down: bool = wp != null and wp.has_milestone(rid, "boss_defeated")
		var destroyed: int = save.get_region_destroyed_count(rid) if save != null else 0
		var total_b: int = int(SaveSystem.REGION_TOTAL_BREAKABLES.get(rid, 0))
		var pct: int = int((float(destroyed) / max(total_b, 1)) * 100.0)

		var lm_ids: Array = REGION_LANDMARK_IDS.get(rid, [])
		var lm_found: int = 0
		if wp != null:
			for lm_id in lm_ids:
				if wp.has_milestone(rid, "poi_" + str(lm_id)):
					lm_found += 1

		var status_line := "Salvaged: %d/%d (%d%%) | Landmarks: %d/%d | Tower: %s | Boss: %s" % [
			destroyed, total_b, pct,
			lm_found, lm_ids.size(),
			"ONLINE" if tower_on else "OFFLINE",
			"DEFEATED" if boss_down else "ACTIVE"
		]
		if rid == cur_reg and hud.is_inside_tree():
			var players = hud.get_tree().get_nodes_in_group("player")
			if players.size() > 0 and players[0] is Node3D:
				var ppos: Vector3 = (players[0] as Node3D).global_position
				var nearest_lm: PointOfInterest = null
				var best_d: float = 1e9
				for lm in hud.get_tree().get_nodes_in_group("landmark_zone"):
					if lm is PointOfInterest and is_instance_valid(lm) and not lm.discovered:
						var d: float = ppos.distance_to(lm.global_position)
						if d < best_d:
							best_d = d
							nearest_lm = lm
				if nearest_lm != null:
					status_line += "\nNext Landmark: %s (%s)" % [nearest_lm.poi_title, format_compass_bearing(ppos, nearest_lm.global_position)]
		if not unlocked and wp != null:
			var reqs: Dictionary = wp.get_transport_requirements(rid)
			var req_parts: Array[String] = []
			for k in reqs:
				req_parts.append("%d %s" % [int(reqs[k]), ItemCatalog.get_display_name(str(k))])
			if not req_parts.is_empty():
				status_line += "\nUnlock via TransportHub: %s" % ", ".join(req_parts)

		lbl.text = "Region %d: %s — %s\n%s" % [rid, str(meta["name"]), str(meta["subtitle"]), status_line]
		if rid == cur_reg:
			btn.text = "CURRENT"
			btn.disabled = true
		elif unlocked:
			btn.text = "HOP HERE"
			btn.disabled = false
		else:
			btn.text = "LOCKED"
			btn.disabled = true
