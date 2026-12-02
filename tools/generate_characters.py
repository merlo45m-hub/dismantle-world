"""
Blender 4.2 Headless Rigged Character Generator for Dismantle World.
Generates low-poly (<1200 tris) rigged .glb characters with Skeleton3D + AnimationPlayer
tracks (idle, walk, run, attack, dodge, death) into assets/models/custom/.

Usage:
    blender -b -P tools/generate_characters.py
"""

import math
import os
import sys


CHARACTER_PRESETS = {
    "scavenger_character": {
        "skin": (0.76, 0.58, 0.45, 1.0),
        "torso": (0.14, 0.42, 0.48, 1.0),
        "legs": (0.20, 0.22, 0.26, 1.0),
        "accent": (0.85, 0.52, 0.16, 1.0),
        "scale": (1.0, 1.0, 1.0),
        "torso_w": 0.44,
    },
    "zombie_generic": {
        "skin": (0.42, 0.52, 0.38, 1.0),
        "torso": (0.28, 0.30, 0.24, 1.0),
        "legs": (0.18, 0.18, 0.16, 1.0),
        "accent": (0.45, 0.16, 0.14, 1.0),
        "scale": (1.0, 1.0, 1.0),
        "torso_w": 0.42,
    },
    "zombie_runner": {
        "skin": (0.48, 0.40, 0.36, 1.0),
        "torso": (0.45, 0.14, 0.14, 1.0),
        "legs": (0.16, 0.14, 0.16, 1.0),
        "accent": (0.82, 0.20, 0.18, 1.0),
        "scale": (0.92, 0.92, 1.04),
        "torso_w": 0.38,
    },
    "zombie_tank": {
        "skin": (0.34, 0.40, 0.32, 1.0),
        "torso": (0.22, 0.24, 0.28, 1.0),
        "legs": (0.16, 0.17, 0.20, 1.0),
        "accent": (0.55, 0.32, 0.12, 1.0),
        "scale": (1.35, 1.25, 1.18),
        "torso_w": 0.60,
    },
    "zombie_shambler": {
        "skin": (0.40, 0.48, 0.35, 1.0),
        "torso": (0.24, 0.25, 0.22, 1.0),
        "legs": (0.15, 0.15, 0.14, 1.0),
        "accent": (0.38, 0.22, 0.16, 1.0),
        "scale": (1.02, 1.02, 0.96),
        "torso_w": 0.44,
    },
    "zombie_bloater": {
        "skin": (0.46, 0.58, 0.30, 1.0),
        "torso": (0.34, 0.44, 0.22, 1.0),
        "legs": (0.18, 0.20, 0.16, 1.0),
        "accent": (0.78, 0.85, 0.20, 1.0),
        "scale": (1.30, 1.32, 1.02),
        "torso_w": 0.64,
    },
    "zombie_screamer": {
        "skin": (0.56, 0.48, 0.48, 1.0),
        "torso": (0.32, 0.16, 0.30, 1.0),
        "legs": (0.16, 0.14, 0.18, 1.0),
        "accent": (0.90, 0.28, 0.62, 1.0),
        "scale": (0.88, 0.88, 1.08),
        "torso_w": 0.36,
    },
    "zombie_stalker": {
        "skin": (0.28, 0.30, 0.34, 1.0),
        "torso": (0.12, 0.13, 0.16, 1.0),
        "legs": (0.10, 0.10, 0.12, 1.0),
        "accent": (0.25, 0.72, 0.82, 1.0),
        "scale": (0.90, 0.90, 1.02),
        "torso_w": 0.36,
    },
    "zombie_spitter": {
        "skin": (0.36, 0.56, 0.34, 1.0),
        "torso": (0.20, 0.36, 0.22, 1.0),
        "legs": (0.14, 0.18, 0.14, 1.0),
        "accent": (0.35, 0.95, 0.25, 1.0),
        "scale": (0.96, 0.96, 1.0),
        "torso_w": 0.40,
    },
    "zombie_charger": {
        "skin": (0.48, 0.32, 0.28, 1.0),
        "torso": (0.36, 0.18, 0.16, 1.0),
        "legs": (0.18, 0.14, 0.14, 1.0),
        "accent": (0.88, 0.38, 0.14, 1.0),
        "scale": (1.22, 1.18, 1.10),
        "torso_w": 0.54,
    },
    "zombie_hulk": {
        "skin": (0.30, 0.38, 0.28, 1.0),
        "torso": (0.20, 0.26, 0.22, 1.0),
        "legs": (0.14, 0.16, 0.15, 1.0),
        "accent": (0.75, 0.18, 0.18, 1.0),
        "scale": (1.48, 1.40, 1.28),
        "torso_w": 0.68,
    },
}


