extends Node

signal region_unlocked(region_id: int)
signal tech_scavenged(tech_id: String, count: int, required: int)
signal transport_repaired(region_id: int)
signal milestone_completed(region_id: int, milestone_id: String)
signal extraction_completed()
signal extraction_countdown_started(duration: float)
signal extraction_countdown_tick(seconds_left: int)
signal hazard_mode_changed(active: bool)
signal weather_changed(weather_name: String, description: String, scrap_bonus: float)

enum Region {
	RUST_BASIN = 1,
	DROWNED_SECTOR = 2,
	CRATER_COLONY = 3,
	CHICAGO = 4,
	EXTRACTION = 5
}

var current_region: int = Region.RUST_BASIN
var unlocked_regions: Array[int] = [Region.RUST_BASIN]
var repaired_transports: Array[int] = []
var completed_milestones: Dictionary = {} # region_id -> Array[String]
var game_completed: bool = false
var hazard_mode: bool = false
var active_weather: String = "CLEAR"
var weather_scrap_bonus: float = 1.0
var weather_timer: float = 45.0
var extraction_countdown: float = -1.0
var _last_tick_sec: int = -1

func _process(delta: float) -> void:
	weather_timer -= delta
	if weather_timer <= 0.0:
		cycle_weather()
	
	if extraction_countdown > 0.0:
		extraction_countdown -= delta
		var cur_sec = int(ceil(extraction_countdown))
		if cur_sec != _last_tick_sec:
			_last_tick_sec = cur_sec
			extraction_countdown_tick.emit(cur_sec)
			var audio = get_node_or_null("/root/AudioManager")
			if audio != null and cur_sec <= 5 and cur_sec > 0:
				audio.play_cue("klaxon")
		if extraction_countdown <= 0.0:
			extraction_countdown = -1.0
			trigger_extraction()

func cycle_weather() -> void:
	if active_weather == "CLEAR":
		match current_region:
			Region.DROWNED_SECTOR:
				active_weather = "HIGH_TIDE"
				weather_scrap_bonus = 1.30
			Region.CRATER_COLONY:
				active_weather = "RAD_FLARE"
				weather_scrap_bonus = 1.35
			Region.CHICAGO:
				active_weather = "WIND_SHEAR"
				weather_scrap_bonus = 1.25
			_:
				active_weather = "DUST_STORM"
				weather_scrap_bonus = 1.25
		weather_timer = 30.0
	else:
		active_weather = "CLEAR"
		weather_scrap_bonus = 1.0
		weather_timer = 45.0
	
	weather_changed.emit(active_weather, get_weather_desc(), weather_scrap_bonus)
	var rb_script = load("res://scripts/world/RegionBuilder.gd")
	if rb_script != null and rb_script.has_method("apply_weather_to_particles"):
		rb_script.apply_weather_to_particles(get_tree(), active_weather)

func get_weather_desc() -> String:
	match active_weather:
		"DUST_STORM":
			return "DUST STORM (+25% SCRAP YIELD)"
		"HIGH_TIDE":
			return "HIGH TIDE SURGE (+30% SALVAGE)"
		"RAD_FLARE":
			return "RADIATION FLARE (+35% ENERGY CELL EFFICIENCY)"
		"WIND_SHEAR":
			return "WIND SHEAR (+25% AERIAL SALVAGE)"
		_:
			return "CLEAR SKIES"

## Repair requirements for each regional transport barrier
const TRANSPORT_COSTS: Dictionary = {
	Region.DROWNED_SECTOR: {
		"scrap_metal": 20,
		"copper_wire": 8,
		"induction_motor": 1
	},
	Region.CRATER_COLONY: {
		"titanium_plate": 16,
		"hydraulic_pump": 6,
		"ceramic_turbine": 1
	},
	Region.CHICAGO: {
		"superconductor": 8,
		"ceramic_turbine": 4,
		"fusion_cell": 1
	},
	Region.EXTRACTION: {
		"superconductor": 10,
		"fusion_cell": 2
	}
}

func _ready() -> void:
	load_saved_data()

func load_saved_data() -> void:
	reset_state()
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		hazard_mode = save.saved_hazard_mode
		if not save.saved_world_state.is_empty():
			hydrate(save.saved_world_state)

func serialize() -> Dictionary:
	return {
		"current_region": current_region,
		"unlocked_regions": unlocked_regions.duplicate(),
		"repaired_transports": repaired_transports.duplicate(),
		"completed_milestones": completed_milestones.duplicate(true),
		"game_completed": game_completed
	}

