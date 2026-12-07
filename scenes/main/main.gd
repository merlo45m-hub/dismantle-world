extends Node3D

@onready var player: PlayerController = $Player
@onready var hud: HUD = $HUD
@onready var camera: Camera3D = $Camera3D
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var sun_light: DirectionalLight3D = $DirectionalLight3D

var camera_offset: Vector3 = Vector3(0, 12.5, 9.5)
var _look_ahead: Vector3 = Vector3.ZERO
var _shake_intensity: float = 0.0
var _shake_timer: float = 0.0
var _needs_tick_timer: float = 0.0
var _lighting_sync_timer: float = 0.0
var _cached_weather_region: Node = null
var _cached_weather_particles: CPUParticles3D = null
var _last_applied_weather_id: String = ""

func _ready() -> void:
	add_to_group("camera_host")
	if world_env != null:
		world_env.add_to_group("host_world_environment")
	if hud != null and player != null:
		hud.setup_player(player)
	
	var wp = get_node_or_null("/root/WorldProgression")
	var whm = get_node_or_null("/root/WorldHopManager")
	var dnc = get_node_or_null("/root/DayNightCycle")
	var start_region = wp.current_region if wp != null else 1
	if whm != null:
		whm.register_host($WorldRoot, hud)
		if not whm.hop_completed.is_connected(_on_region_hop_completed):
			whm.hop_completed.connect(_on_region_hop_completed)
		whm.load_initial_region(start_region)
	if dnc != null and not dnc.phase_changed.is_connected(_on_day_phase_changed):
		dnc.phase_changed.connect(_on_day_phase_changed)
	if wp != null and not wp.weather_changed.is_connected(_on_weather_changed):
		wp.weather_changed.connect(_on_weather_changed)
	var evs = get_node_or_null("/root/EventSystem")
	if evs != null and not evs.event_started.is_connected(_on_world_event_started):
		evs.event_started.connect(_on_world_event_started)
	sync_day_night_lighting()
	_sync_active_supply_drops()
	
	if player != null and camera != null:
		camera.global_position = player.global_position + camera_offset
		camera.look_at(player.global_position + Vector3(0, 0.8, 0), Vector3.UP)

func _on_region_hop_completed(_region_id: int) -> void:
	_cached_weather_region = null
	_cached_weather_particles = null
	_last_applied_weather_id = ""
	sync_day_night_lighting()
	_sync_active_supply_drops()

func _exit_tree() -> void:
	var whm = get_node_or_null("/root/WorldHopManager")
	if whm != null and whm.hop_completed.is_connected(_on_region_hop_completed):
		whm.hop_completed.disconnect(_on_region_hop_completed)
	var dnc = get_node_or_null("/root/DayNightCycle")
	if dnc != null and dnc.phase_changed.is_connected(_on_day_phase_changed):
		dnc.phase_changed.disconnect(_on_day_phase_changed)
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null and wp.weather_changed.is_connected(_on_weather_changed):
		wp.weather_changed.disconnect(_on_weather_changed)
	var evs = get_node_or_null("/root/EventSystem")
	if evs != null and evs.event_started.is_connected(_on_world_event_started):
		evs.event_started.disconnect(_on_world_event_started)

func _on_world_event_started(eid: String, ev_data: Dictionary) -> void:
	if str(ev_data.get("type", "")) != "supply_drop":
		return
	var wp = get_node_or_null("/root/WorldProgression")
	var cur_reg: int = int(wp.current_region) if wp != null else 1
	if int(ev_data.get("region_id", 1)) != cur_reg:
		return
	var whm = get_node_or_null("/root/WorldHopManager")
	var parent_reg: Node = whm.current_region_node if (whm != null and is_instance_valid(whm.current_region_node)) else $WorldRoot
	var pos_arr = ev_data.get("pos", [6.0, 0.0, -6.0])
	var pos := Vector3(6.0, 0.0, -6.0)
	if pos_arr is Array and pos_arr.size() >= 3:
		pos = Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2]))
	SupplyDropPod.spawn(parent_reg, pos, eid, cur_reg)

func _sync_active_supply_drops() -> void:
	var evs = get_node_or_null("/root/EventSystem")
	if evs == null:
		return
	for eid in evs.active_events:
		var ev_data: Dictionary = evs.active_events[eid]
		_on_world_event_started(str(eid), ev_data)

func _on_day_phase_changed(_new_phase: String, _old_phase: String) -> void:
	sync_day_night_lighting()

func _on_weather_changed(_weather_name: String = "", _desc: String = "", _bonus: float = 1.0) -> void:
	sync_day_night_lighting()

