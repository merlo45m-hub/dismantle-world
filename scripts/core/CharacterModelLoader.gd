extends RefCounted
## Optional .glb character model loader for MPFB2 / Skeleton3D assets with procedural fallback.


static func try_attach_glb(parent: Node3D, glb_path: String) -> Dictionary:
	if parent == null or glb_path.is_empty() or not ResourceLoader.exists(glb_path):
		return {"loaded": false}
	var res: Resource = ResourceLoader.load(glb_path)
	if not (res is PackedScene):
		return {"loaded": false}
	var instance: Node = (res as PackedScene).instantiate()
	if instance == null:
		return {"loaded": false}
	parent.add_child(instance)
	var anim_player: AnimationPlayer = _find_node_by_type(instance, AnimationPlayer) as AnimationPlayer
	var skeleton: Skeleton3D = _find_node_by_type(instance, Skeleton3D) as Skeleton3D
	return {
		"loaded": true,
		"root": instance,
		"anim_player": anim_player,
		"skeleton": skeleton,
	}


static func play_anim(anim_player: AnimationPlayer, anim_names: Array[String]) -> void:
	if anim_player == null or anim_names.is_empty():
		return
	for candidate in anim_names:
		if anim_player.has_animation(candidate):
			if anim_player.current_animation != candidate:
				anim_player.play(candidate)
			return
	var available: PackedStringArray = anim_player.get_animation_list()
	for candidate in anim_names:
		var target := candidate.to_lower()
		for anim_name in available:
			if anim_name.to_lower().contains(target):
				if anim_player.current_animation != anim_name:
					anim_player.play(anim_name)
				return


static func _find_node_by_type(root: Node, target_type: Variant) -> Node:
	if is_instance_of(root, target_type):
		return root
	for child in root.get_children():
		var found := _find_node_by_type(child, target_type)
		if found != null:
			return found
	return null