func toggle_hazard_mode() -> bool:
	hazard_mode = not hazard_mode
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.saved_hazard_mode = hazard_mode
		save.save_all()
	hazard_mode_changed.emit(hazard_mode)
	return hazard_mode

func reset_state() -> void:
	current_region = Region.RUST_BASIN
	unlocked_regions.assign([Region.RUST_BASIN])
	repaired_transports.clear()
	completed_milestones.clear()
	game_completed = false
	hazard_mode = false
	active_weather = "CLEAR"
	weather_scrap_bonus = 1.0
	weather_timer = 45.0
	extraction_countdown = -1.0
	_last_tick_sec = -1

func hydrate(data: Dictionary) -> void:
	current_region = int(data.get("current_region", Region.RUST_BASIN))
	var ur: Array[int] = []
	for r in data.get("unlocked_regions", [Region.RUST_BASIN]):
		ur.append(int(r))
	unlocked_regions = ur if not ur.is_empty() else [Region.RUST_BASIN]
	
	var rt: Array[int] = []
	for r in data.get("repaired_transports", []):
		rt.append(int(r))
	repaired_transports = rt
	
	completed_milestones.clear()
	var cm = data.get("completed_milestones", {})
	if cm is Dictionary:
		for k in cm:
			var rk: int = int(k)
			if not completed_milestones.has(rk):
				completed_milestones[rk] = []
			var arr = cm[k]
			if arr is Array:
				for m in arr:
					var ms: String = str(m)
					if not ms in completed_milestones[rk]:
						completed_milestones[rk].append(ms)
	game_completed = bool(data.get("game_completed", false))

func get_transport_requirements(target_region: int) -> Dictionary:
	return TRANSPORT_COSTS.get(target_region, {})

func can_hop(target_region: int) -> bool:
	if target_region in unlocked_regions:
		return true
	if target_region in repaired_transports:
		return true
	return false

func repair_transport(target_region: int) -> bool:
	if target_region in repaired_transports:
		return true
	
	var costs = get_transport_requirements(target_region)
	if costs.is_empty():
		return false
	
	var inv = get_node_or_null("/root/InventoryManager")
	if inv == null:
		return false
	
	if not inv.can_afford(costs):
		return false
	
	inv.spend_resources(costs)
	repaired_transports.append(target_region)
	if not target_region in unlocked_regions:
		unlocked_regions.append(target_region)
	
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("upgrade", 0.02)
	
	transport_repaired.emit(target_region)
	region_unlocked.emit(target_region)
	
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.save_all()
	return true

func start_extraction_sequence(duration: float = 15.0) -> void:
	if extraction_countdown > 0.0 or game_completed:
		return
	extraction_countdown = duration
	_last_tick_sec = int(ceil(extraction_countdown))
	extraction_countdown_started.emit(duration)
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play_cue("klaxon")
		audio.set_combat_intensity(1.0)
	var zhd = get_node_or_null("/root/ZombieHordeDirector")
	if zhd != null:
		zhd.trigger_horde_event(current_region, 1.35, duration)

func trigger_extraction() -> void:
	extraction_countdown = -1.0
	game_completed = true
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("hop", 0.02)
		audio.set_combat_intensity(0.0)
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null:
		inv.add_item("titanium_plate", 5)
	var fs = get_node_or_null("/root/FactionSystem")
	if fs != null:
		fs.adjust_reputation("survivors", 25)
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.save_all()
	extraction_completed.emit()

func has_milestone(region_id: int, milestone_id: String) -> bool:
	if completed_milestones.has(region_id):
		return milestone_id in completed_milestones[region_id]
	if completed_milestones.has(str(region_id)):
		return milestone_id in completed_milestones[str(region_id)]
	return false

func complete_milestone(region_id: int, milestone_id: String) -> void:
	if not completed_milestones.has(region_id):
		completed_milestones[region_id] = []
	if not milestone_id in completed_milestones[region_id]:
		completed_milestones[region_id].append(milestone_id)
		milestone_completed.emit(region_id, milestone_id)

func get_bosses_defeated_count() -> int:
	var count := 0
	for r in [1, 2, 3, 4]:
		if has_milestone(r, "boss_defeated"):
			count += 1
	return count

func get_mastered_regions_count() -> int:
	var count := 0
	for r in [1, 2, 3, 4]:
		if has_milestone(r, "region_mastered"):
			count += 1
	return count

