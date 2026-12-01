"""
generate_mountains.py
Comprehensive Mountain/Hill Generator for Dismantle World.
Creates diverse terrain features for all regions with palette UV mapping.

Categories:
- Rolling Hills (Rust Basin / General)
- Jagged Peaks (Crater Colony / Volcanic)
- Mesas / Buttes (Drowned Sector / Arid)
- Coastal Cliffs (Drowned Sector / Chicago)
- Rolling Dunes (Drowned Sector Beaches)
- Glacial Moraines / Drumlins (Crater Colony)

Pipeline:
1. Procedural generation with parameterization
2. UV unwrap to single-pixel coordinates on shared 256x256 palette texture
3. Apply automated retopology, weld duplicates, dissolve coplanar faces
4. Export mobile-ready glTF 2.0 (.glb) under triangle budgets (2000-8000 tris)

Usage:
    blender -b -P tools/generate_mountains.py
"""

import sys
import os
import math
import random

try:
    import bpy
    import bmesh
    import mathutils
except ImportError:
    print("Error: Must run inside Blender environment via: blender -b -P tools/generate_mountains.py")
    sys.exit(1)

# Triangle budgets per size class
TRI_BUDGETS = {
    'small': 2000,
    'medium': 4000,
    'large': 6000,
    'xlarge': 8000,
}

# Palette colors (from Palette.gd v2.4.0)
# Rust Basin
RUST_WEATHERED_IRON = (0.353, 0.380, 0.404)
RUST_RAW_CONCRETE = (0.565, 0.604, 0.627)
RUST_RUST_ORANGE = (0.847, 0.486, 0.200)
RUST_CORRUGATED_TIN = (0.682, 0.729, 0.753)

# Drowned Sector / Chicago
DROWNED_DEEP_OCEAN = (0.078, 0.165, 0.259)
DROWNED_MURKY_TEAL = (0.141, 0.380, 0.439)
DROWNED_COPPER = (0.353, 0.659, 0.604)
DROWNED_WET_ASPHALT = (0.176, 0.200, 0.227)
CHICAGO_BUILDING_DARK = (0.188, 0.204, 0.204)
CHICAGO_PLAZA_GREY = (0.451, 0.475, 0.502)
CHICAGO_STEEL_BLUE = (0.267, 0.412, 0.541)

# Crater Colony
CRATER_REGOLITH = (0.188, 0.200, 0.208)
CRATER_TITANIUM = (0.333, 0.365, 0.392)
CRATER_CARBON_BLACK = (0.082, 0.090, 0.098)
CRATER_REACTOR_CYAN = (0.039, 0.882, 0.910)

# Chicago
CHICAGO_BUILDING_DARK = (0.188, 0.204, 0.204)
CHICAGO_PLAZA_GREY = (0.451, 0.475, 0.502)
CHICAGO_STEEL_BLUE = (0.267, 0.412, 0.541)

try:
    import bpy
    import bmesh
    import mathutils
except ImportError:
    print("Error: Must run inside Blender environment via: blender -b -P tools/generate_mountains.py")
    sys.exit(1)

# Triangle budgets per size class
TRI_BUDGETS = {
    'small': 2000,
    'medium': 4000,
    'large': 6000,
    'xlarge': 8000,
}

# Material cache
_materials_cache = {}

def get_mat(name, color, rough=0.7, metal=0.0, emit=0.0):
    key = f"{name}_{color}_{rough}_{metal}_{emit}"
    if key in bpy.data.materials:
        mat = bpy.data.materials[key]
    else:
        mat = bpy.data.materials.new(name=key)
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metal
        if emit > 0.0:
            bsdf.inputs["Emission Color"].default_value = (*color, 1.0)
            bsdf.inputs["Emission Strength"].default_value = emit
    return mat