def _make_mat(name: str, rgba: tuple, roughness: float = 0.72):
    import bpy

    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf is not None:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Roughness"].default_value = roughness
    return mat


def _add_box_part(name: str, size: tuple, loc: tuple, mat, bone_name: str, parts: list):
    import bpy

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = (size[0], size[1], size[2])
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(mat)
    vg = obj.vertex_groups.new(name=bone_name)
    vg.add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")
    parts.append(obj)
    return obj


def _build_armature(name: str):
    import bpy

    arm_data = bpy.data.armatures.new(name + "_Armature")
    arm_obj = bpy.data.objects.new(name + "_Rig", arm_data)
    bpy.context.scene.collection.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="EDIT")

    bones_spec = {
        "Hips": ((0.0, 0.0, 0.85), (0.0, 0.0, 0.98), None),
        "Spine": ((0.0, 0.0, 0.98), (0.0, 0.0, 1.44), "Hips"),
        "Head": ((0.0, 0.0, 1.46), (0.0, 0.0, 1.76), "Spine"),
        "Arm.L": ((-0.32, 0.0, 1.38), (-0.36, 0.0, 0.88), "Spine"),
        "Arm.R": ((0.32, 0.0, 1.38), (0.36, 0.0, 0.88), "Spine"),
        "Leg.L": ((-0.13, 0.0, 0.84), (-0.13, 0.0, 0.04), "Hips"),
        "Leg.R": ((0.13, 0.0, 0.84), (0.13, 0.0, 0.04), "Hips"),
    }

    ebones = arm_data.edit_bones
    created = {}
    for bname, (head, tail, parent_name) in bones_spec.items():
        eb = ebones.new(bname)
        eb.head = head
        eb.tail = tail
        created[bname] = eb
    for bname, (_, _, parent_name) in bones_spec.items():
        if parent_name and parent_name in created:
            created[bname].parent = created[parent_name]

    bpy.ops.object.mode_set(mode="OBJECT")
    return arm_obj


def _key_pose(arm_obj, frame: int, rot_map: dict, loc_map: dict = None):
    loc_map = loc_map or {}
    for bname, euler_deg in rot_map.items():
        pb = arm_obj.pose.bones.get(bname)
        if pb is None:
            continue
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = tuple(math.radians(a) for a in euler_deg)
        pb.keyframe_insert(data_path="rotation_euler", frame=frame)
    for bname, loc in loc_map.items():
        pb = arm_obj.pose.bones.get(bname)
        if pb is None:
            continue
        pb.location = loc
        pb.keyframe_insert(data_path="location", frame=frame)


def _create_actions(arm_obj):
    import bpy

    if arm_obj.animation_data is None:
        arm_obj.animation_data_create()

    clips = {
        "idle": [
            (1, {"Spine": (0, 0, 0), "Arm.L": (4, 0, 4), "Arm.R": (-4, 0, -4)}, {"Hips": (0, 0, 0)}),
            (15, {"Spine": (3, 0, 0), "Arm.L": (6, 0, 5), "Arm.R": (-2, 0, -5)}, {"Hips": (0, 0, 0.02)}),
            (30, {"Spine": (0, 0, 0), "Arm.L": (4, 0, 4), "Arm.R": (-4, 0, -4)}, {"Hips": (0, 0, 0)}),
        ],
        "walk": [
            (1, {"Leg.L": (24, 0, 0), "Leg.R": (-24, 0, 0), "Arm.L": (-20, 0, 0), "Arm.R": (20, 0, 0), "Spine": (6, 0, 0)}, {}),
            (12, {"Leg.L": (-24, 0, 0), "Leg.R": (24, 0, 0), "Arm.L": (20, 0, 0), "Arm.R": (-20, 0, 0), "Spine": (6, 0, 0)}, {}),
            (24, {"Leg.L": (24, 0, 0), "Leg.R": (-24, 0, 0), "Arm.L": (-20, 0, 0), "Arm.R": (20, 0, 0), "Spine": (6, 0, 0)}, {}),
        ],
        "run": [
            (1, {"Leg.L": (38, 0, 0), "Leg.R": (-38, 0, 0), "Arm.L": (-34, 0, 0), "Arm.R": (34, 0, 0), "Spine": (14, 0, 0)}, {}),
            (8, {"Leg.L": (-38, 0, 0), "Leg.R": (38, 0, 0), "Arm.L": (34, 0, 0), "Arm.R": (-34, 0, 0), "Spine": (14, 0, 0)}, {}),
            (16, {"Leg.L": (38, 0, 0), "Leg.R": (-38, 0, 0), "Arm.L": (-34, 0, 0), "Arm.R": (34, 0, 0), "Spine": (14, 0, 0)}, {}),
        ],
        "attack": [
            (1, {"Arm.R": (-45, 0, 0), "Spine": (-10, 0, -10)}, {}),
            (8, {"Arm.R": (65, 0, 0), "Spine": (18, 0, 12)}, {}),
            (16, {"Arm.R": (0, 0, 0), "Spine": (0, 0, 0)}, {}),
        ],
        "dodge": [
            (1, {"Spine": (24, 0, 0)}, {"Hips": (0, 0, 0)}),
            (7, {"Spine": (42, 0, 0)}, {"Hips": (0, 0, -0.25)}),
            (14, {"Spine": (0, 0, 0)}, {"Hips": (0, 0, 0)}),
        ],
        "death": [
            (1, {"Hips": (0, 0, 0), "Spine": (0, 0, 0)}, {"Hips": (0, 0, 0)}),
            (20, {"Hips": (-85, 0, 0), "Spine": (-12, 0, 0)}, {"Hips": (0, 0, -0.65)}),
        ],
    }

    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="POSE")

    for clip_name, frames in clips.items():
        action = bpy.data.actions.new(name=clip_name)
        arm_obj.animation_data.action = action
        for pb in arm_obj.pose.bones:
            pb.rotation_euler = (0.0, 0.0, 0.0)
            pb.location = (0.0, 0.0, 0.0)
        for frame_idx, rot_map, loc_map in frames:
            _key_pose(arm_obj, frame_idx, rot_map, loc_map)
        track = arm_obj.animation_data.nla_tracks.new()
        track.name = clip_name
        strip = track.strips.new(clip_name, 1, action)
        strip.name = clip_name

    arm_obj.animation_data.action = None
    bpy.ops.object.mode_set(mode="OBJECT")


