"""
coastal_common.py
Shared helpers for the Blender generators that build assets/models/custom/*.glb.

Colours come from assets/reference/santa_monica/palette.json, which
tools/extract_reference_palette.py samples from the reference photos.
"""

import json
import math
import os
import sys

import bpy
import bmesh

TRI_BUDGET = 1200
BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CUSTOM_DIR = os.path.join(BASE_DIR, "assets", "models", "custom")
PALETTE_PATH = os.path.join(BASE_DIR, "assets", "reference", "santa_monica", "palette.json")

WHITE = (0.93, 0.92, 0.88)


def _to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def load_palette():
    with open(PALETTE_PATH, "r", encoding="utf-8") as fh:
        return json.load(fh)


def make_mat(name, srgb, rough=0.7, metal=0.0, emit=0.0):
    """Create a Principled material from an sRGB tuple (as sampled from photos)."""
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    lin = tuple(_to_linear(c) for c in srgb[:3])
    bsdf.inputs["Base Color"].default_value = (*lin, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emit > 0.0:
        bsdf.inputs["Emission Color"].default_value = (*lin, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit
    return mat


class Builder:
    def __init__(self, name):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.name = name
        self.bm = bmesh.new()
        self.mats = []

    def _idx(self, mat):
        if mat not in self.mats:
            self.mats.append(mat)
        return self.mats.index(mat)

    def box(self, center, size, mat, rot_y=0.0):
        """Axis box, optionally rotated about Y (Blender), centred at `center`."""
        idx = self._idx(mat)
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
        """Triangular prism with the ridge along X."""
        idx = self._idx(mat)
        cx, cy, cz = center
        w, d = size[0] / 2.0, size[1] / 2.0
        a = [self.bm.verts.new(p) for p in [
            (cx - w, cy - d, cz), (cx + w, cy - d, cz),
            (cx + w, cy + d, cz), (cx - w, cy + d, cz),
            (cx - w, cy, cz + height), (cx + w, cy, cz + height)]]
        for fv in ([a[3], a[2], a[1], a[0]], [a[0], a[1], a[5], a[4]],
                   [a[2], a[3], a[4], a[5]], [a[3], a[4], a[0]], [a[1], a[2], a[5]]):
            self.bm.faces.new(fv).material_index = idx

    def tube(self, rings, sides, mat, cap=True):
        """Lofted tube through rings of (x, y, z, radius) lying in horizontal planes."""
        idx = self._idx(mat)
        prev = None
        for x, y, z, r in rings:
            ring = [self.bm.verts.new((x + r * math.cos(i * 2 * math.pi / sides),
                                       y + r * math.sin(i * 2 * math.pi / sides), z))
                    for i in range(sides)]
            if prev is None:
                if cap:
                    self.bm.faces.new(ring[::-1]).material_index = idx
            else:
                for i in range(sides):
                    j = (i + 1) % sides
                    self.bm.faces.new([prev[i], prev[j], ring[j], ring[i]]).material_index = idx
            prev = ring
        if cap and prev:
            self.bm.faces.new(prev).material_index = idx

    def quad_strip(self, pairs, mat):
        """Faces between successive (left, right) coordinate pairs."""
        idx = self._idx(mat)
        prev = None
        for left, right in pairs:
            cur = (self.bm.verts.new(left), self.bm.verts.new(right))
            if prev is not None:
                self.bm.faces.new([prev[0], prev[1], cur[1], cur[0]]).material_index = idx
            prev = cur

    def tri(self, a, b, c, mat):
        idx = self._idx(mat)
        self.bm.faces.new([self.bm.verts.new(p) for p in (a, b, c)]).material_index = idx

    def extrude_outline_xz(self, points, thickness, center, mat):
        """Convex outline in the X-Z plane extruded along Y."""
        idx = self._idx(mat)
        cx, cy, cz = center
        front = [self.bm.verts.new((cx + x, cy - thickness / 2, cz + z)) for x, z in points]
        back = [self.bm.verts.new((cx + x, cy + thickness / 2, cz + z)) for x, z in points]
        self.bm.faces.new(front[::-1]).material_index = idx
        self.bm.faces.new(back).material_index = idx
        n = len(points)
        for i in range(n):
            j = (i + 1) % n
            self.bm.faces.new([front[i], front[j], back[j], back[i]]).material_index = idx

    def finish(self, filename):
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
            print(f"BUDGET_EXCEEDED: {self.name} has {tris} > {TRI_BUDGET}")
            sys.exit(2)
        os.makedirs(CUSTOM_DIR, exist_ok=True)
        bpy.ops.export_scene.gltf(filepath=os.path.join(CUSTOM_DIR, filename),
                                  export_format="GLB", export_apply=True,
                                  export_normals=True, export_materials="EXPORT")
        return tris
