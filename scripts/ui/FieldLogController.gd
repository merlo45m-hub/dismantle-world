class_name FieldLogController
extends RefCounted

static func build(hud: CanvasLayer) -> Dictionary:
	var overlay := PanelContainer.new()
	overlay.name = "FieldLogOverlay"
	overlay.visible = false
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 60)
	margin.add_theme_constant_override("margin_right", 60)
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_bottom", 40)
	overlay.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var title_lbl := Label.new()
	title_lbl.text = "EXPEDITION FIELD LOG & SALVAGE CODEX"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_color_override("font_color", Palette.ACCENT)
	vbox.add_child(title_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var content_label := Label.new()
	content_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll.add_child(content_label)

	var close_btn := Button.new()
	close_btn.name = "CloseFieldLogButton"
	close_btn.text = "Return to Expedition Menu"
	close_btn.pressed.connect(func():
		overlay.visible = false
		if hud.has_method("_sync_modal_pause"):
			hud._sync_modal_pause()
	)
	vbox.add_child(close_btn)

	hud.add_child(overlay)
	return {"overlay": overlay, "label": content_label}

const LANDMARK_CATALOG: Array[Dictionary] = [
	{"region": 1, "id": "lm_rust_depot", "title": "Armored Rail Depot"},
	{"region": 1, "id": "lm_rust_overlook", "title": "Scrapyard Overlook"},
	{"region": 2, "id": "lm_sm_pier", "title": "Santa Monica Pier"},
	{"region": 2, "id": "lm_sm_ferris", "title": "Pacific Ferris Wheel"},
	{"region": 3, "id": "lm_crater_biosphere", "title": "Geodesic Biosphere"},
	{"region": 3, "id": "lm_crater_hangar", "title": "Orbital Cargo Hangar"},
	{"region": 4, "id": "lm_chi_cloud_gate", "title": "Cloud Gate (The Bean)"},
	{"region": 4, "id": "lm_chi_willis_plaza", "title": "Willis Tower Plaza"},
	{"region": 4, "id": "lm_chi_riverwalk", "title": "Michigan Ave Riverwalk"}
]

static func refresh(hud: CanvasLayer, content_label: Label) -> void:
	if content_label == null:
		return
	var wp = hud.get_node_or_null("/root/WorldProgression")
	var save = hud.get_node_or_null("/root/SaveSystem")
	var inv = hud.get_node_or_null("/root/InventoryManager")
	var dnc = hud.get_node_or_null("/root/DayNightCycle")

	var lines: Array[String] = []
	lines.append("=== EXPEDITION TELEMETRY ===")
	var time_str: String = dnc.get_formatted_time() if (dnc != null and dnc.has_method("get_formatted_time")) else "12:00"
	var phase_str: String = str(dnc.get_phase()).to_upper() if (dnc != null and dnc.has_method("get_phase")) else "DAY"
	var weather_str: String = wp.get_weather_desc() if (wp != null and wp.has_method("get_weather_desc")) else "CLEAR"
	var rating_str: String = "N/A"
	if wp != null and wp.has_method("evaluate_expedition_rating"):
		var eval: Dictionary = wp.evaluate_expedition_rating()
		var rank_str: String = str(eval.get("rank", "C"))
		var badges_arr: Array = eval.get("badges", [])
		var badge_tag: String = str(badges_arr[0]) if not badges_arr.is_empty() else "Standard"
		rating_str = "Rank %s (%s | Score: %d)" % [rank_str, badge_tag, int(eval.get("score", 0))]
	lines.append("• Clock: %s %s | Weather: %s | Rating: %s" % [time_str, phase_str, weather_str, rating_str])

	lines.append("\n=== REGIONAL DISMANTLE PROGRESS ===")
	var r_names := {1: "Rust Basin", 2: "Santa Monica Coast", 3: "Crater Colony", 4: "Chicago"}
	for rid in [1, 2, 3, 4]:
		var r_name: String = r_names.get(rid, "Unknown")
		var tower_on: bool = wp != null and wp.has_milestone(rid, "link_tower_active")
		var boss_down: bool = wp != null and wp.has_milestone(rid, "boss_defeated")
		var destroyed: int = save.get_region_destroyed_count(rid) if save != null else 0
		var total_b: int = int(SaveSystem.REGION_TOTAL_BREAKABLES.get(rid, 0))
		var pct: int = int((float(destroyed) / max(total_b, 1)) * 100.0)
		var lm_ids: Array = WorldMapOverlay.REGION_LANDMARK_IDS.get(rid, [])
		var lm_found: int = 0
		if wp != null:
			for lm_id in lm_ids:
				if wp.has_milestone(rid, "poi_" + str(lm_id)):
					lm_found += 1
		lines.append("• Region %d: %s | Salvaged: %d/%d (%d%%) | Landmarks: %d/%d | Tower: %s | Boss: %s" % [
			rid, r_name,
			destroyed, total_b, pct,
			lm_found, lm_ids.size(),
			"ONLINE" if tower_on else "OFFLINE",
			"DEFEATED" if boss_down else "ACTIVE"
		])

	lines.append("\n=== ICONIC LANDMARKS CODEX ===")
	for lm in LANDMARK_CATALOG:
		var lm_rid: int = int(lm["region"])
		var found: bool = wp != null and wp.has_milestone(lm_rid, "poi_" + str(lm["id"]))
		lines.append("• [%s] %s (%s)" % ["DISCOVERED" if found else "UNDISCOVERED", str(lm["title"]), str(r_names.get(lm_rid, ""))])

	if wp != null and wp.has_method("get_expedition_badges"):
		var badges: Array = wp.get_expedition_badges()
		var unlocked_cnt: int = 0
		for b in badges:
			if bool(b.get("unlocked", false)):
				unlocked_cnt += 1
		lines.append("\n=== EXPEDITION BADGES (%d/%d) ===" % [unlocked_cnt, badges.size()])
		for b in badges:
			var tag: String = "UNLOCKED" if bool(b.get("unlocked", false)) else "LOCKED"
			lines.append("• [%s] %s — %s" % [tag, str(b.get("title", "")), str(b.get("desc", ""))])

	lines.append("\n=== SALVAGE MATERIAL CODEX ===")
	var materials := [
		"scrap_metal", "scrap_wood", "rubber_scrap", "copper_wire",
		"electronic_board", "induction_motor", "titanium_plate",
		"superconductor", "fusion_cell", "overcharge", "scrap_grenade", "scrap_tripmine"
	]
	for m in materials:
		var held: int = inv.get_item_count(m) if inv != null else 0
		var display_name: String = ItemCatalog.get_display_name(m)
		var desc: String = ItemCatalog.get_description(m)
		var rare_tag: String = " [RARE]" if ItemCatalog.is_rare(m) else ""
		lines.append("• %s%s (In Pack: %d)\n   %s" % [display_name, rare_tag, held, desc])

	content_label.text = "\n".join(lines)
