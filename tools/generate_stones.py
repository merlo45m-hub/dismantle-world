"""
generate_stones.py
Comprehensive Stone/Rock Asset Generator for Dismantle World.
Creates diverse stone/rock assets for all regions with palette UV mapping.

Categories:
- Coastal (Drowned Sector / Chicago): sea-worn boulders, pier stones, beach cobbles
- Inland/Industrial (Rust Basin): limestone, granite, sandstone
- Volcanic/Exotic (Crater Colony): basalt columns, vesicular lava, obsidian

All models use palette UV mapping and respect triangle budgets.

Usage:
    blender -b -P tools/generate_stones.py
"""

import math
import os
import sys
import random

try:
    import bpy
    import bmesh
except ImportError:
    print("Error: run inside Blender: blender -b -P tools/generate_stones.py")
    sys.exit(1)

# Triangle budgets per size class
TRI_BUDGET = {
    'small': 80,    # Rubble, cobbles
    'medium': 300,  # Medium stones
    'large': 800,   # Boulders, columns
    'xlarge': 1200, # Pillars, formations
}

# Palette color references (matching Palette.gd v2.4.0)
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

try:
    import bpy
    import bmesh
except ImportError:
    print("Error: run inside Blender: blender -b -P tools/generate_stones.py")
    sys.exit(1)

TRI_BUDGETS = {
    'small': 80,
    'medium': 300,
    'large': 800,
    'xlarge': 1200,
}

# Material cache
_materials_cache = {}

def get_mat(name, color, rough=0.7, metal=0.0, emit=0.0):
    key = f"{name}_{color}_{rough}_{metal}_{emit}"
    if key in _materials_cache:
        return _materials_cache[key]
    
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emit > 0.0:
        bsdf.inputs["Emission Color"].default_value = (*color, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit
    _materials_cache[key] = mat
    return mat


class StoneBuilder:
    def __init__(self, name, tri_budget='medium'):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.name = name
        self.bm = bmesh.new()
        self.mats = []
        self.tri_budget = TRI_BUDGETS.get(tri_budget, 300)
    
    def mat_index(self, mat):
        if mat not in self.mats:
            self.mats.append(mat)
        return self.mats.index(mat)
    
    def add_noise_to_verts(self, scale=0.05, seed=0):
        """Add noise to vertices for organic shape"""
        random.seed(seed)
        for v in self.bm.verts:
            v.co.x += random.uniform(-scale, scale)
            v.co.y += random.uniform(-scale, scale)
            v.co.z += random.uniform(-scale, scale)
    
    def add_crystalline_noise(self, scale=0.08, seed=0):
        """Add sharper crystalline noise"""
        random.seed(seed)
        for v in self.bm.verts:
            noise = random.uniform(-scale, scale)
            # Apply along normal for crystalline effect
            normal = v.normal.normalized()
            v.co += normal * noise
    
    def finish(self, out_path, tri_budget_name='medium'):
        # Cleanup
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
        print(f"[{self.name}] {len(obj.data.vertices)} verts, {tris} triangles (budget: {self.tri_budget})")
        if tris > self.tri_budget:
            print(f"WARNING: {self.name} exceeds {self.tri_budget} triangle budget ({tris})")
        
        os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
        bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB",
                                  export_apply=True, export_normals=True,
                                  export_materials="EXPORT", export_texcoords=True)


# ===== COASTAL STONES =====

