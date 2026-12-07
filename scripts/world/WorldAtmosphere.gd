class_name WorldAtmosphere
extends RefCounted

static func setup_post_processing(region: Node3D) -> WorldEnvironment:
	var we: WorldEnvironment = null
	if region.is_inside_tree() and region.get_tree() != null:
		we = region.get_tree().get_first_node_in_group("host_world_environment") as WorldEnvironment
	var created_local: bool = false
	if we == null or not is_instance_valid(we):
		we = region.find_child("PostProcessing", false, false) as WorldEnvironment
		if we == null:
			we = WorldEnvironment.new()
			we.name = "PostProcessing"
			created_local = true
	var env: Environment = we.environment if we.environment != null else Environment.new()

	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_hdr_threshold = 0.85
	env.glow_hdr_scale = 1.0

	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0

	env.adjustment_enabled = true
	env.adjustment_contrast = 1.05
	env.adjustment_saturation = 1.1
	env.fog_enabled = true

	var wp_fog = region.get_node_or_null("/root/WorldProgression")
	var reg_fog: int = int(wp_fog.current_region) if wp_fog != null else 1
	match reg_fog:
		2:
			env.fog_density = 0.0075
			env.fog_light_color = Color(0.12, 0.16, 0.22)
		3:
			env.fog_density = 0.0110
			env.fog_light_color = Color(0.22, 0.18, 0.12)
		4:
			env.fog_density = 0.0105
			env.fog_light_color = Color(0.10, 0.20, 0.22)
		_:
			env.fog_density = 0.0085
			env.fog_light_color = Color(0.16, 0.14, 0.14)

	var dnc = region.get_node_or_null("/root/DayNightCycle")
	if dnc != null and dnc.has_method("get_ambient_light_multiplier"):
		env.ambient_light_energy = clampf(float(dnc.get_ambient_light_multiplier()), 0.2, 1.2)

	we.environment = env
	if created_local and we.get_parent() == null:
		region.add_child(we)
	setup_weather_particles(region, reg_fog)
	return we

static func setup_weather_particles(region: Node3D, reg_id: int) -> void:
	var wp_p := CPUParticles3D.new()
	wp_p.name = "RegionWeatherParticles"
	wp_p.amount = 28
	wp_p.lifetime = 3.2
	wp_p.preprocess = 1.0
	wp_p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	wp_p.emission_box_extents = Vector3(24.0, 4.0, 24.0)
	wp_p.position = Vector3(0, 6.0, 0)
	wp_p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wp_p.visibility_range_end = 70.0
	var pmesh := BoxMesh.new()
	pmesh.size = Vector3(0.05, 0.45, 0.05) if reg_id == 4 else Vector3(0.08, 0.08, 0.08)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.emission_enabled = true
	match reg_id:
		2:
			pmat.albedo_color = Color(0.75, 0.85, 0.95)
			pmat.emission = Color(0.6, 0.75, 0.9)
			wp_p.gravity = Vector3(1.5, -1.2, 0.5)
		3:
			pmat.albedo_color = Color(0.65, 0.95, 0.25)
			pmat.emission = Color(0.55, 0.9, 0.2)
			wp_p.gravity = Vector3(0.4, 0.6, -0.4)
		4:
			pmat.albedo_color = Color(0.55, 0.85, 1.0)
			pmat.emission = Color(0.45, 0.75, 0.95)
			wp_p.gravity = Vector3(0.8, -14.0, 0.0)
		_:
			pmat.albedo_color = Palette.ACCENT
			pmat.emission = Palette.PRIMARY
			wp_p.gravity = Vector3(1.8, -0.6, 0.4)
	pmat.emission_energy_multiplier = 0.75
	pmesh.material = pmat
	wp_p.mesh = pmesh
	region.add_child(wp_p)

static func apply_weather_particles(region: Node, weather_id: String) -> bool:
	if region == null or not is_instance_valid(region):
		return false
	var wp_p := region.find_child("RegionWeatherParticles", true, false) as CPUParticles3D
	return apply_weather_to_particle_node(wp_p, weather_id)

static func apply_weather_to_particle_node(wp_p: CPUParticles3D, weather_id: String) -> bool:
	if wp_p == null or not is_instance_valid(wp_p):
		return false
	match weather_id:
		"DUST_STORM":
			wp_p.speed_scale = 2.6
			wp_p.gravity = Vector3(8.5, -1.2, 2.0)
			wp_p.scale_amount_min = 1.4
			wp_p.scale_amount_max = 2.2
		"HIGH_TIDE", "ACID_RAIN":
			wp_p.speed_scale = 2.4
			wp_p.gravity = Vector3(1.5, -18.0, 0.5)
			wp_p.scale_amount_min = 1.1
			wp_p.scale_amount_max = 1.8
		"RAD_FLARE", "SOLAR_FLARE":
			wp_p.speed_scale = 2.0
			wp_p.gravity = Vector3(0.6, 2.4, -0.6)
			wp_p.scale_amount_min = 1.3
			wp_p.scale_amount_max = 2.1
		"WIND_SHEAR":
			wp_p.speed_scale = 2.8
			wp_p.gravity = Vector3(9.5, -8.0, -1.8)
			wp_p.scale_amount_min = 1.2
			wp_p.scale_amount_max = 1.9
		_:
			wp_p.speed_scale = 1.0
			wp_p.scale_amount_min = 1.0
			wp_p.scale_amount_max = 1.0
	return true