def build_character(char_id: str, preset: dict, out_dir: str) -> str:
    import bpy

    bpy.ops.wm.read_factory_settings(use_empty=True)

    mat_skin = _make_mat(char_id + "_skin", preset["skin"], 0.65)
    mat_torso = _make_mat(char_id + "_torso", preset["torso"], 0.78)
    mat_legs = _make_mat(char_id + "_legs", preset["legs"], 0.82)
    mat_accent = _make_mat(char_id + "_accent", preset["accent"], 0.50)

    tw = preset["torso_w"]
    parts = []
    _add_box_part("Pelvis", (tw * 0.88, 0.24, 0.20), (0.0, 0.0, 0.88), mat_legs, "Hips", parts)
    _add_box_part("Torso", (tw, 0.26, 0.48), (0.0, 0.0, 1.21), mat_torso, "Spine", parts)
    _add_box_part("ChestRig", (tw * 0.82, 0.30, 0.20), (0.0, -0.02, 1.24), mat_accent, "Spine", parts)
    _add_box_part("Head", (0.26, 0.26, 0.28), (0.0, 0.0, 1.61), mat_skin, "Head", parts)
    _add_box_part("Visor", (0.28, 0.10, 0.08), (0.0, -0.12, 1.65), mat_accent, "Head", parts)

    arm_x = tw * 0.5 + 0.09
    _add_box_part("ArmL", (0.14, 0.14, 0.50), (-arm_x, 0.0, 1.15), mat_torso, "Arm.L", parts)
    _add_box_part("ArmR", (0.14, 0.14, 0.50), (arm_x, 0.0, 1.15), mat_torso, "Arm.R", parts)
    _add_box_part("LegL", (0.17, 0.18, 0.78), (-0.13, 0.0, 0.43), mat_legs, "Leg.L", parts)
    _add_box_part("LegR", (0.17, 0.18, 0.78), (0.13, 0.0, 0.43), mat_legs, "Leg.R", parts)

    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    mesh_obj = bpy.context.active_object
    mesh_obj.name = char_id + "_Mesh"
    mesh_obj.scale = preset["scale"]
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)

    arm_obj = _build_armature(char_id)
    arm_obj.scale = preset["scale"]
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)

    mesh_obj.parent = arm_obj
    mod = mesh_obj.modifiers.new(name="Armature", type="ARMATURE")
    mod.object = arm_obj

    _create_actions(arm_obj)

    out_path = os.path.join(out_dir, f"{char_id}.glb")
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        use_selection=True,
        export_animations=True,
        export_nla_strips=True,
        export_yup=True,
    )
    tri_count = sum(max(0, len(p.vertices) - 2) for p in mesh_obj.data.polygons)
    print(f"CHAR_EXPORT: {char_id}.glb tris={tri_count} path={out_path}")
    return out_path


def main():
    repo_root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    out_dir = os.path.join(repo_root, "assets", "models", "custom")
    os.makedirs(out_dir, exist_ok=True)
    for char_id, preset in CHARACTER_PRESETS.items():
        build_character(char_id, preset, out_dir)


if __name__ == "__main__":
    main()