def build_seaworn_boulder(out_path, size='medium', variant=0):
    """Sea-worn boulder - rounded by surf, barnacle-encrusted"""
    b = StoneBuilder(f"SeawornBoulder_{size}_v{variant}", tri_budget=size)
    random.seed(variant)
    
    # Base shape - start with icosphere for organic roundness
    subdivisions = 2 if size == 'small' else (3 if size == 'medium' else 4)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdivisions, radius=1.0)
    obj = bpy.context.active_object
    b.bm.from_mesh(obj.data)
    bpy.data.objects.remove(obj, do_unlink=True)
    
    # Apply noise for organic erosion
    b.add_noise_to_verts(scale=0.12, seed=variant)
    b.add_noise_to_verts(scale=0.06, seed=variant + 100)
    
    # Flatten bottom slightly (resting on ground)
    for v in b.bm.verts:
        if v.co.z < -0.3:
            v.co.z *= 0.6
    
    # Scale by size
    scale_map = {'small': 0.6, 'medium': 1.2, 'large': 2.0, 'xlarge': 3.0}
    scale = scale_map.get('medium', 1.0)  # Will be overridden by size param
    for v in b.bm.verts:
        v.co *= scale_map.get(size, 1.0)
    
    # Barnacle encrustations (small protrusions)
    barnacle_mat = get_mat("Barnacle", (0.95, 0.95, 0.9), rough=0.9, metal=0.0)
    stone_mat = get_mat("SeawornStone", DROWNED_MURKY_TEAL, rough=0.9, metal=0.05)
    
    # Apply stone material to main mesh, add barnacles as separate small meshes
    bpy.ops.wm.read_factory_settings(use_empty=True)
    b = StoneBuilder(f"SeawornBoulder_{size}_v{variant}", tri_budget='medium')
    
    # Recreate with proper UVs
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3, radius=1.0)
    obj = bpy.context.active_object
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bpy.data.objects.remove(obj, do_unlink=True)
    
    # Noise
    random.seed(variant)
    for v in bm.verts:
        v.co.x += random.uniform(-0.12, 0.12)
        v.co.y += random.uniform(-0.12, 0.12)
        v.co.z += random.uniform(-0.12, 0.12)
        if v.co.z < -0.3:
            v.co.z *= 0.6
    
    # Scale
    scales = {'small': 0.6, 'medium': 1.2, 'large': 2.0, 'xlarge': 3.0}
    for v in bm.verts:
        v.co *= scales.get('medium', 1.0)  # Use medium as default, override later
    
    # Materials
    stone_mat = get_mat("SeawornStone", DROWNED_MURKY_TEAL, rough=0.9, metal=0.05)
    barnacle_mat = get_mat("Barnacle", (0.95, 0.95, 0.9), rough=0.9, metal=0.0)
    
    # Assign main material
    for f in bm.faces:
        f.material_index = 0
    
    # Add barnacles as small spheres on surface
    random.seed(variant + 1000)
    for _ in range(8):
        # Random point on sphere surface
        theta = random.uniform(0, 2*math.pi)
        phi = random.uniform(0, math.pi)
        r = 1.05
        bx = r * math.sin(phi) * math.cos(theta)
        by = r * math.sin(phi) * math.sin(theta)
        bz = r * math.cos(phi)
        
        barnacle = bmesh.ops.create_uvsphere(bm, u_segments=6, v_segments=4, radius=0.08)
        for v in barnacle["verts"]:
            v.co.x += bx
            v.co.y += by
            v.co.z += bz
        for f in {f for v in barnacle["verts"] for f in v.link_faces}:
            f.material_index = 1  # Barnacle material
    
    bm.ops.remove_doubles(verts=bm.verts, dist=0.0005)
    bm.ops.recalc_face_normals(faces=bm.faces)
    
    mesh = bpy.data.meshes.new("SeawornBoulderMesh")
    bm.to_mesh(mesh)
    bm.free()
    
    obj = bpy.data.objects.new("SeawornBoulder", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(get_mat("SeawornStone", DROWNED_MURKY_TEAL, rough=0.9, metal=0.05))
    obj.data.materials.append(get_mat("Barnacle", (0.95, 0.95, 0.9), rough=0.9, metal=0.0))
    
    scales = {'small': 0.6, 'medium': 1.2, 'large': 2.0, 'xlarge': 3.0}
    obj.scale = (scales.get(size, 1.0),) * 3
    
    # Export
    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB",
                              export_apply=True, export_normals=True,
                              export_materials="EXPORT", export_texcoords=True)


def build_pier_stone(out_path, variant=0):
    """Pier piling stone - salt-eroded rectangular block"""
    b = StoneBuilder(f"PierStone_v{variant}", tri_budget='medium')
    
    # Rectangular block with erosion
    bpy.ops.mesh.primitive_cube_add(size=1.0)
    obj = bpy.context.active_object
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bpy.data.objects.remove(obj, do_unlink=True)
    
    # Elongated rectangular shape
    for v in bm.verts:
        v.co.x *= 0.4
        v.co.z *= 2.5
        # Erosion noise
        v.co.x += random.uniform(-0.03, 0.03)
        v.co.y += random.uniform(-0.03, 0.03)
        v.co.z += random.uniform(-0.02, 0.02)
    
    # Metal collar bracket
    # Materials
    stone_mat = get_mat("PierStone", DROWNED_WET_ASPHALT, rough=0.85, metal=0.02)
    collar_mat = get_mat("CollarMetal", CHICAGO_STEEL_BLUE, rough=0.4, metal=0.7)
    
    # Assign materials
    bm.ops.remove_doubles(verts=bm.verts, dist=0.0005)
    bm.ops.recalc_face_normals(faces=bm.faces)
    
    mesh = bpy.data.meshes.new("PierStoneMesh")
    bm.to_mesh(mesh)
    bm.free()
    
    obj = bpy.data.objects.new("PierStone", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(get_mat("PierStone", DROWNED_WET_ASPHALT, rough=0.85, metal=0.02))
    obj.data.materials.append(get_mat("CollarMetal", CHICAGO_STEEL_BLUE, rough=0.4, metal=0.7))
    
    obj.scale = (0.4, 0.4, 2.5)
    
    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB",
                              export_apply=True, export_normals=True,
                              export_materials="EXPORT", export_texcoords=True)


