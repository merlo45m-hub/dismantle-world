class_name PauseMenuController
extends RefCounted

static func refresh(hud: CanvasLayer) -> void:
	var wp = hud.get_node_or_null("/root/WorldProgression")
	if wp == null:
		return
	var r2_open: bool = wp.can_hop(2)
	var r3_open: bool = wp.can_hop(3)
	hud.travel_r1_btn.disabled = (wp.current_region == 1)
	hud.travel_r2_btn.disabled = (not r2_open) or (wp.current_region == 2)
	hud.travel_r3_btn.disabled = (not r3_open) or (wp.current_region == 3)
	hud.travel_r2_btn.text = "Fast-Travel: Santa Monica Coast" if r2_open else "Fast-Travel: Santa Monica Coast [LOCKED]"
	hud.travel_r3_btn.text = "Fast-Travel: Crater Colony" if r3_open else "Fast-Travel: Crater Colony [LOCKED]"
	if hud.travel_r4_btn != null:
		var r4_open: bool = wp.can_hop(4)
		hud.travel_r4_btn.disabled = (not r4_open) or (wp.current_region == 4)
		hud.travel_r4_btn.text = "Fast-Travel: Chicago" if r4_open else "Fast-Travel: Chicago [LOCKED]"
	if hud.build_summary_label != null:
		var inv = hud.get_node_or_null("/root/InventoryManager")
		var perks_str := "None"
		var rifle_str := "Locked"
		if inv != null:
			if not inv.unlocked_perks.is_empty():
				var names: Array[String] = []
				for p in inv.unlocked_perks:
					names.append(str(p).replace("_", " ").capitalize())
				perks_str = ", ".join(names)
			if inv.has_rifle:
				rifle_str = "Scrap Rifle"
		var save = hud.get_node_or_null("/root/SaveSystem")
		var time_str: String = save.get_formatted_time_played() if save != null else "00:00"
		var d_cnt: int = save.stat_objects_dismantled if save != null else 0
		var e_cnt: int = save.stat_enemies_defeated if save != null else 0
		var b_cnt: int = wp.get_bosses_defeated_count()
		var m_cnt: int = wp.get_mastered_regions_count()
		var p_cnt: int = wp.get_discovered_pois_count()
		var reg_done: int = save.get_region_destroyed_count(wp.current_region) if save != null else 0
		var reg_tot: int = int(SaveSystem.REGION_TOTAL_BREAKABLES.get(wp.current_region, 0))
		var tier_n: int = inv.equipped_tool_tier if inv != null else 1
		var cook_str: String = inv.get_cook_summary() if inv != null else "+0HP +0Stam +0%DMG"
		hud.build_summary_label.text = "Region %d (%d/%d)  |  Time: %s  |  Tool T%d  |  Cooked: %s\nPerks: %s  |  Ranged: %s\nDismantled: %d  |  Defeated: %d  |  Bosses: %d/4  |  Mastery: %d/4  |  POIs: %d/17" % [wp.current_region, reg_done, reg_tot, time_str, tier_n, cook_str, perks_str, rifle_str, d_cnt, e_cnt, b_cnt, m_cnt, p_cnt]
	if hud.mute_button != null:
		var audio = hud.get_node_or_null("/root/AudioManager")
		hud.mute_button.text = audio.get_volume_label() if audio != null else "Audio: 100%"
	var save_opt = hud.get_node_or_null("/root/SaveSystem")
	if hud.haptics_button != null:
		var hap: bool = save_opt == null or save_opt.saved_haptics
		hud.haptics_button.text = "Haptics: ON" if hap else "Haptics: OFF"
	if hud.shake_button != null:
		var shk: bool = save_opt == null or save_opt.saved_shake
		hud.shake_button.text = "Camera Shake: ON" if shk else "Camera Shake: OFF"
	if hud.hazard_button != null:
		if wp.game_completed:
			hud.hazard_button.disabled = false
			hud.hazard_button.text = "Hazard Protocol: %s (+50%% Scrap, 1.5x Dmg)" % ("ON" if wp.hazard_mode else "OFF")
		else:
			hud.hazard_button.disabled = true
			hud.hazard_button.text = "Hazard Protocol [Locked: Complete Extraction]"