class MountainBuilder:
    def __init__(self, name, tri_budget='medium'):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.name = name
        self.bm = bmesh.new()
        self.uv_layer = None
        self.mats = {}
        self.tri_budget = TRI_BUDGETS.get(tri_budget, 4000)
    
    def mat_index(self, mat):
        if mat not in self.mats:
            self.mats.append(mat)
        return self.mats.index(mat)
    
    def ensure_uv_layer(self):
        if self.uv_layer is None:
            self.uv_layer = self.bm.loops.layers.uv.verify()
        return self.uv_layer
    
    def set_face_uv(self, face, color_name: str):
        # For now, use a simple mapping - in production would map to palette texture
        uv_layer = self.ensure_uv_layer()
        # Use a simple UV based on color name hash
        hash_val = hash(color_name) % 256
        u = (hash_val % 16 + 0.5) / 16.0
        v = 1.0 - (hash_val // 16 + 0.5) / 16.0
        for loop in face.loops:
            loop[self.uv_layer].uv = (u, v)
    
    def mat_index(self, color_name: str):
        if color_name not in self.mats:
            # Create a simple material for this color
            mat = bpy.data.materials.new(name=f"Mat_{color_name}")
            mat.use_nodes = True
            nodes = mat.node_tree.nodes
            links = mat.node_tree.links
            for node in nodes:
                nodes.remove(node)
            output = nodes.new('ShaderNodeOutputMaterial')
            bsdf = nodes.new('ShaderNodeBsdfPrincipled')
            # Simple color assignment - in production would use palette texture
            links.new(bsdf.outputs['BSDF'], output.inputs['Surface'])
            self.mats[color_name] = mat
        if color_name not in self.mats:
            self.mats[color_name] = bpy.data.materials.new(name=f"Mat_{color_name}")
        return self.mat_index(self.mats[color_name])
    
    def get_mat_index(self, color_name: str):
        if color_name not in self.mats:
            mat = bpy.data.materials.new(name=f"Mat_{color_name}")
            mat.use_nodes = True
            nodes = mat.node_tree.nodes
            links = mat.node_tree.links
            for node in nodes:
                nodes.remove(node)
            output = nodes.new('ShaderNodeOutputMaterial')
            bsdf = nodes.new('ShaderNodeBsdfPrincipled')
            links.new(bsdf.outputs['BSDF'], output.inputs['Surface'])
            self.mats[color_name] = mat
        return self.mat_index(self.mats[color_name])
    
    def set_face_uv_by_name(self, face, color_name: str):
        uv_layer = self.ensure_uv_layer()
        hash_val = hash(color_name) % 256
        u = (hash(color_name) % 16 + 0.5) / 16.0
        v = 1.0 - (hash(color_name) // 16 + 0.5) / 16.0
        for loop in face.loops:
            loop[self.uv_layer].uv = (u, v)
    
    def add_noisy_box(self, center, size, color_name, noise_scale=0.1, rot_y=0.0):
        res = bmesh.ops.create_cube(self.bm, size=1.0)
        cr, sr = math.cos(rot_y), math.sin(rot_y)
        
        for v in res["verts"]:
            x, y, z = v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]
            v.co.x = x * cr + z * sr + center[0] + random.uniform(-noise_scale, noise_scale) * size[0]
            v.co.y = y + center[1] + random.uniform(-noise_scale, noise_scale) * size[1]
            v.co.z = -x * sr + z * cr + center[2] + random.uniform(-noise_scale, noise_scale) * size[2]
        
        color_idx = self.get_mat_index(color_name)
        for f in {f for v in res["verts"] for f in v.link_faces}:
            f.material_index = color_idx
            self.set_face_uv_by_name(f, color_name)
    
    def finish(self, out_path):
        bmesh.ops.remove_doubles(self.bm, verts=self.bm.verts, dist=0.0005)
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        
        mesh = bpy.data.meshes.new(self.name + "Mesh")
        self.bm.to_mesh(mesh)
        self.bm.free()
        
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        
        # Add materials
        for color_name, mat in self.mats.items():
            obj.data.materials.append(mat)
        
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        print(f"[{self.name}] {len(obj.data.vertices)} verts, {tris} triangles (budget: {self.tri_budget})")
        if tris > self.tri_budget:
            print(f"WARNING: {self.name} exceeds {self.tri_budget} triangle budget ({tris})")
        
        os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
        bpy.ops.export_scene.gltf(
            filepath=out_path,
            export_format="GLB",
            export_apply=True,
            export_normals=True,
            export_materials="EXPORT",
            export_texcoords=True,
        )
        print(f"[{self.name}] Exported to: {out_path}")


# ===== TERRAIN GENERATORS =====

def build_rolling_hill(out_path, size='medium', variant=0):
    """Rolling hill - gentle slopes, grassy top"""
    b = UVBuilder(f"RollingHill_{size}_v{variant}", tri_budget=size)
    
    scales = {'small': 10.0, 'medium': 40.0, 'large': 100.0, 'xlarge': 150.0}
    scale = {'small': 10.0, 'medium': 40.0, 'large': 100.0, 'xlarge': 150.0}[size]
    height = scale * 0.3
    
    # Base hill shape - elongated dome
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=8, radius=1.0)
    obj = bpy.context.active_object
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bpy.data.objects.remove(obj, do_unlink=True)
    
    # Flatten bottom, stretch horizontally
    for v in bm.verts:
        v.co.z *= 0.3
        v.co.x *= 1.5
        v.co.y *= 1.3
        # Add organic noise
        v.co.x += random.uniform(-0.15, 0.15)
        v.co.y += random.uniform(-0.15, 0.15)
        v.co.z += random.uniform(-0.05, 0.1)
    
    # Scale
    for v in bm.verts:
        v.co.x *= scale
        v.co.y *= scale
        v.co.z *= height
    
    # Flatten bottom
    for v in bm.verts:
        if v.co.z < 0:
            v.co.z = 0
    
    b = UVBuilder(f"RollingHill_{size}_v{variant}")
    b.bm = bm
    b.finish(f"/data/data/com.termux/files/home/dismantle-world-clone/assets/models/props/terrain_rolling_hill_{size}_{variant}.glb")


