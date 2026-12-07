class_name MinimapRadar
extends Control

@export var world_scale: float = 2.6 # pixels per meter
var _redraw_timer: float = 0.0
var _player_ref: Node3D = null

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		toggle_zoom()
	elif event is InputEventScreenTouch and event.pressed:
		toggle_zoom()

func toggle_zoom() -> void:
	world_scale = 1.6 if world_scale > 2.0 else 2.6
	queue_redraw()

func _process(delta: float) -> void:
	_redraw_timer += delta
	if _redraw_timer >= 0.065:
		_redraw_timer = 0.0
		queue_redraw()

func _draw() -> void:
	var center = size * 0.5
	var radius = min(size.x, size.y) * 0.5 - 3.0
	
	# Radar background disc + border
	draw_circle(center, radius, Color(Palette.BG.r, Palette.BG.g, Palette.BG.b, 0.88))
	draw_arc(center, radius, 0.0, TAU, 36, Palette.BORDER, 2.0)
	draw_line(center - Vector2(radius * 0.8, 0), center + Vector2(radius * 0.8, 0), Color(Palette.TEXT_MUTED.r, Palette.TEXT_MUTED.g, Palette.TEXT_MUTED.b, 0.18), 1.0)
	draw_line(center - Vector2(0, radius * 0.8), center + Vector2(0, radius * 0.8), Color(Palette.TEXT_MUTED.r, Palette.TEXT_MUTED.g, Palette.TEXT_MUTED.b, 0.18), 1.0)
	
	if _player_ref == null or not is_instance_valid(_player_ref):
		var players = get_tree().get_nodes_in_group("player")
		if players.is_empty() or not is_instance_valid(players[0]) or not (players[0] is Node3D):
			return
		_player_ref = players[0] as Node3D
	var p = _player_ref
	var ppos = p.global_position
	
	var wp = get_node_or_null("/root/WorldProgression")
	var cur_region = wp.current_region if wp != null else 1
	var linked = wp != null and wp.has_milestone(cur_region, "link_tower_active")
	var scan_range = 24.0 if linked else 13.0
	
	# Fog of War: reveal 6m cells around player & draw shroud on unrevealed cells (O(1) Dictionary set)
	var save = get_node_or_null("/root/SaveSystem")
	var rkey: String = str(cur_region)
	var cell_set: Dictionary = {}
	if save != null:
		if not save.explored_cells.has(rkey) or not (save.explored_cells[rkey] is Dictionary):
			var migrated: Dictionary = {}
			var old_val = save.explored_cells.get(rkey, null)
			if old_val is Array:
				for ck_old in old_val:
					migrated[str(ck_old)] = true
			save.explored_cells[rkey] = migrated
		cell_set = save.explored_cells[rkey] as Dictionary
		var pcx: int = int(floor(ppos.x / 6.0))
		var pcz: int = int(floor(ppos.z / 6.0))
		var rad_cells: int = 3 if linked else 1
		for dx in range(-rad_cells, rad_cells + 1):
			for dz in range(-rad_cells, rad_cells + 1):
				var ck: String = "%d_%d" % [pcx + dx, pcz + dz]
				cell_set[ck] = true
		if not linked:
			var step_px: float = 6.0 * world_scale
			for gx in range(-4, 5):
				for gz in range(-4, 5):
					var ck: String = "%d_%d" % [pcx + gx, pcz + gz]
					if not cell_set.has(ck):
						var world_cell = Vector2((pcx + gx) * 6.0 + 3.0 - ppos.x, (pcz + gz) * 6.0 + 3.0 - ppos.z)
						var cpt = center + world_cell * world_scale
						if cpt.distance_to(center) <= radius - 4.0:
							draw_rect(Rect2(cpt - Vector2(step_px * 0.5, step_px * 0.5), Vector2(step_px, step_px)), Color(Palette.BG.r, Palette.BG.g, Palette.BG.b, 0.72))
	
	if not linked:
		draw_arc(center, scan_range * world_scale, 0.0, TAU, 28, Color(Palette.PRIMARY.r, Palette.PRIMARY.g, Palette.PRIMARY.b, 0.25), 1.0)
	else:
		var sweep_angle: float = fmod(Time.get_ticks_msec() * 0.0022, TAU)
		var sweep_end: Vector2 = center + Vector2(cos(sweep_angle), sin(sweep_angle)) * (radius - 2.0)
		draw_line(center, sweep_end, Color(Palette.SECONDARY.r, Palette.SECONDARY.g, Palette.SECONDARY.b, 0.55), 1.6)
		draw_arc(center, radius - 2.0, sweep_angle - 0.45, sweep_angle, 10, Color(Palette.SECONDARY.r, Palette.SECONDARY.g, Palette.SECONDARY.b, 0.22), 2.2)
	
	# Breakables (revealed further when Link Tower is online)
	for b in get_tree().get_nodes_in_group("breakable"):
		if b is BreakableObject and is_instance_valid(b):
			var rel = Vector2(b.global_position.x - ppos.x, b.global_position.z - ppos.z)
			if rel.length() <= scan_range:
				var pt = center + rel * world_scale
				if pt.distance_to(center) <= radius - 4.0:
					if b.regrow_on_hop:
						var dcol = Palette.SECONDARY
						draw_line(pt - Vector2(0, 3.2), pt + Vector2(3.2, 0), dcol, 1.4)
						draw_line(pt + Vector2(3.2, 0), pt + Vector2(0, 3.2), dcol, 1.4)
						draw_line(pt + Vector2(0, 3.2), pt - Vector2(3.2, 0), dcol, 1.4)
						draw_line(pt - Vector2(3.2, 0), pt - Vector2(0, 3.2), dcol, 1.4)
					else:
						var is_rare = not b.bonus_drop_item_id.is_empty()
						var col = Palette.ACCENT if is_rare else Palette.METAL_MID
						draw_circle(pt, 3.2 if is_rare else 2.2, col)
	
	# Link Towers
	for t in get_tree().get_nodes_in_group("link_tower"):
		if t is LinkTower and is_instance_valid(t):
			var rel = Vector2(t.global_position.x - ppos.x, t.global_position.z - ppos.z)
			var pt = center + rel.limit_length((radius - 5.0) / world_scale) * world_scale
			var col = Palette.SUCCESS if t.is_active else Palette.DANGER
			draw_circle(pt, 4.5, col)

	# Friendly Regional NPCs
	for n in get_tree().get_nodes_in_group("regional_npc"):
		if n is Node3D and is_instance_valid(n):
			var rel = Vector2((n as Node3D).global_position.x - ppos.x, (n as Node3D).global_position.z - ppos.z)
			var pt = center + rel.limit_length((radius - 5.0) / world_scale) * world_scale
			var ncol = Palette.SUCCESS
			draw_line(pt - Vector2(0, 4.5), pt + Vector2(4.5, 0), ncol, 1.8)
			draw_line(pt + Vector2(4.5, 0), pt + Vector2(0, 4.5), ncol, 1.8)
			draw_line(pt + Vector2(0, 4.5), pt - Vector2(4.5, 0), ncol, 1.8)
			draw_line(pt - Vector2(4.5, 0), pt - Vector2(0, 4.5), ncol, 1.8)
			draw_circle(pt, 2.0, Palette.TEXT)
	
	# Workbench & Transport Hubs inside current region
	var whm = get_node_or_null("/root/WorldHopManager")
	if whm != null and whm.current_region_node != null and is_instance_valid(whm.current_region_node):
		for child in whm.current_region_node.get_children():
			if child is CraftingBench:
				var rel = Vector2(child.global_position.x - ppos.x, child.global_position.z - ppos.z)
				var pt = center + rel.limit_length((radius - 5.0) / world_scale) * world_scale
				draw_circle(pt, 4.2, Palette.ACCENT)
				var inv_r = get_node_or_null("/root/InventoryManager")
				if inv_r != null:
					var next_up: Dictionary = inv_r.get_next_upgrade()
					if not next_up.is_empty() and inv_r.can_afford(next_up.get("cost", {})):
						var up_pulse: float = 7.0 + 1.8 * sin(Time.get_ticks_msec() * 0.01)
						draw_arc(pt, up_pulse, 0.0, TAU, 16, Color(Palette.ACCENT.r, Palette.ACCENT.g, Palette.ACCENT.b, 0.9), 1.5)
			elif child is TransportHub:
				var rel = Vector2(child.global_position.x - ppos.x, child.global_position.z - ppos.z)
				var pt = center + rel.limit_length((radius - 5.0) / world_scale) * world_scale
				draw_circle(pt, 5.0, Palette.INFO)
				if wp != null and wp.can_hop(child.target_region):
					var pulse_r = 7.5 + 2.0 * sin(Time.get_ticks_msec() * 0.008)
					draw_arc(pt, pulse_r, 0.0, TAU, 16, Color(Palette.SUCCESS.r, Palette.SUCCESS.g, Palette.SUCCESS.b, 0.85), 1.5)
	
	# Enemies & Regional Boss Crown Rings
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is EnemyUnit and is_instance_valid(e):
			var rel = Vector2(e.global_position.x - ppos.x, e.global_position.z - ppos.z)
			if e.is_boss:
				var bpt = center + rel.limit_length((radius - 6.0) / world_scale) * world_scale
				var bpulse: float = 6.8 + 1.8 * sin(Time.get_ticks_msec() * 0.012)
				draw_circle(bpt, 5.2, Palette.WARNING)
				draw_arc(bpt, bpulse, 0.0, TAU, 16, Palette.DANGER, 2.0)
				draw_circle(bpt, 2.0, Palette.BG)
				continue
			var pt = center + rel * world_scale
			if pt.distance_to(center) <= radius - 4.0:
				if e.is_aggroed:
					var pulse_r: float = 4.4 + 1.4 * sin(Time.get_ticks_msec() * 0.016)
					var flash_col: Color = Palette.TEXT if (int(Time.get_ticks_msec() / 140) % 2 == 0) else Palette.DANGER
					draw_circle(pt, pulse_r, flash_col)
					draw_arc(pt, pulse_r + 2.2, 0.0, TAU, 12, Color(Palette.DANGER.r, Palette.DANGER.g, Palette.DANGER.b, 0.8), 1.4)
				else:
					draw_circle(pt, 3.8, Palette.DANGER)
	
	# Iconic Landmark Discovery Zones (always visible as rim-clamped gold compass stars)
	for lm in get_tree().get_nodes_in_group("landmark_zone"):
		if lm is PointOfInterest and is_instance_valid(lm) and not lm.discovered:
			var lrel = Vector2(lm.global_position.x - ppos.x, lm.global_position.z - ppos.z)
			var lpt = center + lrel.limit_length((radius - 6.0) / world_scale) * world_scale
			draw_line(lpt - Vector2(5.5, 0), lpt + Vector2(5.5, 0), Palette.ACCENT, 2.0)
			draw_line(lpt - Vector2(0, 5.5), lpt + Vector2(0, 5.5), Palette.ACCENT, 2.0)
			draw_circle(lpt, 2.2, Palette.TEXT)

	# Hidden Points of Interest (shown once their cell is revealed or LinkTower active)
	for poi in get_tree().get_nodes_in_group("poi"):
		if poi is PointOfInterest and is_instance_valid(poi) and not poi.discovered and not poi.is_in_group("landmark_zone"):
			var ck_p: String = "%d_%d" % [int(floor(poi.global_position.x / 6.0)), int(floor(poi.global_position.z / 6.0))]
			var cell_seen: bool = linked or cell_set.has(ck_p)
			if cell_seen:
				var rel = Vector2(poi.global_position.x - ppos.x, poi.global_position.z - ppos.z)
				var pt = center + rel * world_scale
				if pt.distance_to(center) <= radius - 4.0:
					draw_circle(pt, 4.2, Palette.ACCENT)
					var poi_pulse: float = 6.5 + 1.8 * sin(Time.get_ticks_msec() * 0.009)
					draw_arc(pt, poi_pulse, 0.0, TAU, 16, Color(Palette.ACCENT.r, Palette.ACCENT.g, Palette.ACCENT.b, 0.85), 1.4)
	
	# Active Supply Drops & Claimed Base Perimeter
	var evs = get_node_or_null("/root/EventSystem")
	if evs != null:
		for eid in evs.active_events:
			var ev: Dictionary = evs.active_events[eid]
			if str(ev.get("type", "")) == "supply_drop" and int(ev.get("region_id", 1)) == cur_region:
				var p_arr: Array = ev.get("pos", [0.0, 0.0, 0.0])
				var rel_ev: Vector2 = Vector2(float(p_arr[0]) - ppos.x, float(p_arr[2]) - ppos.z)
				var pt_ev: Vector2 = center + rel_ev * world_scale
				if pt_ev.distance_to(center) <= radius - 4.0:
					draw_rect(Rect2(pt_ev - Vector2(3.5, 3.5), Vector2(7.0, 7.0)), Palette.WARNING)
					draw_arc(pt_ev, 6.0 + 1.5 * sin(Time.get_ticks_msec() * 0.01), 0.0, TAU, 14, Palette.WARNING, 1.4)
	var bs = get_node_or_null("/root/BaseSystem")
	var bid: String = "base_r%d" % cur_region
	if bs != null and bs.bases.has(bid):
		var c_arr: Array = bs.bases[bid].get("center", [0.0, 0.0, 0.0])
		var rel_b: Vector2 = Vector2(float(c_arr[0]) - ppos.x, float(c_arr[2]) - ppos.z)
		var pt_b: Vector2 = center + rel_b * world_scale
		var rad_b: float = float(bs.bases[bid].get("radius", 18.0)) * world_scale
		if pt_b.distance_to(center) <= radius:
			draw_arc(pt_b, minf(rad_b, radius - 4.0), 0.0, TAU, 24, Color(Palette.SUCCESS.r, Palette.SUCCESS.g, Palette.SUCCESS.b, 0.35), 1.2)
	
	# Player center arrow
	draw_circle(center, 4.0, Palette.TEXT)
	
	# Regional Waypoint Compass on perimeter
	var waypoint_pos: Vector3 = Vector3.ZERO
	var has_waypoint: bool = false
	var wp_color: Color = Palette.ACCENT
	if not linked:
		for t in get_tree().get_nodes_in_group("link_tower"):
			if t is LinkTower and is_instance_valid(t) and not t.is_active:
				waypoint_pos = t.global_position
				has_waypoint = true
				wp_color = Palette.PRIMARY
				break
	if not has_waypoint and whm != null and whm.current_region_node != null and is_instance_valid(whm.current_region_node):
		for child in whm.current_region_node.get_children():
			if child is TransportHub:
				waypoint_pos = child.global_position
				has_waypoint = true
				wp_color = Palette.INFO
				break
	if has_waypoint:
		var rel_wp = Vector2(waypoint_pos.x - ppos.x, waypoint_pos.z - ppos.z)
		if rel_wp.length() > 2.5:
			var dir = rel_wp.normalized()
			var perp = Vector2(-dir.y, dir.x)
			var tip = center + dir * (radius + 2.0)
			var base_l = center + dir * (radius - 7.0) + perp * 5.0
			var base_r = center + dir * (radius - 7.0) - perp * 5.0
			draw_colored_polygon(PackedVector2Array([tip, base_l, base_r]), wp_color)
	
	# Zoom level indicator
	var zoom_lbl = "2.6x" if world_scale > 2.0 else "1.6x"
	draw_string(ThemeDB.fallback_font, Vector2(center.x - 12.0, size.y - 6.0), zoom_lbl, HORIZONTAL_ALIGNMENT_CENTER, -1, 11, Palette.TEXT_MUTED)
