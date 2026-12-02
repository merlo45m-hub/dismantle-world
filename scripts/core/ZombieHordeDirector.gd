extends Node

## ZombieHordeDirector - Manages dynamic zombie spawning, horde events, and population control
## Singleton autoload for managing zombie populations across all regions

class_name ZombieHordeDirector

signal horde_event_started(region_id: int, intensity: float)
signal horde_event_ended(region_id: int)
signal zombie_spawned(region_id: int, zombie_type: String, position: Vector3)

## Configuration
const BASE_SPAWN_INTERVAL: float = 30.0  # seconds between passive spawn attempts
const NIGHT_SPAWN_MULTIPLIER: float = 2.0
const HORDE_EVENT_COOLDOWN: float = 300.0  # 5 minutes between horde events
const MAX_ZOMBIES_PER_REGION: int = 50
const DESPAWN_DISTANCE: float = 150.0  # Despawn zombies beyond this distance from player

## Region Configuration
var region_data: Dictionary = {}
var spawn_timers: Dictionary = {}
var horde_event_timers: Dictionary = {}
var difficulty_multiplier: float = 1.0
var player_position: Vector3 = Vector3.ZERO
var current_region: int = 1

## Zombie type definitions per region
const REGION_ZOMBIE_TYPES: Dictionary = {
	1: {  # Rust Basin
		"types": ["industrial_worker", "hazmat_worker", "construction_zombie", "welder_zombie"],
		"weights": [0.3, 0.2, 0.3, 0.2],
		"tier_range": [1, 3]
	},
	2: {  # Drowned Sector
		"types": ["bloated_drowned", "drowned_worker", "harbor_zombie", "diver_zombie"],
		"weights": [0.25, 0.3, 0.25, 0.2],
		"tier_range": [2, 4]
	},
	3: {  # Crater Colony
		"types": ["irradiated_mutant", "crystalline_zombie", "tech_zombie", "hulk_mutant"],
		"weights": [0.3, 0.2, 0.3, 0.2],
		"tier_range": [3, 5]
	},
	4: {  # Chicago
		"types": ["urban_civilian", "office_worker", "commuter_zombie", "riot_police", "gang_member"],
		"weights": [0.3, 0.25, 0.25, 0.1, 0.1],
		"tier_range": [1, 4]
	}
}

## Zombie type definitions
const ZOMBIE_DEFINITIONS: Dictionary = {
	# Rust Basin
	"industrial_worker": {"hp": 100, "damage": 15, "speed": 2.5, "tier": 1, "hardness": 2},
	"hazmat_worker": {"hp": 120, "damage": 18, "speed": 2.2, "tier": 2, "hardness": 3},
	"construction_zombie": {"hp": 150, "damage": 22, "speed": 2.0, "tier": 2, "hardness": 3},
	"welder_zombie": {"hp": 180, "damage": 25, "speed": 1.8, "tier": 3, "hardness": 4},
	
	# Drowned Sector
	"bloated_drowned": {"hp": 200, "damage": 30, "speed": 1.5, "tier": 3, "hardness": 3, "explosive": true},
	"drowned_worker": {"hp": 130, "damage": 20, "speed": 2.0, "tier": 2, "hardness": 3},
	"harbor_zombie": {"hp": 180, "damage": 25, "speed": 1.8, "tier": 3, "hardness": 4},
	"diver_zombie": {"hp": 160, "damage": 28, "speed": 2.2, "tier": 3, "hardness": 4},
	
	# Crater Colony
	"irradiated_mutant": {"hp": 250, "damage": 35, "speed": 2.5, "tier": 4, "hardness": 5, "radiation": true},
	"crystalline_zombie": {"hp": 300, "damage": 40, "speed": 2.0, "tier": 4, "hardness": 5, "armor": true},
	"tech_zombie": {"hp": 200, "damage": 30, "speed": 3.0, "tier": 3, "hardness": 4, "ranged": true},
	"hulk_mutant": {"hp": 500, "damage": 60, "speed": 1.5, "tier": 5, "hardness": 6, "boss": true},
	
	# Chicago
	"urban_civilian": {"hp": 80, "damage": 12, "speed": 3.0, "tier": 1, "hardness": 1},
	"office_worker": {"hp": 90, "damage": 15, "speed": 2.8, "tier": 1, "hardness": 2},
	"commuter_zombie": {"hp": 110, "damage": 18, "speed": 2.5, "tier": 2, "hardness": 2},
	"riot_police": {"hp": 250, "damage": 30, "speed": 2.0, "tier": 4, "hardness": 5, "armor": true},
	"gang_member": {"hp": 150, "damage": 25, "speed": 3.2, "tier": 3, "hardness": 3},
}

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	# Register default regions
	_register_default_regions()
	print("ZombieHordeDirector initialized")

