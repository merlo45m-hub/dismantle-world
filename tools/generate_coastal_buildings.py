"""
generate_coastal_buildings.py
Santa Monica beach houses and pier Ferris wheel, built from the colour and shape
notes in assets/reference/santa_monica/. Output goes to assets/models/custom/.
Front of each house faces Blender +Y (glTF -Z).

Usage:
    blender -b -P tools/generate_coastal_buildings.py
"""

import math
import os
import sys

try:
    import bpy
    import bmesh
except ImportError:
    print("Error: run inside Blender: blender -b -P tools/generate_coastal_buildings.py")
    sys.exit(1)

TRI_BUDGET = 1200

PURPLE = (0.38, 0.28, 0.62)
PINK = (0.86, 0.34, 0.60)
YELLOW = (0.92, 0.76, 0.30)
CHARCOAL = (0.18, 0.18, 0.21)
ROOF = (0.40, 0.42, 0.46)
WINDOW = (0.98, 0.82, 0.38)
WHITE = (0.92, 0.92, 0.92)
TEAL = (0.10, 0.66, 0.70)


def get_mat(name, color, rough=0.7, metal=0.0, emit=0.0):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emit > 0.0:
        bsdf.inputs["Emission Color"].default_value = (*color, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit
    return mat


class Builder:
    def __init__(self, name):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.name = name
        self.bm = bmesh.new()
        self.mats = []

    def mat_index(self, mat):
        if mat not in self.mats:
            self.mats.append(mat)
        return self.mats.index(mat)

    def box(self, center, size, mat, rot_y=0.0):
        idx = self.mat_index(mat)
        res = bmesh.ops.create_cube(self.bm, size=1.0)
        cr, sr = math.cos(rot_y), math.sin(rot_y)
        for v in res["verts"]:
            x, y, z = v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]
            v.co.x = x * cr + z * sr + center[0]
            v.co.y = y + center[1]
            v.co.z = -x * sr + z * cr + center[2]
        for f in {f for v in res["verts"] for f in v.link_faces}:
            f.material_index = idx

    def gable_roof(self, center, size, height, mat):
        """Triangular prism, ridge along X."""
        idx = self.mat_index(mat)
        cx, cy, cz = center
        w, d = size[0] / 2.0, size[1] / 2.0
        a = [self.bm.verts.new(p) for p in [
            (cx - w, cy - d, cz), (cx + w, cy - d, cz),
            (cx + w, cy + d, cz), (cx - w, cy + d, cz),
            (cx - w, cy, cz + height), (cx + w, cy, cz + height)]]
        faces = [
            [a[0], a[1], a[2], a[3]][::-1],
            [a[0], a[1], a[5], a[4]],
            [a[2], a[3], a[4], a[5]],
            [a[0], a[4], a[3]][::-1],
            [a[1], a[2], a[5]],
        ]
        for fv in faces:
            self.bm.faces.new(fv).material_index = idx

    def finish(self, out_path):
        bmesh.ops.remove_doubles(self.bm, verts=self.bm.verts, dist=0.0005)
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        mesh = bpy.data.meshes.new(self.name + "Mesh")
        self.bm.to_mesh(mesh)
        self.bm.free()
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        for m in self.mats:
            obj.data.materials.append(m)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        print(f"[{self.name}] {len(obj.data.vertices)} verts, {tris} triangles")
        if tris > TRI_BUDGET:
            print(f"ERROR: {self.name} exceeds {TRI_BUDGET} triangle budget")
            sys.exit(2)
        os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
        bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB",
                                  export_apply=True, export_normals=True,
                                  export_materials="EXPORT")


def build_house(out_path, name, wall_color, trim_color, floors, door_color):
    b = Builder(name)
    wall = get_mat(name + "Wall", wall_color)
    trim = get_mat(name + "Trim", trim_color, 0.5)
    roof = get_mat("HouseRoof", ROOF, 0.8)
    glass = get_mat("HouseWindow", WINDOW, 0.3, emit=1.2)
    door = get_mat(name + "Door", door_color, 0.6)

    w, d, fh = 3.2, 3.6, 2.0
    for i in range(floors):
        shrink = 1.0 - 0.1 * i
        b.box((0, 0, fh * i + fh / 2), (w * shrink, d * shrink, fh), wall if i % 2 == 0 else trim)
    top = fh * floors
    b.box((0, 0, top + 0.1), (w * 1.1, d * 1.1, 0.2), trim)
    b.gable_roof((0, 0, top + 0.2), (w * 1.1, d * 1.1), 1.1, roof)

    front = d / 2.0 + 0.02
    b.box((0, front, 0.8), (1.8, 0.06, 1.6), door)
    for i in range(1, floors):
        z = fh * i + 1.0
        b.box((-0.8, front * (1.0 - 0.1 * i), z), (0.7, 0.06, 0.8), glass)
        b.box((0.8, front * (1.0 - 0.1 * i), z), (0.7, 0.06, 0.8), glass)
    b.box((1.2, front, 1.5), (0.5, 0.06, 0.6), glass)
    b.finish(out_path)


def build_ferris_wheel(out_path):
    b = Builder("FerrisWheel")
    frame = get_mat("WheelFrame", WHITE, 0.5, 0.3)
    rim = get_mat("WheelRim", TEAL, 0.4, 0.2, emit=0.6)
    cabin_mats = [get_mat("Cabin%d" % i, c, 0.5, emit=0.5)
                  for i, c in enumerate([PINK, YELLOW, PURPLE, TEAL])]

    radius, hub_z = 4.0, 5.0
    spokes = 8
    # A-frame legs
    for sx in (-1, 1):
        b.box((sx * 1.2, 0, hub_z / 2), (0.25, 0.25, hub_z + 0.4), frame)
    b.box((0, 0, hub_z), (0.6, 0.6, 0.6), frame)
    # Rim segments and spokes
    seg_len = 2.0 * radius * math.sin(math.pi / spokes)
    for i in range(spokes):
        ang = i * 2.0 * math.pi / spokes
        mid = ang + math.pi / spokes
        cx = radius * math.cos(mid)
        cz = hub_z + radius * math.sin(mid)
        b.box((cx, 0, cz), (seg_len * 0.98, 0.12, 0.12), rim, -(mid + math.pi / 2.0))
        sx = radius * 0.5 * math.cos(ang)
        sz = hub_z + radius * 0.5 * math.sin(ang)
        b.box((sx, 0, sz), (radius, 0.08, 0.08), frame, -ang)
        gx = radius * math.cos(ang)
        gz = hub_z + radius * math.sin(ang) - 0.45
        b.box((gx, 0, gz), (0.7, 0.5, 0.6), cabin_mats[i % 4])
    b.finish(out_path)


if __name__ == "__main__":
    base = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    out = os.path.join(base, "assets", "models", "custom")
    build_house(os.path.join(out, "beach_house_pink.glb"), "BeachHousePink", PINK, PURPLE, 3, PINK)
    build_house(os.path.join(out, "beach_house_yellow.glb"), "BeachHouseYellow", YELLOW, WHITE, 2, ROOF)
    build_house(os.path.join(out, "beach_house_dark.glb"), "BeachHouseDark", CHARCOAL, ROOF, 3, CHARCOAL)
    build_ferris_wheel(os.path.join(out, "ferris_wheel.glb"))
    print("=== BUILDINGS EXPORTED ===")