func get_discovered_pois_count() -> int:
	var count := 0
	for r in [1, 2, 3, 4]:
		var arr = completed_milestones.get(r, completed_milestones.get(str(r), []))
		if arr is Array:
			for m in arr:
				if str(m).begins_with("poi_"):
					count += 1
	return count

func get_discovered_landmarks_count() -> int:
	var count := 0
	for r in [1, 2, 3, 4]:
		var arr = completed_milestones.get(r, completed_milestones.get(str(r), []))
		if arr is Array:
			for m in arr:
				if str(m).begins_with("poi_lm_"):
					count += 1
	return count

func get_active_towers_count() -> int:
	var count := 0
	for r in [1, 2, 3, 4]:
		if has_milestone(r, "link_tower_active"):
			count += 1
	return count

func get_expedition_badges() -> Array[Dictionary]:
	var save = get_node_or_null("/root/SaveSystem")
	var dis_cnt: int = save.stat_objects_dismantled if save != null else 0
	var bosses: int = get_bosses_defeated_count()
	var towers: int = get_active_towers_count()
	var landmarks: int = get_discovered_landmarks_count()
	return [
		{"id": "first_salvage", "title": "First Salvage", "desc": "Dismantle your first object", "unlocked": dis_cnt >= 1},
		{"id": "master_dismantler", "title": "Master Dismantler", "desc": "Dismantle 50+ objects", "unlocked": dis_cnt >= 50},
		{"id": "world_hopper", "title": "World Hopper", "desc": "Unlock all 4 expedition worlds", "unlocked": unlocked_regions.size() >= 4},
		{"id": "relay_network", "title": "Relay Network", "desc": "Activate all 4 regional Link Towers", "unlocked": towers >= 4},
		{"id": "boss_hunter", "title": "Boss Hunter", "desc": "Defeat any regional boss", "unlocked": bosses >= 1},
		{"id": "apex_slayer", "title": "Apex Slayer", "desc": "Defeat all 4 regional bosses", "unlocked": bosses >= 4},
		{"id": "landmark_explorer", "title": "Landmark Explorer", "desc": "Discover 4 iconic landmarks", "unlocked": landmarks >= 4},
		{"id": "grand_cartographer", "title": "Grand Cartographer", "desc": "Discover all 9 iconic landmarks", "unlocked": landmarks >= 9}
	]

func evaluate_expedition_rating() -> Dictionary:
	var save = get_node_or_null("/root/SaveSystem")
	var inv = get_node_or_null("/root/InventoryManager")
	var d_cnt: int = save.stat_objects_dismantled if save != null else 0
	var e_cnt: int = save.stat_enemies_defeated if save != null else 0
	var b_cnt: int = get_bosses_defeated_count()
	var p_cnt: int = get_discovered_pois_count()
	var m_cnt: int = get_mastered_regions_count()
	
	var base_score: int = (d_cnt * 10) + (e_cnt * 25) + (b_cnt * 250) + (p_cnt * 100) + (m_cnt * 300)
	var t_played: float = save.stat_time_played if save != null else 0.0
	var t_str: String = save.get_formatted_time_played() if save != null else "00:00"
	
	var badges: Array[String] = []
	if t_played > 0.0 and t_played <= 300.0:
		base_score += 300
		badges.append("Speed Demon (<5m)")
	elif t_played > 0.0 and t_played <= 600.0:
		base_score += 150
		badges.append("Swift Scavenger (<10m)")
	
	if hazard_mode:
		base_score = int(float(base_score) * 1.5)
	
	if b_cnt >= 4:
		badges.append("Apex Slayer")
	if p_cnt >= 2:
		badges.append("Master Cartographer")
	if inv != null and inv.unlocked_perks.size() >= 3:
		badges.append("Overclocker")
	if hazard_mode:
		badges.append("Hazard Survivor")
	if m_cnt >= 1:
		badges.append("Sector Purger")
	
	var rank = "C"
	if base_score >= 1500:
		rank = "S"
	elif base_score >= 1000:
		rank = "A"
	elif base_score >= 600:
		rank = "B"
	
	var badge_str = ", ".join(badges) if not badges.is_empty() else "None"
	var summary = "RANK %s EXPEDITION EVALUATION (Score: %d | Time: %s)\nBadges: [%s]\nDismantled: %d | Enemies: %d | Bosses: %d/4 | POIs: %d" % [
		rank, base_score, t_str, badge_str, d_cnt, e_cnt, b_cnt, p_cnt
	]
	
	return {
		"rank": rank,
		"score": base_score,
		"badges": badges,
		"summary_text": summary
	}