func _register_default_regions() -> void:
	var wp = get_node_or_null("/root/WorldProgression")
	if wp == null:
		return
	
	for region_id in [1, 2, 3, 4]:
		var spawn_points = _generate_spawn_points(region_id)
		var max_pop = MAX_ZOMBIES_PER_REGION
		region_data[region_id] = {
			"spawn_points": spawn_points,
			"max_population": max_pop,
			"current_population": 0,
			"active_zombies": [],
			"horde_active": false,
			"horde_timer": 0.0,
			"last_horde_time": 0.0
		}
		spawn_timers[region_id] = _rng.randf_range(BASE_SPAWN_INTERVAL * 0.5, BASE_SPAWN_INTERVAL * 1.5)
		horde_event_timers[region_id] = _rng.randf_range(HORDE_EVENT_COOLDOWN * 0.5, HORDE_EVENT_COOLDOWN * 1.5)

func _generate_spawn_points(region_id: int) -> Array[Vector3]:
	# Generate spawn points around region landmarks
	var points: Array[Vector3] = []
	var wp = get_node_or_null("/root/WorldProgression")
	if wp == null or wp.current_region_node == null:
		return points
	
	var region_node = wp.current_region_node
	var bounds = _get_region_bounds(region_id)
	
	# Generate points around region bounds
	for i in range(20):
		var x = randf_range(bounds.x, bounds.x + bounds.width)
		var z = randf_range(bounds.y, bounds.y + bounds.height)
		var y = _get_ground_height(Vector3(x, 0, z))
		if y != null:
			points.append(Vector3(x, y, z))
	
	return points

func _get_region_bounds(region_id: int) -> Rect2:
	# Return approximate bounds for each region
	match region_id:
		1: return Rect2(-50, -50, 100, 100)  # Rust Basin
		2: return Rect2(-50, -50, 100, 100)  # Drowned Sector
		3: return Rect2(-50, -50, 100, 100)  # Crater Colony
		4: return Rect2(-60, -60, 120, 120)  # Chicago
		_: return Rect2(-50, -50, 100, 100)

func _get_ground_height(position: Vector3) -> float:
	var vp := get_viewport()
	var world_3d := vp.get_world_3d() if vp != null else null
	if world_3d == null:
		return 0.0
	var space_state = world_3d.direct_space_state
	var query = PhysicsRayQueryParameters3D.create(position + Vector3(0, 50, 0), position - Vector3(0, 100, 0))
	var result = space_state.intersect_ray(query)
	if result:
		return result.position.y
	return 0.0

func _process(delta: float) -> void:
	_update_player_position()
	_update_spawn_timers(delta)
	_update_horde_events(delta)
	_check_despawns()

func _update_player_position() -> void:
	var player = get_tree().get_first_node_in_group("player")
	if player != null and player is Node3D:
		player_position = (player as Node3D).global_position
		var wp = get_node_or_null("/root/WorldProgression")
		if wp != null:
			current_region = wp.current_region

func _update_spawn_timers(delta: float) -> void:
	for region_id in region_data.keys():
		var data = region_data[region_id]
		if data.current_population >= data.max_population:
			continue
		
		spawn_timers[region_id] -= delta
		if spawn_timers[region_id] <= 0.0:
			_try_passive_spawn(region_id)
			spawn_timers[region_id] = _rng.randf_range(BASE_SPAWN_INTERVAL * 0.5, BASE_SPAWN_INTERVAL * 1.5) * _get_spawn_interval_multiplier(region_id)