func sync_day_night_lighting() -> void:
	var dnc = get_node_or_null("/root/DayNightCycle")
	var wp = get_node_or_null("/root/WorldProgression")
	var region_id: int = int(wp.current_region) if wp != null else 1
	var phase: String = str(dnc.get_phase()) if (dnc != null and dnc.has_method("get_phase")) else "day"
	var hour: float = float(dnc.get_hour()) if (dnc != null and dnc.has_method("get_hour")) else 12.0

	var target_color: Color = Color(0.98, 0.96, 0.92, 1.0)
	var target_energy: float = 1.35
	var target_pitch_deg: float = -48.0
	var ambient_mult: float = 1.0

	if region_id == 4:
		# Keep Chicago's signature Blue Hour twilight aesthetic prominent across the cycle
		var is_night_phase: bool = (phase == "night")
		target_color = Color(0.56, 0.68, 0.94, 1.0) if is_night_phase else Color(0.68, 0.78, 0.98, 1.0)
		target_energy = 0.78 if is_night_phase else 0.94
		target_pitch_deg = -34.0 if is_night_phase else -40.0
		ambient_mult = 0.82 if is_night_phase else 0.95
	else:
		match phase:
			"dawn":
				target_color = Color(1.0, 0.78, 0.62, 1.0)
				target_energy = 1.05
				target_pitch_deg = -26.0
				ambient_mult = 0.86
			"day":
				var noon_arc: float = 1.0 - abs((hour - 13.0) / 5.0)
				target_color = Color(0.98, 0.96, 0.92, 1.0)
				target_energy = 1.25 + clamp(noon_arc, 0.0, 1.0) * 0.15
				target_pitch_deg = -44.0 - clamp(noon_arc, 0.0, 1.0) * 14.0
				ambient_mult = 1.0
			"dusk":
				target_color = Color(1.0, 0.64, 0.44, 1.0)
				target_energy = 0.92
				target_pitch_deg = -22.0
				ambient_mult = 0.78
			_:
				target_color = Color(0.42, 0.52, 0.78, 1.0)
				target_energy = 0.48
				target_pitch_deg = -38.0
				ambient_mult = 0.58

	if sun_light != null:
		sun_light.light_color = target_color
		sun_light.light_energy = target_energy
		sun_light.rotation_degrees = Vector3(target_pitch_deg, 30.0, 0.0)
	if world_env != null and world_env.environment != null:
		var env: Environment = world_env.environment
		var base_amb: float = float(env.get_meta("base_ambient_energy", 0.9))
		env.ambient_light_energy = base_amb * ambient_mult
		var base_fog_col: Color = env.get_meta("base_fog_color", env.fog_light_color)
		var base_fog_den: float = float(env.get_meta("base_fog_density", 0.0045))
		var weather_id: String = str(wp.active_weather) if wp != null else "CLEAR"
		var whm_w = get_node_or_null("/root/WorldHopManager")
		var cur_reg_node: Node = whm_w.current_region_node if (whm_w != null and is_instance_valid(whm_w.current_region_node)) else null
		if cur_reg_node != null and (cur_reg_node != _cached_weather_region or weather_id != _last_applied_weather_id):
			if cur_reg_node != _cached_weather_region or _cached_weather_particles == null or not is_instance_valid(_cached_weather_particles):
				_cached_weather_region = cur_reg_node
				_cached_weather_particles = cur_reg_node.find_child("RegionWeatherParticles", true, false) as CPUParticles3D
			if _cached_weather_particles != null:
				WorldAtmosphere.apply_weather_to_particle_node(_cached_weather_particles, weather_id)
			_last_applied_weather_id = weather_id
		match weather_id:
			"DUST_STORM":
				env.fog_light_color = base_fog_col.lerp(Color(0.68, 0.44, 0.24), 0.55)
				env.fog_density = minf(base_fog_den * 1.85, 0.0095)
				env.glow_intensity = 0.46
			"HIGH_TIDE", "ACID_RAIN":
				env.fog_light_color = base_fog_col.lerp(Color(0.22, 0.58, 0.48), 0.50)
				env.fog_density = minf(base_fog_den * 1.75, 0.0090)
				env.glow_intensity = 0.52
			"RAD_FLARE", "SOLAR_FLARE":
				env.fog_light_color = base_fog_col.lerp(Color(0.88, 0.62, 0.28), 0.45)
				env.fog_density = minf(base_fog_den * 1.35, 0.0075)
				env.glow_intensity = 0.68
			"WIND_SHEAR":
				env.fog_light_color = base_fog_col.lerp(Color(0.26, 0.36, 0.62), 0.45)
				env.fog_density = minf(base_fog_den * 1.55, 0.0082)
				env.glow_intensity = 0.55
			_:
				env.fog_light_color = base_fog_col
				env.fog_density = base_fog_den
				env.glow_intensity = 0.42

func shake_camera(intensity: float = 0.22, duration: float = 0.16) -> void:
	var save = get_node_or_null("/root/SaveSystem")
	if save != null and not save.saved_shake:
		return
	_shake_intensity = max(_shake_intensity, intensity)
	_shake_timer = max(_shake_timer, duration)

func _process(delta: float) -> void:
	if player != null and camera != null:
		var vel_ahead: Vector3 = Vector3(player.velocity.x, 0.0, player.velocity.z) * 0.24
		_look_ahead = _look_ahead.lerp(vel_ahead, 4.5 * delta)
		var target_pos = player.global_position + camera_offset + _look_ahead
		var base_pos = camera.global_position.lerp(target_pos, 7.0 * delta)
		if _shake_timer > 0.0:
			_shake_timer = max(0.0, _shake_timer - delta)
			var jitter = Vector3(
				randf_range(-_shake_intensity, _shake_intensity),
				randf_range(-_shake_intensity * 0.6, _shake_intensity * 0.6),
				randf_range(-_shake_intensity, _shake_intensity)
			)
			camera.global_position = base_pos + jitter
			if _shake_timer <= 0.0:
				_shake_intensity = 0.0
		else:
			camera.global_position = base_pos
	_lighting_sync_timer += delta
	if _lighting_sync_timer >= 0.5:
		_lighting_sync_timer = 0.0
		sync_day_night_lighting()
	_needs_tick_timer += delta
	if _needs_tick_timer >= 10.0:
		_needs_tick_timer = 0.0
		var needs = get_node_or_null("/root/NeedsSystem")
		if needs != null:
			var dnc = get_node_or_null("/root/DayNightCycle")
			var is_night: bool = (dnc != null and str(dnc.get("current_phase")) == "night")
			needs.tick(0.05, 22.0, false, is_night)