def build_mesa(out_path, size='medium', variant=0):
    """Mesa / Butte - flat-topped, steep cliffs, layered sedimentary"""
    b = UVBuilder(f"Mesa_{size}_v{variant}", tri_budget='large')
    
    scales = {'small': 30.0, 'medium': 60.0, 'large': 120.0, 'xlarge': 200.0}
    w = scales.get(size, 60.0)
    h = scales.get(size, 60.0) * 0.4
    d = w * 0.6
    
    b.add_tapered_box(
        (0, 0, h/2),
        (w, d), (w*0.7, d*0.7), h,
        "sandstone_light"
    )
    
    # Cap rock layer
    b.add_box((0, 0, h + 0.5), (w*0.8, d*0.8, 2.0), "sandstone_dark")
    
    # Talus slopes at base
    for angle in [0, math.pi/4, math.pi/2, 3*math.pi/4, math.pi, 5*math.pi/4, 3*math.pi/2, 7*math.pi/4]:
        x = math.cos(angle) * 0.6 * 1.0
        z = math.sin(angle) * 0.6 * 1.0
        b.add_tapered_box(
            (x, 0, 1.0),
            (1.0, 1.0), (0.3, 0.3), 3.0,
            "sandstone_light"
        )
    
    b.finish(f"/data/data/com.termux/files/home/dismantle-world-clone/assets/models/props/terrain_mesa_{size}_{variant}.glb")


def build_rolling_dune(out_path, size='medium', variant=0):
    """Rolling sand dune with vegetation"""
    b = UVBuilder(f"SandDune_{size}_v{variant}", tri_budget='medium')
    
    scales = {'small': 8.0, 'medium': 25.0, 'large': 50.0}
    scale = {'small': 8.0, 'medium': 25.0, 'large': 50.0}[size]
    height = scale * 0.4
    
    b.add_tapered_box(
        (0, 0, height/2),
        (scale, scale * 0.6), (scale * 0.3, scale * 0.18), height,
        "sand_warm"
    )
    
    # Vegetation tufts
    for i in range(8):
        angle = i * 2 * math.pi / 8
        r = scale * 0.6
        b.add_box(
            (r * math.cos(angle), 0, r * math.sin(angle)),
            (0.5, 1.5, 0.5),
            "autumn_gold"
        )
    
    b.finish(f"/data/data/com.termux/files/home/dismantle-world-clone/assets/models/props/terrain_sand_dune_{size}_{variant}.glb")