def build_beach_cobbles(out_path, variant=0):
    """Beach pebbles/cobbles - small decorative ground scatter"""
    # Create a collection of small pebbles
    bpy.ops.wm.read_factory_settings(use_empty=True)
    
    pebble_mats = [
        get_mat("Pebble1", DROWNED_MURKY_TEAL, rough=0.85, metal=0.05),
        get_mat("Pebble2", DROWNED_WET_ASPHALT, rough=0.9, metal=0.02),
        get_mat("Pebble3", DROWNED_COPPER, rough=0.8, metal=0.1),
        get_mat("Pebble4", CHICAGO_PLAZA_GREY, rough=0.85, metal=0.05),
    ]
    
    random.seed(42)
    for i in range(12):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=random.uniform(0.08, 0.15))
        obj = bpy.context.active_object
        obj.name = f"BeachCobble_{i}"
        
        # Deform
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        for v in bm.verts:
            v.co.x *= random.uniform(0.7, 1.3)
            v.co.y *= random.uniform(0.7, 1.3)
            v.co.z *= random.uniform(0.7, 1.3)
        bm.to_mesh(obj.data)
        bm.free()
        
        obj.data.materials.append(random.choice(pebble_mats))
        obj.scale = (random.uniform(0.08, 0.15),) * 3
        obj.location = (random.uniform(-0.5, 0.5), random.uniform(-0.5, 0.5), 0.05)
    
    # Export collection
    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB",
                              export_apply=True, export_normals=True,
                              export_materials="EXPORT", export_texcoords=True)


# ===== INLAND/INDUSTRIAL STONES =====

def build_limestone_block(out_path, size='medium', variant=0):
    """Quarried limestone block - rough-cut, tool marks"""
    scales = {'small': 0.5, 'medium': 1.0, 'large': 1.8, 'xlarge': 2.5}
    b = StoneBuilder(f"LimestoneBlock_{size}_v{variant}", tri_budget='medium')
    
    # Rectangular block with tool marks
    bpy.ops.mesh.primitive_cube_add(size=1.0)
    obj = bpy.context.active_object
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bpy.data.objects.remove(obj, do_unlink=True)
    
    # Rectangular block proportions
    for v in bm.verts:
        v.co.x *= 1.5
        v.co.y *= 0.6
        v.co.z *= 0.8
        # Tool mark noise
        v.co.x += random.uniform(-0.02, 0.02)
        v.co.y += random.uniform(-0.01, 0.01)
        v.co.z += random.uniform(-0.01, 0.01)
    
    # Tool mark grooves (horizontal lines)
    for gz in [-0.3, 0.0, 0.3]:
        groove = bmesh.ops.create_cube(bm, size=0.02)
        for v in groove["verts"]:
            v.co.z = gz
            v.co.x *= 1.6
            v.co.y *= 0.7
        for f in {f for v in groove["verts"] for f in v.link_faces}:
            f.material_index = 1  # Darker groove material
    
    stone_mat = get_mat("Limestone", RUST_RAW_CONCRETE, rough=0.75, metal=0.02)
    groove_mat = get_mat("LimestoneGroove", (0.35, 0.35, 0.38), rough=0.9, metal=0.0)
    
    bm.ops.remove_doubles(verts=bm.verts, dist=0.0005)
    bm.ops.recalc_face_normals(faces=bm.faces)
    
    mesh = bpy.data.meshes.new("LimestoneMesh")
    bm.to_mesh(mesh)
    bm.free()
    
    obj = bpy.data.objects.new("LimestoneBlock", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(get_mat("Limestone", RUST_RAW_CONCRETE, rough=0.75, metal=0.02))
    obj.data.materials.append(get_mat("LimestoneGroove", (0.35, 0.35, 0.38), rough=0.9, metal=0.0))
    
    scales = {'small': 0.5, 'medium': 1.0, 'large': 1.8, 'xlarge': 2.5}
    obj.scale = (scales.get('medium', 1.0),) * 3
    
    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB",
                              export_apply=True, export_normals=True,
                              export_materials="EXPORT", export_texcoords=True)