func _get_spawn_interval_multiplier(region_id: int) -> float:
	var multiplier = 1.0 / difficulty_multiplier
	
	# Night bonus
	var dnc = get_node_or_null("/root/DayNightCycle")
	if dnc != null and dnc.get_phase() == "night":
		multiplier *= 0.5  # Faster spawns at night
	
	# Weather effects
	var ws = get_node_or_null("/root/WeatherSystem")
	if ws != null:
		var weather = ws.get_weather()
		if weather in ["ash_storm", "radiation_fog"]:
			multiplier *= 0.7
		elif weather == "nuclear_winter":
			multiplier *= 0.5
	
	return max(0.2, multiplier)

func get_horde_escalation(region_id: int) -> float:
	var scale_val: float = difficulty_multiplier
	var dnc = get_node_or_null("/root/DayNightCycle")
	if dnc != null and dnc.get_phase() == "night":
		scale_val *= 1.5
	var evs = get_node_or_null("/root/EventSystem")
	if evs != null:
		scale_val += float(evs.active_events.size()) * 0.25
	if region_data.has(region_id) and bool(region_data[region_id].get("horde_active", false)):
		scale_val *= 1.25
	return clampf(scale_val, 0.5, 4.0)

func _try_passive_spawn(region_id: int) -> void:
	var data = region_data[region_id]
	if data.current_population >= data.max_population:
		return
	
	var spawn_points = data.spawn_points
	if spawn_points.is_empty():
		return
	
	# Find valid spawn point away from player
	var valid_points: Array[Vector3] = []
	for point in spawn_points:
		if point.distance_to(player_position) > 30.0:  # Min 30m from player
			valid_points.append(point)
	
	if valid_points.is_empty():
		return
	
	var spawn_point = valid_points[_rng.randi_range(0, valid_points.size() - 1)]
	var zombie_type = _select_zombie_type(region_id)
	_request_spawn_internal(region_id, zombie_type, 1, spawn_point)

func _select_zombie_type(region_id: int) -> String:
	var region_def = REGION_ZOMBIE_TYPES[region_id]
	if region_def == null:
		return "urban_civilian"
	
	var types = region_def.types
	var weights = region_def.weights
	var total_weight = 0.0
	for w in weights:
		total_weight += w
	
	var roll = _rng.randf() * total_weight
	var accumulated = 0.0
	for i in range(types.size()):
		accumulated += weights[i]
		if roll <= accumulated:
			return types[i]
	
	return types[0]

func _request_spawn_internal(region_id: int, zombie_type: String, count: int, position: Vector3) -> void:
	var data = region_data[region_id]
	for i in range(count):
		if data.current_population >= data.max_population:
			break
		
		var zombie_def = ZOMBIE_DEFINITIONS[zombie_type]
		if zombie_def == null:
			continue
		
		# Spawn zombie at position
		var zombie_scene = _get_zombie_scene(zombie_type)
		if zombie_scene == null:
			continue
		
		var zombie = zombie_scene.instantiate() as Node3D
		if zombie == null:
			continue
		
		# Apply zombie definition
		zombie.global_position = position + Vector3(randf_range(-2.0, 2.0), 0.5, randf_range(-2.0, 2.0))
		
		# Configure zombie from definition
		if zombie.has_method("configure_from_definition"):
			zombie.configure_from_definition(zombie_def)
		
		# Get region node
		var wp = get_node_or_null("/root/WorldProgression")
		if wp != null and wp.current_region_node != null:
			wp.current_region_node.add_child(zombie)
			data.active_zombies.append(zombie)
			data.current_population += 1
			
			zombie_spawned.emit(region_id, zombie_type, position)

