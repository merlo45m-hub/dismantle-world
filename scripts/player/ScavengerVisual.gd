class_name ScavengerVisual
extends Node3D

const CharacterModelLoader = preload("res://scripts/core/CharacterModelLoader.gd")
const SCAVENGER_GLB_PATH := "res://assets/models/custom/scavenger_character.glb"

var left_leg: MeshInstance3D = null
var right_leg: MeshInstance3D = null
var torso: MeshInstance3D = null
var tool_head: MeshInstance3D = null
var rifle_mesh: MeshInstance3D = null
var drone_node: Node3D = null
var headlamp_light: OmniLight3D = null
var _custom_model_root: Node3D = null
var _anim_player: AnimationPlayer = null
var _hand_attach: BoneAttachment3D = null
var _rig_tool_mesh: MeshInstance3D = null
var _walk_phase: float = 0.0
var _last_step_phase: float = 0.0
var _drone_angle: float = 0.0
var _detail_normal_tex: NoiseTexture2D = null

func _get_detail_normal() -> NoiseTexture2D:
	if _detail_normal_tex != null:
		return _detail_normal_tex
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.08
	noise.fractal_octaves = 3
	var tex := NoiseTexture2D.new()
	tex.width = 128
	tex.height = 128
	tex.as_normal_map = true
	tex.bump_strength = 2.5
	tex.noise = noise
	_detail_normal_tex = tex
	return _detail_normal_tex

func _ready() -> void:
	var model_res := CharacterModelLoader.try_attach_glb(self, SCAVENGER_GLB_PATH)
	if model_res.get("loaded", false):
		_custom_model_root = model_res.get("root") as Node3D
		_anim_player = model_res.get("anim_player") as AnimationPlayer
		_setup_rig_attachments(model_res.get("skeleton") as Skeleton3D)
		CharacterModelLoader.play_anim(_anim_player, ["idle", "Idle"])
	else:
		_build_character()
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null:
		if not inv.tool_upgraded.is_connected(update_tool_visual):
			inv.tool_upgraded.connect(update_tool_visual)
		if not inv.rifle_unlocked.is_connected(update_rifle_visual):
			inv.rifle_unlocked.connect(update_rifle_visual)
		if not inv.perk_unlocked.is_connected(_on_perk_unlocked):
			inv.perk_unlocked.connect(_on_perk_unlocked)
		update_tool_visual(inv.equipped_tool_tier)
		update_rifle_visual()
		update_drone_visual()
	_setup_headlamp()
	var dnc = get_node_or_null("/root/DayNightCycle")
	if dnc != null and not dnc.phase_changed.is_connected(_on_headlamp_phase_changed):
		dnc.phase_changed.connect(_on_headlamp_phase_changed)
	var whm = get_node_or_null("/root/WorldHopManager")
	if whm != null and not whm.hop_completed.is_connected(_on_headlamp_hop_completed):
		whm.hop_completed.connect(_on_headlamp_hop_completed)
	refresh_headlamp()

func _exit_tree() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null:
		if inv.tool_upgraded.is_connected(update_tool_visual):
			inv.tool_upgraded.disconnect(update_tool_visual)
		if inv.rifle_unlocked.is_connected(update_rifle_visual):
			inv.rifle_unlocked.disconnect(update_rifle_visual)
		if inv.perk_unlocked.is_connected(_on_perk_unlocked):
			inv.perk_unlocked.disconnect(_on_perk_unlocked)
	var dnc = get_node_or_null("/root/DayNightCycle")
	if dnc != null and dnc.phase_changed.is_connected(_on_headlamp_phase_changed):
		dnc.phase_changed.disconnect(_on_headlamp_phase_changed)
	var whm = get_node_or_null("/root/WorldHopManager")
	if whm != null and whm.hop_completed.is_connected(_on_headlamp_hop_completed):
		whm.hop_completed.disconnect(_on_headlamp_hop_completed)

func _on_perk_unlocked(_pid: String) -> void:
	update_drone_visual()

func _setup_headlamp() -> void:
	if headlamp_light != null:
		return
	headlamp_light = OmniLight3D.new()
	headlamp_light.name = "HeadlampLight"
	headlamp_light.shadow_enabled = false
	headlamp_light.omni_range = 10.5
	headlamp_light.omni_attenuation = 1.6
	headlamp_light.light_color = Color(1.0, 0.93, 0.80, 1.0)
	headlamp_light.light_energy = 1.4
	headlamp_light.position = Vector3(0.0, 1.45, 0.45)
	headlamp_light.visible = false
	add_child(headlamp_light)