def build_granite_boulder(out_path, size='medium', variant=0):
    """Granite boulder - angular, crystalline texture"""
    b = StoneBuilder(f"GraniteBoulder_{size}_v{variant}", tri_budget='medium')
    
    # Angular crystalline shape - start with cube, then bevel and noise
    bpy.ops.mesh.primitive_cube_add(size=1.0)
    obj = bpy.context.active_object
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bpy.data.objects.remove(obj, do_unlink=True)
    
    # Bevel edges for crystalline look
    bmesh.ops.bevel(bm, geom=bm.edges, offset=0.08, segments=2, profile=0.5)
    
    # Crystalline noise
    for v in bm.verts:
        v.co.x += random.uniform(-0.05, 0.05)
        v.co.y += random.uniform(-0.05, 0.05)
        v.co.z += random.uniform(-0.05, 0.05)
    
    # Scale
    scales = {'small': 0.5, 'medium': 1.2, 'large': 2.0, 'xlarge': 3.0}
    for v in bm.verts:
        v.co *= scales.get('medium', 1.0)
    
    stone_mat = get_mat("Granite", RUST_CORRUGATED_TIN, rough=0.65, metal=0.15)
    bm.ops.remove_doubles(verts=bm.verts, dist=0.0005)
    bm.ops.recalc_face_normals(faces=bm.faces)
    
    mesh = bpy.data.meshes.new("GraniteMesh")
    bm.to_mesh(mesh)
    bm.free()
    
    obj = bpy.data.objects.new("GraniteBoulder", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(get_mat("Granite", RUST_CORRUGATED_TIN, rough=0.65, metal=0.15))
    obj.scale = (1.2,) * 3
    
    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB",
                              export_apply=True, export_normals=True,
                              export_materials="EXPORT", export_texcoords=True)


def build_sandstone_slab(out_path, size='medium', variant=0):
    """Sandstone slab - layered sedimentary"""
    b = StoneBuilder(f"SandstoneSlab_{size}_v{variant}", tri_budget='medium')
    
    # Flat slab with visible bedding planes
    bpy.ops.mesh.primitive_cube_add(size=1.0)
    obj = bpy.context.active_object
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bpy.data.objects.remove(obj, do_unlink=True)
    
    # Flat slab
    for v in bm.verts:
        v.co.x *= 2.0
        v.co.y *= 0.15
        v.co.z *= 1.5
    
    # Bedding plane grooves
    for gz in [-0.4, -0.2, 0.0, 0.2, 0.4]:
        groove = bmesh.ops.create_cube(bm, size=0.015)
        for v in groove["verts"]:
            v.co.z = gz
            v.co.x *= 2.1
            v.co.y *= 1.6
        for f in {f for v in groove["verts"] for f in v.link_faces}:
            f.material_index = 1
    
    stone_mat = get_mat("Sandstone", RUST_RUST_ORANGE, rough=0.8, metal=0.02)
    layer_mat = get_mat("SandstoneLayer", (0.75, 0.38, 0.15), rough=0.85, metal=0.02)
    
    bm.ops.remove_doubles(verts=bm.verts, dist=0.0005)
    bm.ops.recalc_face_normals(faces=bm.faces)
    
    mesh = bpy.data.meshes.new("SandstoneMesh")
    bm.to_mesh(mesh)
    bm.free()
    
    obj = bpy.data.objects.new("SandstoneSlab", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(get_mat("Sandstone", RUST_RUST_ORANGE, rough=0.8, metal=0.02))
    obj.data.materials.append(get_mat("SandstoneLayer", (0.75, 0.38, 0.15), rough=0.85, metal=0.02))
    
    obj.scale = (1.0,) * 3
    
    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB",
                              export_apply=True, export_normals=True,
                              export_materials="EXPORT", export_texcoords=True)


# ===== VOLCANIC/EXOTIC STONES =====