func _get_zombie_scene(zombie_type: String) -> PackedScene:
	# Map zombie types to scene paths
	var scene_map = {
		# Rust Basin
		"industrial_worker": "res://scenes/enemies/industrial_worker.tscn",
		"hazmat_worker": "res://scenes/enemies/hazmat_worker.tscn",
		"construction_zombie": "res://scenes/enemies/construction_zombie.tscn",
		"welder_zombie": "res://scenes/enemies/welder_zombie.tscn",
		# Drowned Sector
		"bloated_drowned": "res://scenes/enemies/bloated_drowned.tscn",
		"drowned_worker": "res://scenes/enemies/drowned_worker.tscn",
		"harbor_zombie": "res://scenes/enemies/harbor_zombie.tscn",
		"diver_zombie": "res://scenes/enemies/diver_zombie.tscn",
		# Crater Colony
		"irradiated_mutant": "res://scenes/enemies/irradiated_mutant.tscn",
		"crystalline_zombie": "res://scenes/enemies/crystalline_zombie.tscn",
		"tech_zombie": "res://scenes/enemies/tech_zombie.tscn",
		"hulk_mutant": "res://scenes/enemies/hulk_mutant.tscn",
		# Chicago
		"urban_civilian": "res://scenes/enemies/urban_civilian.tscn",
		"office_worker": "res://scenes/enemies/office_worker.tscn",
		"commuter_zombie": "res://scenes/enemies/commuter_zombie.tscn",
		"riot_police": "res://scenes/enemies/riot_police.tscn",
		"gang_member": "res://scenes/enemies/gang_member.tscn",
	}
	
	var path = scene_map.get(zombie_type, "res://scenes/enemies/urban_civilian.tscn")
	if ResourceLoader.exists(path):
		return load(path)
	return null

func _update_horde_events(delta: float) -> void:
	for region_id in region_data.keys():
		var data = region_data[region_id]
		
		if data.horde_active:
			data.horde_timer -= delta
			if data.horde_timer <= 0.0:
				_end_horde_event(region_id)
		else:
			horde_event_timers[region_id] -= delta
			if horde_event_timers[region_id] <= 0.0:
				_try_trigger_horde_event(region_id)

func _try_trigger_horde_event(region_id: int) -> void:
	var data = region_data[region_id]
	if data.horde_active or data.current_population > data.max_population * 0.8:
		horde_event_timers[region_id] = _rng.randf_range(HORDE_EVENT_COOLDOWN * 0.5, HORDE_EVENT_COOLDOWN * 1.5)
		return
	
	# Check if conditions are right for horde event
	var roll = _rng.randf()
	var base_chance = 0.02  # 2% base chance per check
	
	# Increase chance at night
	var dnc = get_node_or_null("/root/DayNightCycle")
	if dnc != null and dnc.get_phase() == "night":
		base_chance *= 3.0
	
	# Increase during weather events
	var ws = get_node_or_null("/root/WeatherSystem")
	if ws != null:
		var weather = ws.get_weather()
		if weather in ["ash_storm", "radiation_fog", "nuclear_winter"]:
			base_chance *= 2.0
	
	if roll < base_chance:
		_start_horde_event(region_id)
	else:
		horde_event_timers[region_id] = _rng.randf_range(HORDE_EVENT_COOLDOWN * 0.5, HORDE_EVENT_COOLDOWN * 1.5)

func _start_horde_event(region_id: int) -> void:
	var data = region_data[region_id]
	data.horde_active = true
	data.horde_timer = _rng.randf_range(60.0, 180.0)  # 1-3 minutes
	
	horde_event_started.emit(region_id, _rng.randf_range(0.5, 1.5))
	
	# Spawn initial wave
	var intensity = _rng.randf_range(0.5, 1.5)
	_spawn_horde_wave(region_id, intensity)
	
	# Schedule subsequent waves
	_spawn_subsequent_waves(region_id)

func _spawn_horde_wave(region_id: int, intensity: float) -> void:
	var data = region_data[region_id]
	if data.current_population >= data.max_population:
		return
	
	var spawn_count = int(5 * intensity * difficulty_multiplier)
	spawn_count = min(spawn_count, data.max_population - data.current_population)
	if spawn_count <= 0:
		return
	
	# Spawn mixed horde near player but not too close
	var spawn_center = player_position + Vector3(randf_range(-40.0, 40.0), 0, randf_range(-40.0, 40.0))
	var spawn_points = _get_points_near(spawn_center, 50.0, spawn_count)
	
	var region_def = REGION_ZOMBIE_TYPES[region_id]
	if region_def == null:
		return
	
	for i in range(spawn_points.size()):
		if data.current_population >= data.max_population:
			break
		var zombie_type = _select_zombie_type(region_id)
		_request_spawn_internal(region_id, zombie_type, 1, spawn_points[i])

func _get_points_near(center: Vector3, radius: float, count: int) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for i in range(count):
		var angle = _rng.randf() * TAU
		var dist = _rng.randf_range(radius * 0.3, radius)
		var point = center + Vector3(cos(angle), 0, sin(angle)) * dist
		point.y = _get_ground_height(point)
		points.append(point)
	return points