func _on_headlamp_phase_changed(_new_phase: String, _old_phase: String) -> void:
	refresh_headlamp()

func _on_headlamp_hop_completed(_region_id: int) -> void:
	refresh_headlamp()

func refresh_headlamp() -> void:
	if headlamp_light == null:
		return
	var dnc = get_node_or_null("/root/DayNightCycle")
	var wp = get_node_or_null("/root/WorldProgression")
	var phase: String = str(dnc.get_phase()) if (dnc != null and dnc.has_method("get_phase")) else "day"
	var in_chicago: bool = (wp != null and int(wp.current_region) == 4)
	if phase == "night":
		headlamp_light.visible = true
		headlamp_light.light_energy = 1.55
	elif phase == "dusk" or in_chicago:
		headlamp_light.visible = true
		headlamp_light.light_energy = 1.05
	else:
		headlamp_light.visible = false

func _process(delta: float) -> void:
	if drone_node != null and drone_node.visible:
		_drone_angle += delta * 2.8
		drone_node.position = Vector3(
			cos(_drone_angle) * 1.15,
			0.95 + sin(_drone_angle * 2.2) * 0.12,
			sin(_drone_angle) * 1.15
		)
		drone_node.rotation.y = -_drone_angle + PI * 0.5

func _mat(c: Color, rough: float = 0.65, metal: float = 0.1, emit: bool = false, emit_energy: float = 0.75) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	m.normal_enabled = true
	m.normal_texture = _get_detail_normal()
	m.normal_scale = 0.35
	m.rim_enabled = true
	m.rim = 0.22
	m.rim_tint = 0.4
	if emit:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = min(emit_energy, 1.0)
	return m

var _flash_hit_mat: StandardMaterial3D = null
var _magnet_mat: StandardMaterial3D = null
var _overcharge_mat: StandardMaterial3D = null

func flash_hit() -> void:
	if torso == null:
		return
	if _flash_hit_mat == null:
		_flash_hit_mat = _mat(Palette.DANGER, 0.3, 0.0, true, 0.8)
	torso.material_override = _flash_hit_mat
	torso.rotation_degrees.x = -14.0
	var t = create_tween()
	t.tween_property(torso, "rotation_degrees:x", 0.0, 0.16)
	t.tween_callback(func():
		if is_instance_valid(torso):
			torso.material_override = null
	)

func pulse_magnet() -> void:
	if torso == null:
		return
	if _magnet_mat == null:
		_magnet_mat = _mat(Palette.SECONDARY, 0.4, 0.2, true, 0.75)
	torso.material_override = _magnet_mat
	var t = create_tween()
	t.tween_interval(0.10)
	t.tween_callback(func():
		if is_instance_valid(torso):
			torso.material_override = null
	)

func set_overcharge_glow(active: bool) -> void:
	if tool_head == null:
		return
	if active and _overcharge_mat == null:
		_overcharge_mat = _mat(Palette.ACCENT, 0.2, 0.4, true, 0.85)
	tool_head.material_override = _overcharge_mat if active else null