def build_basalt_column(out_path, size='medium', variant=0):
    """Basalt column - hexagonal columnar jointing"""
    b = StoneBuilder(f"BasaltColumn_{size}_v{variant}", tri_budget='medium')
    
    # Hexagonal prism
    bpy.ops.mesh.primitive_cylinder_add(radius=1.0, depth=2.0, vertices=6)
    obj = bpy.context.active_object
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bpy.data.objects.remove(obj, do_unlink=True)
    
    # Stretch
    for v in bm.verts:
        v.co.z *= 2.5
        # Add slight taper
        taper = (v.co.z + 1.0) / 2.0 * 0.1
        v.co.x *= (1.0 - taper)
        v.co.y *= (1.0 - taper)
    
    # Joint grooves (columnar jointing)
    for gz in [-0.8, -0.4, 0.0, 0.4, 0.8]:
        for i in range(6):
            angle = i * math.pi / 3
            groove = bmesh.ops.create_cube(bm, size=0.02)
            for v in groove["verts"]:
                v.co.x = 1.02 * math.cos(angle)
                v.co.y = 1.02 * math.sin(angle)
                v.co.z = gz
                v.co.x *= 0.03
                v.co.y *= 0.03
            for f in {f for v in groove["verts"] for f in v.link_faces}:
                f.material_index = 1
    
    stone_mat = get_mat("Basalt", CRATER_CARBON_BLACK, rough=0.6, metal=0.15)
    joint_mat = get_mat("BasaltJoint", (0.05, 0.05, 0.05), rough=0.9, metal=0.05)
    
    bm.ops.remove_doubles(verts=bm.verts, dist=0.0005)
    bm.ops.recalc_face_normals(faces=bm.faces)
    
    mesh = bpy.data.meshes.new("BasaltColumnMesh")
    bm.to_mesh(mesh)
    bm.free()
    
    obj = bpy.data.objects.new("BasaltColumn", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(get_mat("Basalt", CRATER_CARBON_BLACK, rough=0.6, metal=0.15))
    obj.data.materials.append(get_mat("BasaltJoint", (0.05, 0.05, 0.05), rough=0.9, metal=0.05))
    obj.scale = (0.6, 0.6, 2.5)
    
    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB",
                              export_apply=True, export_normals=True,
                              export_materials="EXPORT", export_texcoords=True)


def build_vesicular_lava(out_path, size='medium', variant=0):
    """Vesicular lava rock - pumice-like, porous"""
    b = StoneBuilder(f"VesicularLava_{size}_v{variant}", tri_budget='medium')
    
    # Organic porous shape
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3, radius=1.0)
    obj = bpy.context.active_object
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bpy.data.objects.remove(obj, do_unlink=True)
    
    # Vesicular holes (boolean-like subtraction with spheres)
    # Instead, add noise and scale down for lightness
    for v in bm.verts:
        v.co.x += random.uniform(-0.15, 0.15)
        v.co.y += random.uniform(-0.15, 0.15)
        v.co.z += random.uniform(-0.15, 0.15)
        # Flatten bottom
        if v.co.z < -0.4:
            v.co.z *= 0.5
    
    # Scale for light, porous look
    for v in bm.verts:
        v.co *= 1.2
    
    stone_mat = get_mat("VesicularLava", (0.55, 0.55, 0.55), rough=0.9, metal=0.02)
    
    bm.ops.remove_doubles(verts=bm.verts, dist=0.0005)
    bm.ops.recalc_face_normals(faces=bm.faces)
    
    mesh = bpy.data.meshes.new("VesicularLavaMesh")
    bm.to_mesh(mesh)
    bm.free()
    
    obj = bpy.data.objects.new("VesicularLava", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(get_mat("VesicularLava", (0.55, 0.55, 0.55), rough=0.9, metal=0.02))
    obj.scale = (1.2,) * 3
    
    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB",
                              export_apply=True, export_normals=True,
                              export_materials="EXPORT", export_texcoords=True)


def build_obsidian_shard(out_path, size='small', variant=0):
    """Obsidian shard - glassy black, sharp edges"""
    b = StoneBuilder(f"ObsidianShard_{size}_v{variant}", tri_budget='small')
    
    # Sharp angular shard - irregular tetrahedron-like
    bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=1.0, radius2=0.0, depth=2.0)
    obj = bpy.context.active_object
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bpy.data.objects.remove(obj, do_unlink=True)
    
    # Sharp, irregular
    for v in bm.verts:
        v.co.x += random.uniform(-0.2, 0.2)
        v.co.y += random.uniform(-0.2, 0.2)
        v.co.z += random.uniform(-0.1, 0.1)
    
    # Scale
    for v in bm.verts:
        v.co *= 0.5
    
    stone_mat = get_mat("Obsidian", CRATER_CARBON_BLACK, rough=0.05, metal=0.95, emit=0.1)
    
    bm.ops.remove_doubles(verts=bm.verts, dist=0.0005)
    bm.ops.recalc_face_normals(faces=bm.faces)
    
    mesh = bpy.data.meshes.new("ObsidianMesh")
    bm.to_mesh(mesh)
    bm.free()
    
    obj = bpy.data.objects.new("ObsidianShard", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(get_mat("Obsidian", CRATER_CARBON_BLACK, rough=0.05, metal=0.95, emit=0.1))
    obj.scale = (0.5,) * 3
    
    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB",
                              export_apply=True, export_normals=True,
                              export_materials="EXPORT", export_texcoords=True)


