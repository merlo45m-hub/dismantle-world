class_name WorldCoastalProps
extends RefCounted

static func _try_mount_glb(holder: Node3D, glb_path: String, scale_vec: Vector3 = Vector3.ONE) -> bool:
	if not ResourceLoader.exists(glb_path):
		return false
	var packed := load(glb_path) as PackedScene
	if packed == null:
		return false
	var inst := packed.instantiate() as Node3D
	if inst == null:
		return false
	inst.scale = scale_vec
	holder.add_child(inst)
	return true

static func add_surfboard(parent: Node3D, obj_id: int, pos: Vector3, rot_y_deg: float = 0.0, board_col: Color = Palette.PRIMARY) -> BreakableObject:
	var b := BreakableObject.new()
	b.name = "Breakable_%d" % obj_id
	b.object_id = obj_id
	b.hardness_tier = HardnessData.Tier.FRAGILE
	b.max_health = 35.0
	b.drop_item_id = "scrap_resin"
	b.drop_amount_min = 1
	b.drop_amount_max = 2
	b.bonus_drop_item_id = "scrap_plastic"
	b.bonus_drop_amount = 2
	b.position = pos

	var col := CollisionShape3D.new()
	var box_s := BoxShape3D.new()
	box_s.size = Vector3(0.6, 1.9, 0.4)
	col.shape = box_s
	col.position = Vector3(0, 0.95, 0)
	b.add_child(col)

	var holder := Node3D.new()
	holder.name = "Model"
	holder.rotation_degrees.y = rot_y_deg
	holder.rotation_degrees.z = 12.0

	if not _try_mount_glb(holder, "res://assets/models/custom/breakable_surfboard.glb", Vector3.ONE):
		var board := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.38, 1.9, 0.07)
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = board_col
		bmat.roughness = 0.35
		box.material = bmat
		board.mesh = box
		board.position = Vector3(0, 0.95, 0)
		holder.add_child(board)

		var stripe := MeshInstance3D.new()
		var sbox := BoxMesh.new()
		sbox.size = Vector3(0.08, 1.92, 0.08)
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Palette.SECONDARY
		sbox.material = smat
		stripe.mesh = sbox
		stripe.position = Vector3(0, 0.95, 0)
		holder.add_child(stripe)

	b.add_child(holder)
	b.mesh_path = NodePath("Model")
	parent.add_child(b)
	return b

static func add_beach_umbrella(parent: Node3D, obj_id: int, pos: Vector3, rot_y_deg: float = 0.0, canopy_col: Color = Palette.ACCENT) -> BreakableObject:
	var b := BreakableObject.new()
	b.name = "Breakable_%d" % obj_id
	b.object_id = obj_id
	b.hardness_tier = HardnessData.Tier.FRAGILE
	b.max_health = 45.0
	b.drop_item_id = "scrap_cloth"
	b.drop_amount_min = 2
	b.drop_amount_max = 3
	b.bonus_drop_item_id = "scrap_metal"
	b.bonus_drop_amount = 1
	b.position = pos

	var col := CollisionShape3D.new()
	var box_s := BoxShape3D.new()
	box_s.size = Vector3(1.6, 2.4, 1.6)
	col.shape = box_s
	col.position = Vector3(0, 1.2, 0)
	b.add_child(col)

	var holder := Node3D.new()
	holder.name = "Model"
	holder.rotation_degrees.y = rot_y_deg

	if not _try_mount_glb(holder, "res://assets/models/custom/breakable_beach_umbrella.glb", Vector3.ONE):
		var pole := MeshInstance3D.new()
		var pole_mesh := CylinderMesh.new()
		pole_mesh.top_radius = 0.03
		pole_mesh.bottom_radius = 0.03
		pole_mesh.height = 2.4
		var pole_mat := StandardMaterial3D.new()
		pole_mat.albedo_color = Palette.METAL_MID
		pole_mat.metallic = 0.65
		pole_mesh.material = pole_mat
		pole.mesh = pole_mesh
		pole.position = Vector3(0, 1.2, 0)
		holder.add_child(pole)

		var canopy := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.04
		cone.bottom_radius = 1.6
		cone.height = 0.65
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = canopy_col
		cmat.roughness = 0.8
		cone.material = cmat
		canopy.mesh = cone
		canopy.position = Vector3(0, 2.3, 0)
		canopy.rotation_degrees.z = 8.0
		holder.add_child(canopy)

	b.add_child(holder)
	b.mesh_path = NodePath("Model")
	parent.add_child(b)
	return b

static func add_pier_piling(parent: Node3D, obj_id: int, pos: Vector3, height: float = 3.8) -> BreakableObject:
	var b := BreakableObject.new()
	b.name = "Breakable_%d" % obj_id
	b.object_id = obj_id
	b.hardness_tier = HardnessData.Tier.HEAVY_WOOD
	b.max_health = 140.0
	b.drop_item_id = "scrap_wood"
	b.drop_amount_min = 3
	b.drop_amount_max = 5
	b.bonus_drop_item_id = "industrial_nails"
	b.bonus_drop_amount = 2
	b.position = pos

	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.32
	cyl.height = height
	col.shape = cyl
	col.position = Vector3(0, height * 0.5, 0)
	b.add_child(col)

	var holder := Node3D.new()
	holder.name = "Model"

	if not _try_mount_glb(holder, "res://assets/models/custom/breakable_pier_piling.glb", Vector3(1.0, height / 3.8, 1.0)):
		var mi := MeshInstance3D.new()
		var cmesh := CylinderMesh.new()
		cmesh.top_radius = 0.22
		cmesh.bottom_radius = 0.26
		cmesh.height = height
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Palette.BORDER
		mat.roughness = 0.85
		cmesh.material = mat
		mi.mesh = cmesh
		mi.position = Vector3(0, height * 0.5, 0)
		holder.add_child(mi)

		var collar := MeshInstance3D.new()
		var collar_mesh := CylinderMesh.new()
		collar_mesh.top_radius = 0.28
		collar_mesh.bottom_radius = 0.28
		collar_mesh.height = 0.22
		var collar_mat := StandardMaterial3D.new()
		collar_mat.albedo_color = Palette.METAL_MID
		collar_mat.metallic = 0.75
		collar_mesh.material = collar_mat
		collar.mesh = collar_mesh
		collar.position = Vector3(0, height * 0.75, 0)
		holder.add_child(collar)

	b.add_child(holder)
	b.mesh_path = NodePath("Model")
	parent.add_child(b)
	return b