func _build_character() -> void:
	var boot_mat = _mat(Palette.SURFACE, 0.85, 0.05)
	var jacket_mat = _mat(Palette.METAL_MID, 0.72, 0.05)
	var pack_mat = _mat(Palette.BORDER, 0.85, 0.05)
	var helmet_mat = _mat(Palette.SURFACE_RAISED, 0.45, 0.45)
	var visor_mat = _mat(Palette.ACCENT, 0.2, 0.1, true, 0.7)
	
	# Legs
	var leg_mesh = BoxMesh.new()
	leg_mesh.size = Vector3(0.24, 0.62, 0.26)
	leg_mesh.material = boot_mat
	
	left_leg = MeshInstance3D.new()
	left_leg.mesh = leg_mesh
	left_leg.position = Vector3(-0.18, -0.58, 0.0)
	add_child(left_leg)
	
	right_leg = MeshInstance3D.new()
	right_leg.mesh = leg_mesh
	right_leg.position = Vector3(0.18, -0.58, 0.0)
	add_child(right_leg)
	
	# Torso jacket
	torso = MeshInstance3D.new()
	var tmesh = BoxMesh.new()
	tmesh.size = Vector3(0.68, 0.72, 0.42)
	tmesh.material = jacket_mat
	torso.mesh = tmesh
	torso.position = Vector3(0.0, 0.02, 0.0)
	add_child(torso)
	
	# Backpack
	var pack = MeshInstance3D.new()
	var pmesh = BoxMesh.new()
	pmesh.size = Vector3(0.50, 0.56, 0.28)
	pmesh.material = pack_mat
	pack.mesh = pmesh
	pack.position = Vector3(0.0, 0.05, -0.32)
	torso.add_child(pack)

	# Backpack metallic frame trim
	var pack_trim = MeshInstance3D.new()
	var ptmesh = BoxMesh.new()
	ptmesh.size = Vector3(0.54, 0.14, 0.31)
	ptmesh.material = _mat(Palette.METAL_MID, 0.32, 0.75)
	pack_trim.mesh = ptmesh
	pack_trim.position = Vector3(0.0, 0.18, -0.32)
	torso.add_child(pack_trim)
	
	# Head + Helmet
	var head = MeshInstance3D.new()
	var hmesh = SphereMesh.new()
	hmesh.radius = 0.28
	hmesh.height = 0.52
	hmesh.material = helmet_mat
	head.mesh = hmesh
	head.position = Vector3(0.0, 0.58, 0.0)
	torso.add_child(head)
	
	# Glowing visor facing forward (+Z in local player orientation)
	var visor = MeshInstance3D.new()
	var vmesh = BoxMesh.new()
	vmesh.size = Vector3(0.42, 0.16, 0.12)
	vmesh.material = visor_mat
	visor.mesh = vmesh
	visor.position = Vector3(0.0, 0.02, 0.23)
	head.add_child(visor)
	
	# Scrap Rifle (visible once unlocked at Workbench)
	rifle_mesh = MeshInstance3D.new()
	rifle_mesh.name = "RifleMesh"
	var rmesh = BoxMesh.new()
	rmesh.size = Vector3(0.12, 0.16, 0.88)
	rmesh.material = _mat(Palette.INFO, 0.3, 0.65, true, 0.75)
	rifle_mesh.mesh = rmesh
	rifle_mesh.position = Vector3(-0.46, 0.05, 0.25)
	rifle_mesh.visible = false
	torso.add_child(rifle_mesh)

func update_rifle_visual() -> void:
	if rifle_mesh == null:
		return
	var inv = get_node_or_null("/root/InventoryManager")
	rifle_mesh.visible = (inv != null and inv.has_rifle)

func update_drone_visual() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	var has_drone = (inv != null and inv.has_perk("salvage_drone"))
	if has_drone:
		if drone_node == null:
			_build_drone_node()
		if drone_node != null:
			drone_node.visible = true
	else:
		if drone_node != null:
			drone_node.visible = false

func _build_drone_node() -> void:
	drone_node = Node3D.new()
	drone_node.name = "SalvageDroneNode"
	
	# Drone chassis
	var body_mi = MeshInstance3D.new()
	var bmesh = BoxMesh.new()
	bmesh.size = Vector3(0.22, 0.08, 0.22)
	bmesh.material = _mat(Palette.METAL_MID, 0.4, 0.4)
	body_mi.mesh = bmesh
	drone_node.add_child(body_mi)
	
	# Drone sensor eye
	var eye_mi = MeshInstance3D.new()
	var smesh = SphereMesh.new()
	smesh.radius = 0.06
	smesh.height = 0.12
	var emat = StandardMaterial3D.new()
	emat.albedo_color = Palette.SECONDARY
	emat.emission_enabled = true
	emat.emission = Palette.SECONDARY
	emat.emission_energy_multiplier = 0.95
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smesh.material = emat
	eye_mi.mesh = smesh
	eye_mi.position = Vector3(0, 0, 0.12)
	drone_node.add_child(eye_mi)

	# Drone thruster ring
	var ring_mi = MeshInstance3D.new()
	var rmesh = CylinderMesh.new()
	rmesh.top_radius = 0.16
	rmesh.bottom_radius = 0.14
	rmesh.height = 0.03
	rmesh.material = _mat(Palette.ACCENT, 0.28, 0.75, true, 0.45)
	ring_mi.mesh = rmesh
	ring_mi.position = Vector3(0, -0.04, 0)
	drone_node.add_child(ring_mi)
	
	add_child(drone_node)

func play_dodge_anim() -> void:
	scale = Vector3(0.86, 1.06, 1.22)
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(self, "scale", Vector3.ONE, 0.22)
	if _anim_player != null:
		CharacterModelLoader.play_anim(_anim_player, ["dodge", "roll", "Dodge", "Roll"])
	elif torso != null:
		torso.rotation_degrees.x = 28.0
		t.tween_property(torso, "rotation_degrees:x", 0.0, 0.22)

