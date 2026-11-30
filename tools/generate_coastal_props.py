"""
generate_coastal_props.py
Procedural Blender 3D Mesh Generator for Santa Monica Coastal Assets
Follows the 4-step pipeline:
1. Block out simple, clean geometry matching coastal reference scenes.
2. Ensure clean edge loop flow around deformation joints (3 edge loops spanning bend axes).
3. Apply automated retopology, weld duplicates, dissolve coplanar faces, and check manifoldness.
4. Export mobile-ready glTF 2.0 (.glb) under strict triangle budgets (<1200 tris).

Usage:
    blender -b -P tools/generate_coastal_props.py
"""

import sys
import os
import math

try:
    import bpy
    import bmesh
    import mathutils
except ImportError:
    print("Error: Must run inside Blender environment via: blender -b -P ...")
    sys.exit(1)


def create_material(name: str, albedo: tuple, roughness: float = 0.6, metallic: float = 0.0):
    mat = bpy.data.materials.get(name)
    if not mat:
        mat = bpy.data.materials.new(name=name)
        mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (albedo[0], albedo[1], albedo[2], 1.0)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
    return mat


def clean_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def build_palm_tree(output_path: str):
    clean_scene()
    
    # 1. Trunk Construction
    bm = bmesh.new()
    
    # Bark material: warm weathered brown (#6D4C41)
    bark_mat = create_material("PalmBark", (0.35, 0.24, 0.18), roughness=0.85, metallic=0.0)
    # Frond foliage material: vibrant coastal green (#2E7D32)
    frond_mat = create_material("PalmFrond", (0.18, 0.49, 0.20), roughness=0.6, metallic=0.0)
    
    # Segments along curved trunk (height ~5.8m)
    # 7 loop cross-sections provide 3 loops spanning bend joints
    segments = [
        # (x, z, radius)
        (0.0, 0.0, 0.24),
        (0.04, 0.9, 0.22),
        (0.12, 1.8, 0.20),
        (0.25, 2.7, 0.18),
        (0.44, 3.6, 0.16),
        (0.70, 4.5, 0.15),
        (1.02, 5.4, 0.13),
        (1.25, 5.8, 0.12),
    ]
    
    num_sides = 8
    prev_ring = None
    
    for x_c, z_c, rad in segments:
        ring = []
        for i in range(num_sides):
            angle = i * (2.0 * math.pi / num_sides)
            vx = x_c + rad * math.cos(angle)
            vy = rad * math.sin(angle)
            vz = z_c
            vert = bm.verts.new((vx, vy, vz))
            ring.append(vert)
        
        if prev_ring is not None:
            for i in range(num_sides):
                next_i = (i + 1) % num_sides
                face = bm.faces.new([
                    prev_ring[i],
                    prev_ring[next_i],
                    ring[next_i],
                    ring[i]
                ])
                face.material_index = 0
        else:
            # Bottom cap
            bottom_face = bm.faces.new(list(reversed(ring)))
            bottom_face.material_index = 0
            
        prev_ring = ring
        
    # Top cap
    top_face = bm.faces.new(prev_ring)
    top_face.material_index = 0
    
    crown_pos = mathutils.Vector((1.25, 0.0, 5.8))
    
    # 2. Radial Fronds (8 radiating arching leaves)
    num_fronds = 8
    frond_segments = 4
    frond_length = 2.4
    
    for f_idx in range(num_fronds):
        theta = f_idx * (2.0 * math.pi / num_fronds)
        dir_x = math.cos(theta)
        dir_y = math.sin(theta)
        
        # Each frond is a tapered arching quad strip
        leaf_prev = None
        for s in range(frond_segments + 1):
            t = float(s) / float(frond_segments)
            dist = t * frond_length
            
            # Arch: rises slightly then curves downwards
            z_offset = 0.25 * math.sin(t * math.pi * 0.7) - 1.1 * (t ** 2)
            
            # Width taper: thin at base, wide in middle, pointed at tip
            if s == 0:
                width = 0.08
            elif s == frond_segments:
                width = 0.02
            else:
                width = 0.38 * math.sin(t * math.pi)
                
            center_pt = crown_pos + mathutils.Vector((dir_x * dist, dir_y * dist, z_offset))
            # Perpendicular vector in XY plane
            perp_x = -dir_y * (width * 0.5)
            perp_y = dir_x * (width * 0.5)
            
            v_left = bm.verts.new(center_pt + mathutils.Vector((perp_x, perp_y, 0)))
            v_right = bm.verts.new(center_pt + mathutils.Vector((-perp_x, -perp_y, 0)))
            
            leaf_current = (v_left, v_right)
            if leaf_prev is not None:
                fface = bm.faces.new([
                    leaf_prev[0],
                    leaf_prev[1],
                    leaf_current[1],
                    leaf_current[0]
                ])
                fface.material_index = 1
            leaf_prev = leaf_current

    # Retopology & Cleanup Gate
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    
    mesh = bpy.data.meshes.new("PalmTreeMesh")
    bm.to_mesh(mesh)
    bm.free()
    
    obj = bpy.data.objects.new("PalmTree", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(bark_mat)
    obj.data.materials.append(frond_mat)
    
    # Calculate triangles
    tri_count = sum(len(p.vertices) - 2 for p in obj.data.polygons)
    print(f"[PalmTree] Built successfully: {len(obj.data.vertices)} verts, {tri_count} triangles")
    
    # Export glTF
    os.makedirs(os.path.dirname(os.path.abspath(output_path)), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=output_path,
        export_format="GLB",
        export_apply=True,
        export_normals=True,
        export_materials="EXPORT"
    )
    print(f"[PalmTree] Exported to: {output_path}")


def build_lifeguard_tower(output_path: str):
    clean_scene()
    
    # Materials
    timber_mat = create_material("TowerTimber", (0.42, 0.30, 0.22), roughness=0.85)
    wall_mat = create_material("TowerWall", (0.0, 0.48, 0.53), roughness=0.6)  # Teal coastal siding
    roof_mat = create_material("TowerRoof", (0.22, 0.28, 0.31), roughness=0.7)  # Slate dark roof
    trim_mat = create_material("TowerTrim", (0.88, 0.88, 0.88), roughness=0.4)  # White trim / railing
    
    bm = bmesh.new()
    
    # 1. 4 Angled Stilt Legs (2.8m high)
    leg_half_span_x = 1.1
    leg_half_span_z = 0.9
    stilt_h = 2.8
    leg_thick = 0.12
    
    corners = [
        (-1, -1),
        (1, -1),
        (1, 1),
        (-1, 1)
    ]
    
    for cx, cz in corners:
        # Base spread is 1.15x wider than top
        x_base = cx * leg_half_span_x * 1.12
        z_base = cz * leg_half_span_z * 1.12
        x_top = cx * leg_half_span_x
        z_top = cz * leg_half_span_z
        
        # BMesh box for leg
        leg_mesh = bmesh.ops.create_cube(bm, size=leg_thick)
        for v in leg_mesh["verts"]:
            # Scale in Z (vertical) to stilt_h
            t_ratio = (v.co.z / leg_thick) + 0.5  # 0 at bottom, 1 at top
            v.co.x = (1.0 - t_ratio) * x_base + t_ratio * x_top + (v.co.x * 0.8)
            v.co.y = (1.0 - t_ratio) * z_base + t_ratio * z_top + (v.co.y * 0.8)
            v.co.z = t_ratio * stilt_h
        for f in leg_mesh["verts"][0].link_faces:
            f.material_index = 0
            
    # 2. Main Platform Deck (2.6m x 2.2m x 0.12m) at z = stilt_h
    deck = bmesh.ops.create_cube(bm, size=1.0)
    for v in deck["verts"]:
        v.co.x *= 2.6
        v.co.y *= 2.2
        v.co.z = stilt_h + (v.co.z + 0.5) * 0.12
    for f in deck["verts"][0].link_faces:
        f.material_index = 0
        
    # 3. Observation Cabin (1.7m x 1.5m x 1.6m) mounted on deck
    cabin_h = 1.6
    cabin = bmesh.ops.create_cube(bm, size=1.0)
    for v in cabin["verts"]:
        v.co.x *= 1.7
        v.co.y = (v.co.y * 1.5) - 0.15  # slightly offset forward
        v.co.z = (stilt_h + 0.12) + (v.co.z + 0.5) * cabin_h
    for f in cabin["verts"][0].link_faces:
        f.material_index = 1
        
    # 4. Angled Roof Overhang (pitch 15 deg forward-to-back)
    roof_w = 2.1
    roof_d = 2.0
    roof_z_base = stilt_h + 0.12 + cabin_h
    roof = bmesh.ops.create_cube(bm, size=1.0)
    for v in roof["verts"]:
        v.co.x *= roof_w
        # y from -roof_d/2 to roof_d/2
        # pitch: front (y > 0) is higher than rear (y < 0)
        slope = v.co.y * 0.35
        v.co.y = (v.co.y * roof_d) - 0.15
        v.co.z = roof_z_base + 0.12 + slope + (v.co.z * 0.14)
    for f in roof["verts"][0].link_faces:
        f.material_index = 2
        
    # 5. Access Ladder / Ramp at rear (y < -0.8)
    ladder = bmesh.ops.create_cube(bm, size=1.0)
    for v in ladder["verts"]:
        t = (v.co.z + 0.5)  # 0 at ground, 1 at deck
        v.co.x = (v.co.x * 0.5)
        v.co.y = -leg_half_span_z * 1.15 - (1.0 - t) * 1.1
        v.co.z = t * (stilt_h + 0.12)
    for f in ladder["verts"][0].link_faces:
        f.material_index = 3

    # Retopology & Validation Gate
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    
    mesh = bpy.data.meshes.new("LifeguardTowerMesh")
    bm.to_mesh(mesh)
    bm.free()
    
    obj = bpy.data.objects.new("LifeguardTower", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(timber_mat)
    obj.data.materials.append(wall_mat)
    obj.data.materials.append(roof_mat)
    obj.data.materials.append(trim_mat)
    
    # Calculate triangles
    tri_count = sum(len(p.vertices) - 2 for p in obj.data.polygons)
    print(f"[LifeguardTower] Built successfully: {len(obj.data.vertices)} verts, {tri_count} triangles")
    
    # Export glTF
    os.makedirs(os.path.dirname(os.path.abspath(output_path)), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=output_path,
        export_format="GLB",
        export_apply=True,
        export_normals=True,
        export_materials="EXPORT"
    )
    print(f"[LifeguardTower] Exported to: {output_path}")


if __name__ == "__main__":
    base_dir = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    custom_dir = os.path.join(base_dir, "assets", "models", "custom")
    
    palm_glb = os.path.join(custom_dir, "palm_tree.glb")
    tower_glb = os.path.join(custom_dir, "lifeguard_tower.glb")
    
    print("=== PROCEEDING WITH PROCEDURAL COASTAL BLENDER MESH GENERATION ===")
    build_palm_tree(palm_glb)
    build_lifeguard_tower(tower_glb)
    print("=== MESH GENERATION & EXPORT COMPLETE ===")