func _spawn_subsequent_waves(region_id: int) -> void:
	var data = region_data[region_id]
	if not data.horde_active:
		return
	
	# Schedule next wave in 15-45 seconds
	var timer = get_tree().create_timer(_rng.randf_range(15.0, 45.0))
	timer.timeout.connect(func(): _spawn_horde_wave(region_id, _rng.randf_range(0.3, 1.0)))

func _end_horde_event(region_id: int) -> void:
	var data = region_data[region_id]
	data.horde_active = false
	data.last_horde_time = Time.get_unix_time_from_system()
	horde_event_timers[region_id] = _rng.randf_range(HORDE_EVENT_COOLDOWN * 0.5, HORDE_EVENT_COOLDOWN * 1.5)
	horde_event_ended.emit(region_id)

func _check_despawns() -> void:
	for region_id in region_data.keys():
		var data = region_data[region_id]
		var to_remove: Array[Node3D] = []
		
		for zombie in data.active_zombies:
			if not is_instance_valid(zombie):
				to_remove.append(zombie)
				continue
			
			if zombie.global_position.distance_to(player_position) > DESPAWN_DISTANCE:
				to_remove.append(zombie)
		
		for zombie in to_remove:
			data.active_zombies.erase(zombie)
			data.current_population = max(0, data.current_population - 1)
			if is_instance_valid(zombie):
				zombie.queue_free()

func request_spawn(region_id: int, zombie_type: String, count: int, position: Vector3) -> void:
	_request_spawn_internal(region_id, zombie_type, count, position)

func trigger_horde_event(region_id: int, intensity: float = 1.0, duration: float = 120.0) -> void:
	var data = region_data[region_id]
	if not data.horde_active:
		data.horde_active = true
		data.horde_timer = duration
		horde_event_started.emit(region_id, 1.0)
		_spawn_horde_wave(region_id, 1.0)
		_spawn_subsequent_waves(region_id)

func get_horde_status(region_id: int) -> Dictionary:
	var data = region_data[region_id]
	return {
		"active": data.horde_active,
		"population": data.current_population,
		"max_population": data.max_population,
		"event_active": data.horde_active,
		"horde_timer": data.horde_timer if data.horde_active else 0.0
	}

func set_difficulty_multiplier(multiplier: float) -> void:
	difficulty_multiplier = clamp(multiplier, 0.5, 3.0)

func set_player_position(position: Vector3) -> void:
	player_position = position

func get_zombie_definition(zombie_type: String) -> Dictionary:
	return ZOMBIE_DEFINITIONS.get(zombie_type, {})

func serialize() -> Dictionary:
	var state = {
		"region_data": {},
		"difficulty_multiplier": difficulty_multiplier
	}
	
	for region_id in region_data:
		var data = region_data[region_id]
		state.region_data[str(region_id)] = {
			"max_population": data.max_population,
			"current_population": data.current_population,
			"horde_active": data.horde_active,
			"horde_timer": data.horde_timer,
			"last_horde_time": data.last_horde_time
		}
	
	return state

func deserialize(state: Dictionary) -> void:
	difficulty_multiplier = state.get("difficulty_multiplier", 1.0)
	
	var saved_regions: Dictionary = state.get("region_data", {})
	for region_id_str in saved_regions:
		var data = saved_regions[region_id_str]
		var region_id = int(region_id_str)
		if region_data.has(region_id):
			region_data[region_id].max_population = data.get("max_population", MAX_ZOMBIES_PER_REGION)
			region_data[region_id].current_population = 0  # Reset on load
			region_data[region_id].horde_active = data.get("horde_active", false)
			region_data[region_id].horde_timer = data.get("horde_timer", 0.0)
			region_data[region_id].last_horde_time = data.get("last_horde_time", 0.0)
	
	# Re-register regions
	_register_default_regions()

func get_active_zombie_count(region_id: int) -> int:
	return region_data[region_id].current_population

func get_max_population(region_id: int) -> int:
	return region_data[region_id].max_population

func is_horde_active(region_id: int) -> bool:
	return region_data[region_id].horde_active
