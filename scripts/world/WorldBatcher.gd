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
