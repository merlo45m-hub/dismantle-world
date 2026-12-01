"""
generate_coastal_buildings.py
Premium Santa Monica beach houses and pier Ferris wheel.
Updated with premium Pink Beach House matching reference images.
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

# Premium Pink Beach House Colors (matching Santa Monica references)
PINK_VIBRANT = (0.95, 0.35, 0.55)      # Vibrant coral pink - main walls
PINK_DARK = (0.85, 0.28, 0.48)         # Darker pink - ground floor
PINK_LIGHT = (0.98, 0.65, 0.75)        # Light pink - 3rd floor
PURPLE_TRIM = (0.45, 0.25, 0.65)       # Deep purple trim
PURPLE_DARK = (0.35, 0.20, 0.55)       # Dark purple - roof trim
CHARCOAL_ROOF = (0.18, 0.18, 0.22)     # Dark charcoal roof
CHARCOAL_DOOR = (0.15, 0.15, 0.18)     # Garage/door dark
WHITE_TRIM = (0.96, 0.96, 0.96)        # White trim/quoins
WINDOW_FRAME = (0.98, 0.98, 0.98)      # White window frames
WINDOW_GLASS = (0.15, 0.25, 0.45)      # Dark glass (day)
WINDOW_GLOW = (1.0, 0.9, 0.4)          # Warm yellow glow (night)
RAILING = (0.92, 0.92, 0.92)           # White railing
QUOIN = (0.98, 0.98, 0.98)             # White corner quoins
DOWNSPOUT = PURPLE_DARK                # Purple downspouts

# Other building colors
YELLOW = (0.92, 0.76, 0.30)
CHARCOAL = (0.18, 0.18, 0.21)
ROOF = (0.40, 0.42, 0.46)
WINDOW = (0.98, 0.82, 0.38)
WHITE = (0.92, 0.92, 0.92)
TEAL = (0.10, 0.66, 0.70)

# Materials cache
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

    def tapered_box(self, center, size_bottom, size_top, height, mat, rot_y=0.0):
        """Add a tapered box (frustum) - bottom larger than top"""
        idx = self.mat_index(mat)
        cx, cy, cz = center
        wb, db = size_bottom[0] / 2.0, size_bottom[1] / 2.0
        wt, dt = size_top[0] / 2.0, size_top[1] / 2.0
        
        verts = [
            self.bm.verts.new((cx - wb, cy - db, cz)),      # 0: bottom front left
            self.bm.verts.new((cx + wb, cy - db, cz)),      # 1: bottom front right
            self.bm.verts.new((cx + wb, cy + db, cz)),      # 2: bottom back right
            self.bm.verts.new((cx - wb, cy + db, cz)),      # 3: bottom back left
            self.bm.verts.new((cx - wt, cy - dt, cz + height)), # 4: top front left
            self.bm.verts.new((cx + wt, cy - dt, cz + height)), # 5: top front right
            self.bm.verts.new((cx + wt, cy + dt, cz + height)), # 6: top back right
            self.bm.verts.new((cx - wt, cy + dt, cz + height)), # 7: top back left
        ]
        
        faces = [
            [verts[0], verts[1], verts[2], verts[3]][::-1],  # bottom
            [verts[4], verts[5], verts[6], verts[7]],        # top
            [verts[0], verts[1], verts[5], verts[4]],        # front
            [verts[2], verts[3], verts[7], verts[6]],        # back
            [verts[0], verts[4], verts[7], verts[3]][::-1],  # left
            [verts[1], verts[5], verts[6], verts[2]],        # right
        ]
        for fv in faces:
            face = self.bm.faces.new(fv)
            face.material_index = idx

    def gable_roof(self, center, size, height, mat, ridge_along_x=True):
        idx = self.mat_index(mat)
        cx, cy, cz = center
        w, d = size[0] / 2.0, size[1] / 2.0
        a = [self.bm.verts.new(p) for p in [
            (cx - w, cy - d, cz), (cx + w, cy - d, cz),
            (cx + w, cy + d, cz), (cx - w, cy + d, cz),
            (cx - w, cy, cz + height), (cx + w, cy, cz + height)]]
        if ridge_along_x:
            faces = [
                [a[0], a[1], a[2], a[3]][::-1],
                [a[0], a[1], a[5], a[4]],
                [a[2], a[3], a[4], a[5]],
                [a[0], a[4], a[3]][::-1],
                [a[1], a[2], a[5]],
            ]
        else:
            faces = [
                [a[0], a[1], a[2], a[3]][::-1],
                [a[0], a[1], a[5], a[4]],
                [a[2], a[3], a[4], a[5]],
                [a[0], a[4], a[3]][::-1],
                [a[1], a[2], a[5]],
            ]
        for fv in faces:
            face = self.bm.faces.new(fv)
            face.material_index = idx

    def add_quoins(self, cx, cy, cz, height, width, depth, mat):
        """Add decorative corner quoins (alternating protruding stones)"""
        idx = self.mat_index(mat)
        stone_size = 0.18
        spacing = 0.45
        
        for floor in range(int(height / spacing) + 1):
            z = cz + floor * spacing
            # Four corners
            corners = [
                (cx - width/2 - width/20, cy - depth/2 - depth/20),  # front-left
                (cx + width/2 + width/20, cy - depth/2 - depth/20),  # front-right
                (cx - width/2 - width/20, cy + depth/2 + depth/20),  # back-left
                (cx + width/2 + width/20, cy + depth/2 + depth/20),  # back-right
            ]
            for qx, qy in corners:
                res = bmesh.ops.create_cube(self.bm, size=stone_size)
                for v in res["verts"]:
                    v.co.x += qx
                    v.co.y += qy
                    v.co.z += z
                for f in {f for v in res["verts"] for f in v.link_faces}:
                    f.material_index = idx

    def add_balcony(self, cx, cy, cz, width, depth, railing_h, floor_mat, rail_mat):
        """Add a balcony with railing"""
        # Balcony floor
        self.box((cx, cy + depth/2, cz), (width, 0.08, depth), floor_mat)
        
        # Railing posts and top rail
        post_w = 0.04
        post_spacing = 0.5
        num_posts = int(width / post_spacing) + 1
        
        for i in range(num_posts):
            x = -width/2 + i * post_spacing
            # Front posts
            res = bmesh.ops.create_cube(self.bm, size=post_w)
            for v in res["verts"]:
                v.co.x += x
                v.co.y += depth/2 + 0.02
                v.co.z += cz + railing_h/2
            for f in {f for v in res["verts"] for f in v.link_faces}:
                f.material_index = self.mat_index(rail_mat)
        
        # Top rail
        rail_res = bmesh.ops.create_cube(self.bm, size=1.0)
        for v in rail_res["verts"]:
            v.co.x = v.co.x * (width/2) + cx
            v.co.y = cy + depth/2 + 0.02
            v.co.z = (v.co.z + 0.5) * 0.08 + cz + railing_h
        for f in {f for v in rail_res["verts"] for f in v.link_faces}:
            f.material_index = self.mat_index(rail_mat)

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


def build_premium_pink_beach_house(out_path):
    """Build the premium Pink Beach House matching Santa Monica references."""
    b = Builder("BeachHousePink_Premium")
    
    # Materials
    wall_main = get_mat("PinkMain", PINK_VIBRANT, rough=0.65, metal=0.05)
    wall_dark = get_mat("PinkDark", PINK_DARK, rough=0.65, metal=0.05)
    wall_light = get_mat("PinkLight", PINK_LIGHT, rough=0.6, metal=0.05)
    trim_purple = get_mat("PurpleTrim", PURPLE_TRIM, rough=0.5, metal=0.1)
    trim_purple_dark = get_mat("PurpleDark", PURPLE_DARK, rough=0.5, metal=0.1)
    roof_mat = get_mat("HouseRoof", CHARCOAL_ROOF, rough=0.8, metal=0.1)
    door_mat = get_mat("DoorDark", CHARCOAL_DOOR, rough=0.6, metal=0.15)
    window_frame = get_mat("WindowFrame", WINDOW_FRAME, rough=0.2, metal=0.0)
    window_glass = get_mat("WindowGlass", WINDOW_GLASS, rough=0.05, metal=0.9, emit=0.3)
    window_glow = get_mat("WindowGlow", WINDOW_GLOW, rough=0.1, metal=0.0, emit=2.0)
    quoins_mat = get_mat("Quoins", QUOIN, rough=0.3, metal=0.0)
    railing_mat = get_mat("Railing", RAILING, rough=0.2, metal=0.4)
    balcony_floor = get_mat("BalconyFloor", (0.85, 0.85, 0.82), rough=0.5, metal=0.1)
    downspout_mat = get_mat("Downspout", DOWNSPOUT, rough=0.4, metal=0.3)
    roof_mat = get_mat("Roof", CHARCOAL_ROOF, rough=0.8, metal=0.1)
    
    # Dimensions
    w, d, fh = 3.4, 3.8, 2.1  # Slightly wider/deeper for premium
    base_z = 0.0
    
    # ===== GROUND FLOOR (Darker pink base) =====
    b.tapered_box((0, 0, fh/2), (w, d), (w*0.95, d*0.95), fh, wall_dark)
    
    # Foundation
    b.box((0, 0, 0.15), (w*1.05, d*1.05, 0.3), get_mat("Foundation", (0.25, 0.25, 0.28)))
    
    # Two garage doors (side by side)
    garage_w = 1.3
    garage_h = 1.7
    garage_z = garage_h / 2
    for gx in [-0.8, 0.8]:  # Two garage doors centered
        # Garage door
        door = bmesh.ops.create_cube(b.bm, size=1.0)
        for v in door["verts"]:
            v.co.x = v.co.x * (garage_w/2) + gx
            v.co.y = v.co.y * (garage_w/4) + d/2 + 0.03
            v.co.z = (v.co.z + 0.5) * garage_h + garage_z
        for f in {f for v in door["verts"] for f in v.link_faces}:
            f.material_index = b.mat_index(door_mat)
        
        # Garage door trim
        trim_w = 0.06
        for tx in [gx - garage_w/2 - trim_w/2, gx + garage_w/2 + trim_w/2]:
            trim = bmesh.ops.create_cube(b.bm, size=trim_w)
            for v in trim["verts"]:
                v.co.x += tx
                v.co.y = v.co.y * (garage_w/2) + d/2 + 0.02
                v.co.z = (v.co.z + 0.5) * (garage_h + 0.15) + garage_z - 0.075
            for f in {f for v in trim["verts"] for f in v.link_faces}:
                f.material_index = b.mat_index(get_mat("GarageTrim", WHITE_TRIM, rough=0.2))
        
        # Garage door panels (horizontal lines)
        for py in [garage_h * 0.25, garage_h * 0.5, garage_h * 0.75]:
            panel = bmesh.ops.create_cube(b.bm, size=1.0)
            for v in panel["verts"]:
                v.co.x = v.co.x * (garage_w * 0.9) + gx
                v.co.y = v.co.y * 0.02 + d/2 + 0.03
                v.co.z = v.co.z * 0.015 + garage_z + py
            for f in {f for v in panel["verts"] for f in v.link_faces}:
                f.material_index = b.mat_index(get_mat("PanelLine", (0.1, 0.1, 0.12)))
    
    # Ground floor windows (beside garage doors)
    for wx in [-1.9, 1.9]:
        win = bmesh.ops.create_cube(b.bm, size=1.0)
        for v in win["verts"]:
            v.co.x = v.co.x * 0.75 + wx
            v.co.y = v.co.y * 0.04 + d/2 + 0.03
            v.co.z = (v.co.z + 0.5) * 1.4 + 0.7
        for f in {f for v in win["verts"] for f in v.link_faces}:
            f.material_index = b.mat_index(window_glass)
        
        # Window frame
        frame_w = 0.05
        for tx in [wx - 0.75/2 - frame_w/2, wx + 0.75/2 + frame_w/2]:
            frm = bmesh.ops.create_cube(b.bm, size=frame_w)
            for v in frm["verts"]:
                v.co.x += tx
                v.co.y = v.co.y * 0.04 + d/2 + 0.03
                v.co.z = (v.co.z + 0.5) * 1.5 + 0.7
            for f in {f for v in frm["verts"] for f in v.link_faces}:
                f.material_index = b.mat_index(window_frame)
    
    # Front door (centered)
    door_w, door_h = 0.9, 1.8
    door = bmesh.ops.create_cube(b.bm, size=1.0)
    for v in door["verts"]:
        v.co.x = v.co.x * door_w
        v.co.y = v.co.y * 0.06 + d/2 + 0.03
        v.co.z = (v.co.z + 0.5) * door_h
    for f in {f for v in door["verts"] for f in v.link_faces}:
        f.material_index = b.mat_index(door_mat)
    
    # Corner quoins (ground floor)
    b.add_quoins(0, 0, fh/2, fh, w, d, quoins_mat)
    
    # ===== 2ND FLOOR (Main pink with purple trim) =====
    floor2_z = fh
    # Wall with slight shrink
    shrink2 = 0.92
    b.tapered_box((0, 0, floor2_z + fh/2), (w*shrink2, d*shrink2), (w*shrink2, d*shrink2), fh, wall_main)
    
    # Purple trim band between 1st and 2nd floor
    b.box((0, 0, floor2_z - 0.05), (w*1.02, d*1.02, 0.1), trim_purple)
    
    # 2nd floor windows (6-over-6 double-hung)
    for i, wx in enumerate([-1.2, -0.4, 0.4, 1.2]):
        win_z = floor2_z + 1.0
        # Window sash
        win = bmesh.ops.create_cube(b.bm, size=1.0)
        for v in win["verts"]:
            v.co.x = v.co.x * 0.5 + wx
            v.co.y = v.co.y * 0.04 + d/2 * 0.92 + 0.03
            v.co.z = (v.co.z + 0.5) * 1.1 + floor2_z + 0.4
        for f in {f for v in win["verts"] for f in v.link_faces}:
            f.material_index = b.mat_index(window_glass)
        
        # Window frame
        frame_w = 0.04
        for tx in [wx - 0.55/2 - frame_w/2, wx + 0.55/2 + frame_w/2]:
            frm = bmesh.ops.create_cube(b.bm, size=frame_w)
            for v in frm["verts"]:
                v.co.x += tx
                v.co.y = v.co.y * 0.04 + d/2 * 0.92 + 0.03
                v.co.z = (v.co.z + 0.5) * 1.2 + floor2_z + 0.2
            for f in {f for v in frm["verts"] for f in v.link_faces}:
                f.material_index = b.mat_index(window_frame)
        
        # Window sill
        sill = bmesh.ops.create_cube(b.bm, size=1.0)
        for v in sill["verts"]:
            v.co.x = v.co.x * 0.65 + wx
            v.co.y = v.co.y * 0.03 + d/2 * 0.92 + 0.04
            v.co.z = floor2_z + 0.2
        for f in {f for v in sill["verts"] for f in v.link_faces}:
            f.material_index = b.mat_index(window_frame)
    
    # Full-width front balcony (2nd floor)
    balcony_w = w * 0.95
    balcony_d = 0.9
    b.add_balcony(0, d/2 * 0.92, floor2_z + 0.1, balcony_w, balcony_d, 1.0, 
                  balcony_floor, railing_mat)
    
    # Purple trim band between 2nd and 3rd floor
    b.box((0, 0, floor2_z + fh - 0.05), (w*shrink2*1.02, d*shrink2*1.02, 0.1), trim_purple)
    
    # Corner quoins (2nd floor)
    b.add_quoins(0, 0, floor2_z + fh/2, fh, w*shrink2, d*shrink2, quoins_mat)
    
    # ===== 3RD FLOOR (Lighter pink with white trim) =====
    floor3_z = floor2_z + fh
    shrink3 = 0.85
    b.tapered_box((0, 0, floor3_z + fh/2), (w*shrink3, d*shrink3), (w*shrink3, d*shrink3), fh, wall_light)
    
    # Purple trim band
    b.box((0, 0, floor3_z - 0.05), (w*shrink3*1.02, d*shrink3*1.02, 0.1), trim_purple)
    
    # 3rd floor windows (casement 4-over-4)
    for i, wx in enumerate([-1.0, 0.0, 1.0]):
        win_z = floor3_z + 1.0
        win = bmesh.ops.create_cube(b.bm, size=1.0)
        for v in win["verts"]:
            v.co.x = v.co.x * 0.55 + wx
            v.co.y = v.co.y * 0.04 + d/2 * 0.85 + 0.03
            v.co.z = (v.co.z + 0.5) * 1.1 + floor3_z + 0.3
        for f in {f for v in win["verts"] for f in v.link_faces}:
            f.material_index = b.mat_index(window_glow)  # Emissive glow
        
        # Frame
        frame_w = 0.04
        for tx in [wx - 0.6/2 - 0.04/2, wx + 0.6/2 + 0.04/2]:
            frm = bmesh.ops.create_cube(b.bm, size=0.04)
            for v in frm["verts"]:
                v.co.x += tx
                v.co.y = v.co.y * 0.04 + d/2 * 0.85 + 0.03
                v.co.z = (v.co.z + 0.5) * 1.2 + floor3_z + 0.3
            for f in {f for v in frm["verts"] for f in v.link_faces}:
                f.material_index = b.mat_index(window_frame)
    
    # Juliet balcony (3rd floor, centered)
    b.add_balcony(0, d/2 * 0.85 + 0.1, floor3_z + 0.1, 1.6, 0.6, 1.0,
                  balcony_floor, railing_mat)
    
    # Purple trim band before roof
    b.box((0, 0, floor3_z + fh - 0.05), (w*shrink3*1.02, d*shrink3*1.02, 0.1), trim_purple_dark)
    
    # ===== ATTIC / DORMER WINDOWS =====
    attic_z = floor3_z + fh
    # Dormer windows (front and back)
    for dz in [-d*0.3, d*0.3]:
        dormer = bmesh.ops.create_cube(b.bm, size=1.0)
        for v in dormer["verts"]:
            v.co.x = v.co.x * 0.8
            v.co.y = v.co.y * 0.6 + dz
            v.co.z = (v.co.z + 0.5) * 1.2 + attic_z + 0.6
        for f in {f for v in dormer["verts"] for f in v.link_faces}:
            f.material_index = b.mat_index(window_glow)
        
        # Dormer roof (small gable)
        b.gable_roof((0, dz, attic_z + 1.2), (1.2, 0.8), 0.6, trim_purple_dark)
    
    # ===== ROOF =====
    roof_base = attic_z + 0.5
    b.gable_roof((0, 0, roof_base), (w*1.1, d*1.1), 1.3, roof_mat)
    
    # Roof overhang with exposed rafter tails (purple)
    rafter_spacing = 0.35
    for i in range(int(w*1.1 / rafter_spacing) + 1):
        x = -w*1.1/2 + i * rafter_spacing
        rafter = bmesh.ops.create_cube(b.bm, size=1.0)
        for v in rafter["verts"]:
            v.co.x = x
            v.co.y = v.co.y * (d*1.1/2 + 0.2) + 0.1
            v.co.z = (v.co.z + 0.5) * 0.1 + roof_base + 0.15
        for f in {f for v in rafter["verts"] for f in v.link_faces}:
            f.material_index = b.mat_index(trim_purple_dark)
    
    # Downspouts (purple) at corners
    for cx, cy in [(-w*0.5, -d*0.5), (w*0.5, -d*0.5), (-w*0.5, d*0.5), (w*0.5, d*0.5)]:
        spout = bmesh.ops.create_cube(b.bm, size=1.0)
        for v in spout["verts"]:
            v.co.x = v.co.x * 0.06 + cx
            v.co.y = v.co.y * 0.06 + cy
            v.co.z = (v.co.z + 0.5) * (roof_base + 0.5)
        for f in {f for v in spout["verts"] for f in v.link_faces}:
            f.material_index = b.mat_index(downspout_mat)
    
    # House numbers near front door
    nums = get_mat("HouseNum", (0.9, 0.7, 0.2), rough=0.3, metal=0.5, emit=0.5)
    num_plate = bmesh.ops.create_cube(b.bm, size=1.0)
    for v in num_plate["verts"]:
        v.co.x = v.co.x * 0.25
        v.co.y = v.co.y * 0.03 + d/2 + 0.04
        v.co.z = 1.4
    for f in {f for v in num_plate["verts"] for f in v.link_faces}:
        f.material_index = b.mat_index(nums)
    
    # Window corner quoins
    b.add_quoins(0, 0, fh/2, fh*3, w, d, quoins_mat)
    
    b.finish(out_path)


def build_house(out_path, name, wall_color, trim_color, floors, door_color):
    """Legacy simple house builder (for yellow/dark houses)"""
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
    for sx in (-1, 1):
        b.box((sx * 1.2, 0, hub_z / 2), (0.25, 0.25, hub_z + 0.4), frame)
    b.box((0, 0, hub_z), (0.6, 0.6, 0.6), frame)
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
    os.makedirs(out, exist_ok=True)
    
    # Premium Pink Beach House
    build_premium_pink_beach_house(os.path.join(out, "beach_house_pink.glb"))
    
    # Legacy houses (keep for compatibility)
    build_house(os.path.join(out, "beach_house_yellow.glb"), "BeachHouseYellow", YELLOW, WHITE, 2, ROOF)
    build_house(os.path.join(out, "beach_house_dark.glb"), "BeachHouseDark", CHARCOAL, ROOF, 3, CHARCOAL)
    build_ferris_wheel(os.path.join(out, "ferris_wheel.glb"))
    
    print("=== PREMIUM BUILDINGS EXPORTED ===")
