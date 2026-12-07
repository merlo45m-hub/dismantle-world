class_name WorldBatcher
extends RefCounted

static func spawn_box_multimesh(
	parent: Node3D,
	box_size: Vector3,
	mat: Material,
	positions: Array[Vector3],
	vis_end: float = 120.0
) -> MultiMeshInstance3D:
	if parent == null or positions.is_empty():
		return null
	var b_mesh := BoxMesh.new()
	b_mesh.size = box_size
	if mat != null:
		b_mesh.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = b_mesh
	mm.instance_count = positions.size()
	for i in range(positions.size()):
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, positions[i]))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = vis_end
	parent.add_child(mmi)
	return mmi

static func spawn_sphere_multimesh(
	parent: Node3D,
	radius: float,
	color: Color,
	positions: Array[Vector3],
	vis_end: float = 110.0,
	node_name: String = "BatchedFoliage"
) -> MultiMeshInstance3D:
	if parent == null or positions.is_empty():
		return null
	var s_mesh := SphereMesh.new()
	s_mesh.radius = radius
	s_mesh.height = radius * 1.65
	s_mesh.radial_segments = 10
	s_mesh.rings = 6
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	s_mesh.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = s_mesh
	mm.instance_count = positions.size()
	for i in range(positions.size()):
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, positions[i]))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = vis_end
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	parent.add_child(mmi)
	return mmi

static func spawn_cylinder_multimesh(
	parent: Node3D,
	top_r: float,
	bot_r: float,
	height: float,
	mat: Material,
	positions: Array[Vector3],
	vis_end: float = 110.0,
	node_name: String = "BatchedCylinders"
) -> MultiMeshInstance3D:
	if parent == null or positions.is_empty():
		return null
	var c_mesh := CylinderMesh.new()
	c_mesh.top_radius = top_r
	c_mesh.bottom_radius = bot_r
	c_mesh.height = height
	c_mesh.radial_segments = 10
	if mat != null:
		c_mesh.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = c_mesh
	mm.instance_count = positions.size()
	for i in range(positions.size()):
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, positions[i]))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = vis_end
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	parent.add_child(mmi)
	return mmi

static func apply_distance_lod(region_root: Node, prop_vis_end: float = 95.0, skyline_vis_end: float = 160.0) -> int:
	if region_root == null:
		return 0
	var tuned: int = 0
	for child in region_root.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var aabb := mi.mesh.get_aabb()
		var sc: Vector3 = mi.global_transform.basis.get_scale() if mi.is_inside_tree() else mi.scale
		var world_sz := Vector3(absf(aabb.size.x * sc.x), absf(aabb.size.y * sc.y), absf(aabb.size.z * sc.z))
		var max_dim := maxf(world_sz.x, maxf(world_sz.y, world_sz.z))
		if max_dim >= 30.0:
			continue
		var target_vis := skyline_vis_end if max_dim >= 12.0 else prop_vis_end
		if mi.visibility_range_end <= 0.0 or mi.visibility_range_end > target_vis:
			mi.visibility_range_end = target_vis
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			tuned += 1
	return tuned