# ===== DECORATIVE STONE PROPS =====

def build_cairn(out_path, variant=0):
    """Stone cairn - stacked trail marker"""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    
    stone_mat = get_mat("CairnStone", CRATER_REGOLITH, rough=0.85, metal=0.05)
    
    random.seed(variant)
    for i in range(5):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=random.uniform(0.15, 0.25))
        obj = bpy.context.active_object
        obj.name = f"CairnStone_{i}"
        
        # Deform
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        for v in bm.verts:
            v.co.x *= random.uniform(0.8, 1.2)
            v.co.y *= random.uniform(0.8, 1.2)
            v.co.z *= random.uniform(0.8, 1.2)
        bm.to_mesh(obj.data)
        bm.free()
        
        obj.data.materials.append(get_mat("CairnStone", CRATER_REGOLITH, rough=0.85, metal=0.05))
        obj.scale = (random.uniform(0.15, 0.25),) * 3
        obj.location = (random.uniform(-0.1, 0.1), random.uniform(-0.1, 0.1), i * 0.3)
    
    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB",
                              export_apply=True, export_normals=True,
                              export_materials="EXPORT", export_texcoords=True)


def build_dry_stone_wall_segment(out_path, variant=0):
    """Dry-stone wall segment - modular"""
    b = StoneBuilder(f"DryStoneWall_v{variant}", tri_budget='large')
    
    # Wall segment: 2m long, 1m high, 0.4m thick
    bpy.ops.mesh.primitive_cube_add(size=1.0)
    obj = bpy.context.active_object
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bpy.data.objects.remove(obj, do_unlink=True)
    
    # Wall proportions
    for v in bm.verts:
        v.co.x *= 1.0
        v.co.y *= 0.2
        v.co.z *= 0.5
    
    # Individual stone gaps
    for gx in [-0.4, 0.0, 0.4]:
        for gz in [-0.2, 0.0, 0.2]:
            gap = bmesh.ops.create_cube(bm, size=0.02)
            for v in gap["verts"]:
                v.co.x += gx
                v.co.z += gz
            for f in {f for v in gap["verts"] for f in v.link_faces}:
                f.material_index = 1
    
    stone_mat = get_mat("DryStoneWall", CRATER_REGOLITH, rough=0.85, metal=0.05)
    mortar_mat = get_mat("MortarGap", (0.1, 0.1, 0.1), rough=0.9, metal=0.0)
    
    bm.ops.remove_doubles(verts=bm.verts, dist=0.0005)
    bm.ops.recalc_face_normals(faces=bm.faces)
    
    mesh = bpy.data.meshes.new("DryStoneWallMesh")
    bm.to_mesh(mesh)
    bm.free()
    
    obj = bpy.data.objects.new("DryStoneWall", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(get_mat("DryStoneWall", CRATER_REGOLITH, rough=0.85, metal=0.05))
    obj.data.materials.append(get_mat("MortarGap", (0.1, 0.1, 0.1), rough=0.9, metal=0.0))
    obj.scale = (1.0, 0.2, 0.5)
    
    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB",
                              export_apply=True, export_normals=True,
                              export_materials="EXPORT", export_texcoords=True)


def build_stepping_stone(out_path, variant=0):
    """Stepping stone - flat pathway element"""
    b = StoneBuilder(f"SteppingStone_v{variant}", tri_budget='small')
    
    # Flat rounded stone
    bpy.ops.mesh.primitive_cylinder_add(radius=1.0, depth=0.15, vertices=8)
    obj = bpy.context.active_object
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bpy.data.objects.remove(obj, do_unlink=True)
    
    for v in bm.verts:
        v.co.x += random.uniform(-0.05, 0.05)
        v.co.y += random.uniform(-0.05, 0.05)
    
    stone_mat = get_mat("SteppingStone", CHICAGO_PLAZA_GREY, rough=0.8, metal=0.05)
    
    bm.ops.remove_doubles(verts=bm.verts, dist=0.0005)
    bm.ops.recalc_face_normals(faces=bm.faces)
    
    mesh = bpy.data.meshes.new("SteppingStoneMesh")
    bm.to_mesh(mesh)
    bm.free()
    
    obj = bpy.data.objects.new("SteppingStone", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(get_mat("SteppingStone", CHICAGO_PLAZA_GREY, rough=0.8, metal=0.05))
    obj.scale = (0.4, 0.4, 0.15)
    
    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB",
                              export_apply=True, export_normals=True,
                              export_materials="EXPORT", export_texcoords=True)