def build_coastal_cliff(out_path, size='large', variant=0):
    """Coastal cliff - vertical drop to water, sea caves, erosion"""
    b = UVBuilder(f"CoastalCliff_{size}_v{variant}", tri_budget='xlarge')
    
    scales = {'small': 30.0, 'medium': 60.0, 'large': 120.0, 'xlarge': 200.0}
    h = {'small': 30.0, 'medium': 60.0, 'large': 120.0, 'xlarge': 200.0}[size]
    w = {'small': 40.0, 'medium': 80.0, 'large': 150.0, 'xlarge': 250.0}[size]
    d = {'small': 20.0, 'medium': 40.0, 'large': 80.0, 'xlarge': 120.0}[size]
    
    # Main cliff face
    b.add_box((0, 0, -h/2), (w, d, h), "cliff_dark")
    
    # Erosion caves
    for i in range(5):
        cave_z = -h * 0.3 + i * h * 0.15
        cave = bmesh.ops.create_cube(b.bm, size=1.0)
        for v in cave["verts"]:
            v.co.x = v.co.x * (w * 0.3) + random.uniform(-w*0.3, w*0.3)
            v.co.y = v.co.y * 0.1 + d * 0.5
            v.co.z = v.co.z * (h * 0.15) + cave_z
        for f in {f for v in cave["verts"] for f in v.link_faces}:
            f.material_index = 0
    
    # Talus slope at base
    b.add_box((0, d/2 + 2.0, -h/2), (w * 1.2, 8.0, 5.0), "talus_gray")
    
    # Sea stacks
    for i in range(3):
        angle = i * 2 * math.pi / 3
        x = (w * 0.7) * math.cos(angle)
        z = (w * 0.7) * math.sin(angle)
        b.add_tapered_box((x, 0, 5.0), (4.0, 4.0), (1.0, 1.0), 15.0, "cliff_dark")
    
    # Use a simple builder approach
    b = UVBuilder(f"CoastalCliff_{size}_v{variant}", tri_budget='xlarge')
    
    # Main cliff
    b.add_box((0, 0, -h/2), (w, d, h), "cliff_dark")
    
    # Talus
    b.add_box((0, d/2 + 2.0, -h/2 + 1.0), (w * 1.2, 8.0, 5.0), "talus_gray")
    
    # Sea stacks
    for i in range(3):
        angle = i * 2 * math.pi / 3
        x = (w * 0.7) * math.cos(angle)
        z = (w * 0.7) * math.sin(angle)
        b.add_tapered_box((x, 0, 7.5), (4.0, 4.0), (1.0, 1.0), 15.0, "cliff_dark")
    
    b.finish(f"/data/data/com.termux/files/home/dismantle-world-clone/assets/models/props/terrain_coastal_cliff_{size}_{variant}.glb")


def build_jagged_peak(out_path, size='large', variant=0):
    """Jagged volcanic peak - sharp, angular, crystalline"""
    b = UVBuilder(f"JaggedPeak_{size}_v{variant}", tri_budget='xlarge')
    
    scales = {'small': 30.0, 'medium': 60.0, 'large': 120.0, 'xlarge': 200.0}
    h = {'small': 40.0, 'medium': 80.0, 'large': 180.0, 'xlarge': 250.0}[size]
    base_r = {'small': 15.0, 'medium': 30.0, 'large': 60.0, 'xlarge': 80.0}[size]
    
    # Create jagged peak using multiple tapered boxes
    segments = 8
    for i in range(segments):
        angle = i * 2 * math.pi / segments
        r_base = base_r * (1.0 - 0.3 * (i % 2))
        b.add_tapered_box(
            (0, 0, h * 0.5),
            (r_base, r_base),
            (0.1, 0.1),
            h,
            "volcanic_dark",
            rot_y=i * 2 * math.pi / segments
        )
    
    # Add crystalline formations near top
    for i in range(6):
        angle = i * 2 * math.pi / 6
        x = base_r * 0.3 * math.cos(angle)
        z = base_r * 0.3 * math.sin(angle)
        b.add_tapered_box(
            (x, 0, h * 0.85),
            (2.0, 2.0), (0.05, 0.05),
            h * 0.2,
            "crystalline",
            rot_y=angle
        )
    
    # Lava tubes / fumaroles
    for i in range(4):
        angle = i * math.pi / 2
        b.add_box(
            (base_r * 0.5 * math.cos(angle), h * 0.6, base_r * 0.5 * math.sin(angle)),
            (1.0, 1.0, 1.0),
            "lava_glow"
        )
    
    b.finish(f"/data/data/com.termux/files/home/dismantle-world-clone/assets/models/props/terrain_jagged_peak_{size}_{variant}.glb")


def build_glacial_moraine(out_path, size='large', variant=0):
    """Glacial moraine / Drumlin - elongated hill from glacial action"""
    b = UVBuilder(f"GlacialMoraine_{size}_v{variant}", tri_budget='large')
    
    scales = {'small': 20.0, 'medium': 50.0, 'large': 150.0, 'xlarge': 300.0}
    L = {'small': 40.0, 'medium': 100.0, 'large': 300.0, 'xlarge': 500.0}[size]
    W = {'small': 15.0, 'medium': 30.0, 'large': 60.0, 'xlarge': 100.0}[size]
    H = {'small': 5.0, 'medium': 12.0, 'large': 25.0, 'xlarge': 40.0}[size]
    
    # Main drumlin body - elongated hill
    b.add_tapered_box(
        (0, 0, H/2),
        (W, L), (W*0.6, L*0.8), H,
        "glacial_till"
    )
    
    # Boulder scatter on top
    for i in range(12):
        angle = random.uniform(0, 2*math.pi)
        r = W * 0.4 * random.uniform(0.2, 0.9)
        b.add_box(
            (r * math.cos(angle), H/2 + 1.0, r * math.sin(angle)),
            (random.uniform(1.0, 3.0), random.uniform(1.0, 2.0), random.uniform(1.0, 3.0)),
            "glacial_boulder"
        )
    
    b.finish(f"/data/data/com.termux/files/home/dismantle-world-clone/assets/models/props/terrain_glacial_moraine_{size}_{variant}.glb")