func animate_walk(speed_ratio: float, delta: float) -> void:
	if _anim_player != null:
		if speed_ratio > 0.08:
			CharacterModelLoader.play_anim(_anim_player, ["walk", "run", "Walk", "Run"])
			_walk_phase += delta * 12.0 * clamp(speed_ratio, 0.4, 1.5)
			if _walk_phase - _last_step_phase >= PI:
				_last_step_phase = _walk_phase
				var audio = get_node_or_null("/root/AudioManager")
				if audio != null:
					audio.play_cue("footstep")
		else:
			_last_step_phase = _walk_phase
			CharacterModelLoader.play_anim(_anim_player, ["idle", "Idle"])
		return
	if left_leg == null or right_leg == null:
		return
	if speed_ratio > 0.08:
		_walk_phase += delta * 12.0 * clamp(speed_ratio, 0.4, 1.5)
		var swing = sin(_walk_phase) * 28.0
		left_leg.rotation_degrees.x = swing
		right_leg.rotation_degrees.x = -swing
		if torso != null:
			torso.position.y = 0.02 + abs(sin(_walk_phase)) * 0.05
			torso.rotation_degrees.x = lerp(torso.rotation_degrees.x, clamp(speed_ratio, 0.0, 1.3) * 8.0, 10.0 * delta)
		if _walk_phase - _last_step_phase >= PI:
			_last_step_phase = _walk_phase
			var audio = get_node_or_null("/root/AudioManager")
			if audio != null:
				audio.play_cue("footstep")
	else:
		_last_step_phase = _walk_phase
		left_leg.rotation_degrees.x = lerp(left_leg.rotation_degrees.x, 0.0, 12.0 * delta)
		right_leg.rotation_degrees.x = lerp(right_leg.rotation_degrees.x, 0.0, 12.0 * delta)
		if torso != null:
			torso.position.y = lerp(torso.position.y, 0.02, 12.0 * delta)
			torso.rotation_degrees.x = lerp(torso.rotation_degrees.x, 0.0, 12.0 * delta)

func update_tool_visual(tier: int) -> void:
	var parent = get_parent()
	if parent == null:
		return
	var pivot = parent.get_node_or_null("ToolPivot")
	if pivot == null:
		return
	var tool_mesh = pivot.get_node_or_null("ToolMesh") as MeshInstance3D
	if tool_mesh == null:
		return
	tool_head = tool_mesh
	
	var c: Color = Palette.PRIMARY
	var emit = false
	var head_size = Vector3(0.14, 0.14, 1.15)
	match tier:
		1:
			c = Palette.BORDER
		2:
			c = Palette.METAL_MID
		3:
			c = Palette.TEXT_MUTED
			head_size = Vector3(0.32, 0.22, 1.25)
		4:
			c = Palette.INFO
			head_size = Vector3(0.24, 0.24, 1.30)
		5:
			c = Palette.PRIMARY
			emit = true
			head_size = Vector3(0.22, 0.22, 1.35)
		_:
			c = Palette.SECONDARY
			emit = true
			head_size = Vector3(0.20, 0.20, 1.55)
	
	var bm = BoxMesh.new()
	bm.size = head_size
	bm.material = _mat(c, 0.35, 0.65, emit, 0.8)
	tool_mesh.mesh = bm
	if _rig_tool_mesh != null:
		_rig_tool_mesh.mesh = bm


func _setup_rig_attachments(skel: Skeleton3D) -> void:
	if skel == null:
		return
	var bone_idx := skel.find_bone("Arm.R")
	if bone_idx < 0:
		return
	_hand_attach = BoneAttachment3D.new()
	_hand_attach.name = "RightHandAttachment"
	_hand_attach.bone_name = "Arm.R"
	skel.add_child(_hand_attach)

	_rig_tool_mesh = MeshInstance3D.new()
	_rig_tool_mesh.name = "RigToolMesh"
	_rig_tool_mesh.position = Vector3(0.0, 0.42, 0.25)
	_hand_attach.add_child(_rig_tool_mesh)

	if rifle_mesh == null:
		rifle_mesh = MeshInstance3D.new()
		rifle_mesh.name = "RifleMesh"
		var rmesh = BoxMesh.new()
		rmesh.size = Vector3(0.10, 0.14, 0.78)
		rmesh.material = _mat(Palette.INFO, 0.3, 0.65, true, 0.75)
		rifle_mesh.mesh = rmesh
		rifle_mesh.position = Vector3(0.08, 0.35, 0.30)
		rifle_mesh.visible = false
		_hand_attach.add_child(rifle_mesh)