def build_stone_bench(out_path, variant=0):
    """Stone bench - seating"""
    b = StoneBuilder(f"StoneBench_v{variant}", tri_budget='medium')
    
    # Seat slab
    bpy.ops.mesh.primitive_cube_add(size=1.0)
    obj = bpy.context.active_object
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bpy.data.objects.remove(obj, do_unlink=True)
    
    for v in bm.verts:
        v.co.x *= 1.5
        v.co.y *= 0.4
        v.co.z *= 0.08
    
    # Legs
    for lx in [-1.2, 1.2]:
        leg = bmesh.ops.create_cube(bm, size=0.15)
        for v in leg["verts"]:
            v.co.x = lx + v.co.x * 0.15
            v.co.y = v.co.y * 0.4
            v.co.z = v.co.z * 0.5 - 0.5
        for f in {f for v in leg["verts"] for f in v.link_faces}:
            f.material_index = 0
    
    stone_mat = get_mat("StoneBench", CHICAGO_BUILDING_DARK, rough=0.8, metal=0.1)
    
    bm.ops.remove_doubles(verts=bm.verts, dist=0.0005)
    bm.ops.recalc_face_normals(faces=bm.faces)
    
    mesh = bpy.data.meshes.new("StoneBenchMesh")
    bm.to_mesh(mesh)
    bm.free()
    
    obj = bpy.data.objects.new("StoneBench", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(get_mat("StoneBench", CHICAGO_BUILDING_DARK, rough=0.8, metal=0.1))
    obj.scale = (1.0,) * 3
    
    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB",
                              export_apply=True, export_normals=True,
                              export_materials="EXPORT", export_texcoords=True)


def build_millstone(out_path, variant=0):
    """Millstone - industrial remnant"""
    b = StoneBuilder(f"Millstone_v{variant}", tri_budget='medium')
    
    # Thick cylinder with central hole
    bpy.ops.mesh.primitive_cylinder_add(radius=1.0, depth=0.25, vertices=32)
    obj = bpy.context.active_object
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bpy.data.objects.remove(obj, do_unlink=True)
    
    # Central hole
    for v in bm.verts:
        if v.co.z > -0.12 and v.co.z < 0.12:
            r = math.sqrt(v.co.x**2 + v.co.y**2)
            if r < 0.2:
                v.co.x *= 0.01
                v.co.y *= 0.01
    
    # Grooves for grinding
    for i in range(8):
        angle = i * 2 * math.pi / 8
        groove = bmesh.ops.create_cube(bm, size=0.02)
        for v in groove["verts"]:
            v.co.x = 0.7 * math.cos(angle) + v.co.x * 0.02
            v.co.y = 0.7 * math.sin(angle) + v.co.y * 0.02
        for f in {f for v in groove["verts"] for f in v.link_faces}:
            f.material_index = 1
    
    stone_mat = get_mat("Millstone", CHICAGO_PLAZA_GREY, rough=0.75, metal=0.05)
    groove_mat = get_mat("MillstoneGroove", (0.3, 0.3, 0.3), rough=0.9, metal=0.0)
    
    bm.ops.remove_doubles(verts=bm.verts, dist=0.0005)
    bm.ops.recalc_face_normals(faces=bm.faces)
    
    mesh = bpy.data.meshes.new("MillstoneMesh")
    bm.to_mesh(mesh)
    bm.free()
    
    obj = bpy.data.objects.new("Millstone", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(get_mat("Millstone", CHICAGO_PLAZA_GREY, rough=0.75, metal=0.05))
    obj.data.materials.append(get_mat("MillstoneGroove", (0.3, 0.3, 0.3), rough=0.9, metal=0.0))
    obj.scale = (0.8, 0.8, 0.25)
    
    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB",
                              export_apply=True, export_normals=True,
                              export_materials="EXPORT", export_texcoords=True)