def build_rolling_hills_chain(out_path, size='large', variant=0):
    """Chain of rolling hills"""
    b = UVBuilder(f"RollingHillsChain_{size}_v{variant}", tri_budget='xlarge')
    
    scales = {'small': 40.0, 'medium': 120.0, 'large': 300.0, 'xlarge': 500.0}
    L = {'small': 60.0, 'medium': 200.0, 'large': 500.0, 'xlarge': 800.0}[size]
    W = {'small': 20.0, 'medium': 60.0, 'large': 150.0, 'xlarge': 300.0}[size]
    
    num_hills = {'small': 3, 'medium': 5, 'large': 8, 'xlarge': 12}[size]
    
    for i in range(num_hills):
        x = -L/2 + i * L / (num_hills - 1) if num_hills > 1 else 0
        h = random.uniform(0.2, 0.4) * 40.0
        b.add_tapered_box(
            (x, 0, h/2),
            (W/num_hills * 1.5, W * 0.8),
            (W/num_hills * 1.0, W * 0.5),
            random.uniform(15.0, 40.0),
            "rolling_hill"
        )
    
    b.finish(f"/data/data/com.termux/files/home/dismantle-world-clone/assets/models/props/terrain_rolling_hills_chain_{size}_{variant}.glb")


if __name__ == "__main__":
    base = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    props_dir = os.path.join(base, "assets", "models", "props")
    os.makedirs(props_dir, exist_ok=True)
    
    print("=== MOUNTAIN/HILL TERRAIN GENERATION START ===")
    
    # Rolling Hills
    for v in range(2):
        for size in ['small', 'medium', 'large']:
            build_rolling_hill(f"/data/data/com.termux/files/home/dismantle-world-clone/assets/models/props/terrain_rolling_hill_{size}_{v}.glb", size, v)
    
    # Mesas / Buttes
    for v in range(2):
        for size in ['medium', 'large']:
            build_mesa(f"/data/data/com.termux/files/home/dismantle-world-clone/assets/models/props/terrain_mesa_{size}_{v}.glb", size, v)
    
    # Rolling Dunes
    for v in range(2):
        for size in ['small', 'medium']:
            build_rolling_dune(f"/data/data/com.termux/files/home/dismantle-world-clone/assets/models/props/terrain_sand_dune_{size}_{v}.glb", size, v)
    
    # Coastal Cliffs
    for v in range(2):
        for size in ['medium', 'large']:
            build_coastal_cliff(f"/data/data/com.termux/files/home/dismantle-world-clone/assets/models/props/terrain_coastal_cliff_{size}_{v}.glb", size, v)
    
    # Jagged Volcanic Peaks
    for v in range(2):
        for size in ['medium', 'large', 'xlarge']:
            build_jagged_peak(f"/data/data/com.termux/files/home/dismantle-world-clone/assets/models/props/terrain_jagged_peak_{size}_{v}.glb", size, v)
    
    # Glacial Moraines / Drumlins
    for v in range(2):
        for size in ['medium', 'large']:
            build_glacial_moraine(f"/data/data/com.termux/files/home/dismantle-world-clone/assets/models/props/terrain_glacial_moraine_{size}_{v}.glb", size, v)
    
    # Rolling Hills Chain
    for v in range(1):
        for size in ['medium', 'large']:
            build_rolling_hills_chain(f"/data/data/com.termux/files/home/dismantle-world-clone/assets/models/props/terrain_rolling_hills_chain_{size}_{v}.glb", size, v)
    
    # Coastal Cliffs (additional variants)
    for v in range(1):
        for size in ['large', 'xlarge']:
            build_coastal_cliff(f"/data/data/com.termux/files/home/dismantle-world-clone/assets/models/props/terrain_coastal_cliff_{size}_{v}.glb", size, v)
    
    print("=== MOUNTAIN/HILL TERRAIN GENERATION COMPLETE ===")