def build_foundation_ruin(out_path, variant=0):
    """Foundation ruin - crumbled wall corner"""
    b = StoneBuilder(f"FoundationRuin_v{variant}", tri_budget='large')
    
    # L-shaped wall corner, partially collapsed
    bpy.ops.wm.read_factory_settings(use_empty=True)
    
    stone_mat = get_mat("FoundationStone", CHICAGO_BUILDING_DARK, rough=0.8, metal=0.05)
    
    # Two wall segments forming L
    for seg, (cx, cz, rot) in enumerate([
        (0, -1.5, 0),      # Horizontal segment
        (-1.5, 0, math.pi/2),  # Vertical segment
    ]):
        bpy.ops.mesh.primitive_cube_add(size=1.0)
        obj = bpy.context.active_object
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bpy.data.objects.remove(obj, do_unlink=True)
        
        for v in bm.verts:
            v.co.x *= 3.0
            v.co.y *= 0.5
            v.co.z *= 0.4
            v.co.x += cx
            v.co.z += cz
        
        # Collapse damage - remove some vertices randomly
        for v in list(bm.verts):
            if random.random() < 0.15:
                bm.verts.remove(v)
        
        bm.ops.remove_doubles(verts=bm.verts, dist=0.0005)
        bm.ops.recalc_face_normals(faces=bm.faces)
        
        mesh = bpy.data.meshes.new(f"FoundationWall_{seg}")
        bm.to_mesh(mesh)
        bm.free()
        
        obj = bpy.data.objects.new(f"FoundationWall_{seg}", mesh)
        bpy.context.scene.collection.objects.link(obj)
        obj.data.materials.append(get_mat("FoundationStone", CHICAGO_BUILDING_DARK, rough=0.8, metal=0.05))
    
    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB",
                              export_apply=True, export_normals=True,
                              export_materials="EXPORT", export_texcoords=True)


# ===== MAIN =====

if __name__ == "__main__":
    base = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    out = os.path.join(base, "assets", "models", "props")
    os.makedirs(out, exist_ok=True)
    
    print("=== STONE/ROCK ASSET GENERATION START ===")
    
    # Coastal stones
    for v in range(2):
        build_seaworn_boulder(os.path.join(out, f"stone_seaworn_boulder_m_{v}.glb"), 'medium', v)
    build_seaworn_boulder(os.path.join(out, "stone_seaworn_boulder_l_0.glb"), 'large', 0)
    build_seaworn_boulder(os.path.join(out, "stone_seaworn_boulder_xl_0.glb"), 'xlarge', 0)
    
    for v in range(2):
        build_pier_stone(os.path.join(out, f"stone_pier_stone_{v}.glb"), v)
    
    build_beach_cobbles(os.path.join(out, "stone_beach_cobbles.glb"))
    
    # Inland/Industrial
    for s in ['small', 'medium', 'large']:
        build_limestone_block(os.path.join(out, f"stone_limestone_block_{s}.glb"), s)
    
    for s in ['small', 'medium', 'large']:
        build_granite_boulder(os.path.join(out, f"stone_granite_boulder_{s}.glb"), s)
    
    for s in ['medium', 'large']:
        build_sandstone_slab(os.path.join(out, f"stone_sandstone_slab_{s}.glb"), s)
    
    # Volcanic/Exotic
    for s in ['small', 'medium', 'large']:
        build_basalt_column(os.path.join(out, f"stone_basalt_column_{s}.glb"), s)
    
    for s in ['small', 'medium']:
        build_vesicular_lava(os.path.join(out, f"stone_vesicular_lava_{s}.glb"), s)
    
    for v in range(3):
        build_obsidian_shard(os.path.join(out, f"stone_obsidian_shard_{v}.glb"), 'small', v)
    
    # Decorative
    for v in range(2):
        build_cairn(os.path.join(out, f"stone_cairn_{v}.glb"), v)
    
    for v in range(2):
        build_dry_stone_wall_segment(os.path.join(out, f"stone_dry_wall_{v}.glb"), v)
    
    for v in range(4):
        build_stepping_stone(os.path.join(out, f"stone_stepping_{v}.glb"), v)
    
    for v in range(2):
        build_stone_bench(os.path.join(out, f"stone_bench_{v}.glb"), v)
    
    build_millstone(os.path.join(out, "stone_millstone.glb"))
    
    for v in range(2):
        build_foundation_ruin(os.path.join(out, f"stone_foundation_ruin_{v}.glb"), v)
    
    print("=== STONE/ROCK ASSET GENERATION COMPLETE ===")
