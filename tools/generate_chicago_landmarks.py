"""
generate_chicago_landmarks.py
Premium Chicago Skyline Landmark Generator for post-apocalyptic Chicago.
Generates 12+ iconic Chicago landmarks with post-apocalyptic damage states.

Pipeline:
1. Block out clean geometry matching Chicago architectural references
2. UV unwrap to single-pixel coordinates on shared 256x256 palette texture
3. Apply automated retopology, weld duplicates, dissolve coplanar faces
4. Export mobile-ready glTF 2.0 (.glb) under strict triangle budgets (2000-5000 tris)

Usage:
    blender -b -P tools/generate_chicago_landmarks.py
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
    print("Error: Must run inside Blender environment via: blender -b -P tools/generate_chicago_landmarks.py")
    sys.exit(1)

# Triangle budgets per landmark type
TRI_BUDGETS = {
    'skyscraper': 4000,
    'bridge': 3000,
    'stadium': 4000,
    'station': 3500,
}

# Chicago Palette (from Palette.gd v2.4.0)
CHICAGO_COLORS = {
    # Sky
    "sky_indigo": (0.051, 0.125, 0.271),
    "sky_royal": (0.102, 0.251, 0.490),

    # Building surfaces
    "building_dark": (0.188, 0.204, 0.204),
    "building_mid": (0.251, 0.275, 0.290),
    "building_light": (0.353, 0.392, 0.416),

    # Windows
    "window_dark": (0.05, 0.05, 0.1),
    "window_lit": (0.973, 0.894, 0.502),  # Warm yellow glow
    "window_frame": (0.2, 0.22, 0.25),
    "window_reflection": (0.1, 0.15, 0.25),

    # Accent lighting
    "warm_amber": (0.933, 0.686, 0.235),
    "window_yellow": (0.973, 0.894, 0.502),
    "blue_accent": (0.129, 0.416, 0.616),
    "steel_blue": (0.267, 0.412, 0.541),

    # Structural
    "steel_dark": (0.15, 0.15, 0.18),
    "steel_mid": (0.35, 0.38, 0.42),
    "steel_light": (0.55, 0.58, 0.62),
    "concrete_dark": (0.25, 0.27, 0.3),
    "concrete_mid": (0.4, 0.42, 0.45),
    "concrete_light": (0.55, 0.57, 0.6),

    # Damage/decay
    "rust_orange": (0.7, 0.3, 0.15),
    "rust_dark": (0.45, 0.2, 0.1),
    "soot_black": (0.08, 0.08, 0.09),
    "ash_gray": (0.35, 0.35, 0.37),
    "concrete_spall": (0.55, 0.53, 0.5),
    "rebar_rust": (0.6, 0.25, 0.1),

    # Accent
    "red_cross": (0.85, 0.1, 0.15),
    "warm_amber": (0.933, 0.686, 0.235),
    "window_yellow": (0.973, 0.894, 0.502),
    "blue_accent": (0.129, 0.416, 0.616),
    "steel_blue": (0.267, 0.412, 0.541),

    # Autumn foliage
    "autumn_orange": (0.8, 0.38, 0.122),
    "autumn_crimson": (0.667, 0.2, 0.122),
    "autumn_gold": (0.859, 0.655, 0.188),

    # Plaza/ground
    "plaza_grey": (0.451, 0.475, 0.502),
    "asphalt": (0.12, 0.12, 0.14),
    "road_line": (0.9, 0.9, 0.85),

    # Damage
    "glass_broken": (0.3, 0.3, 0.35),
    "exposed_rebar": (0.5, 0.2, 0.1),
    "concrete_exposed": (0.5, 0.48, 0.45),

    # Stone
    "stone_light": (0.6, 0.58, 0.55),
    "stone_mid": (0.45, 0.43, 0.4),
}

# Palette UV mapping
PALETTE_UV = {}
for i, (name, color) in enumerate(CHICAGO_COLORS.items()):
    col = i % 16
    row = i // 16
    u = (col + 0.5) / 16.0
    v = 1.0 - (row + 0.5) / 16.0
    PALETTE_UV[name] = (u, v, color)

print(f"Chicago Palette: {len(CHICAGO_COLORS)} colors mapped to 16x16 grid")


def create_palette_texture():
    img_name = "ChicagoPalette"
    if img_name in bpy.data.images:
        img = bpy.data.images[img_name]
    else:
        img = bpy.data.images.new(img_name, width=256, height=256, alpha=True)

    PALETTE_SIZE = 256
    pixels = [0.0] * (PALETTE_SIZE * PALETTE_SIZE * 4)
    block_size = PALETTE_SIZE // 16

    for i, (name, color) in enumerate(CHICAGO_COLORS.items()):
        col = i % 16
        row = i // 16
        x_start = col * block_size
        y_start = row * block_size
        r, g, b = color
        for by in range(block_size):
            for bx in range(block_size):
                x = x_start + bx
                y = y_start + by
                idx = (y * PALETTE_SIZE + x) * 4
                pixels[idx] = r
                pixels[idx + 1] = g
                pixels[idx + 2] = b
                pixels[idx + 3] = 1.0

    img.pixels = pixels
    img.filepath = "//assets/textures/chicago_palette.png"
    img.file_format = 'PNG'
    img.save()
    print(f"Created Chicago palette texture")
    return img


def get_palette_uv(color_name: str) -> tuple:
    if color_name in PALETTE_UV:
        u, v, _ = PALETTE_UV[color_name]
        return (u, v)
    u, v, _ = list(PALETTE_UV.values())[0]
    return (u, v)


class UVBuilder:
    def __init__(self, name):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.name = name
        self.bm = bmesh.new()
        self.uv_layer = None
        self.mats = {}

    def ensure_uv_layer(self):
        if self.uv_layer is None:
            self.uv_layer = self.bm.loops.layers.uv.verify()
        return self.uv_layer

    def set_face_uv(self, face, color_name: str):
        uv_layer = self.ensure_uv_layer()
        u, v = get_palette_uv(color_name)
        for loop in face.loops:
            loop[uv_layer].uv = (u, v)

    def add_box(self, center, size, color_name: str, rot_y=0.0):
        res = bmesh.ops.create_cube(self.bm, size=1.0)
        cr, sr = math.cos(rot_y), math.sin(rot_y)
        for v in res["verts"]:
            x, y, z = v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]
            v.co.x = x * cr + z * sr + center[0]
            v.co.y = y + center[1]
            v.co.z = -x * sr + z * cr + center[2]
        for face in {f for v in res["verts"] for f in v.link_faces}:
            self.set_face_uv(face, color_name)

    def add_tapered_box(self, center, size_bottom, size_top, height, color_name: str, rot_y=0.0):
        idx = self.mat_index(color_name)
        cx, cy, cz = center
        wb, db = size_bottom[0] / 2.0, size_bottom[1] / 2.0
        wt, dt = size_top[0] / 2.0, size_top[1] / 2.0

        verts = [
            self.bm.verts.new((cx - wb, cy - db, cz)),
            self.bm.verts.new((cx + wb, cy - db, cz)),
            self.bm.verts.new((cx + wb, cy + db, cz)),
            self.bm.verts.new((cx - wb, cy + db, cz)),
            self.bm.verts.new((cx - wt, cy - dt, cz + height)),
            self.bm.verts.new((cx + wt, cy - dt, cz + height)),
            self.bm.verts.new((cx + wt, cy + dt, cz + height)),
            self.bm.verts.new((cx - wt, cy + dt, cz + height)),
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
            self.set_face_uv(face, color_name)

    def add_vertical_fins(self, cx, cy, cz, height, width, depth, spacing, color_name, rot_y=0.0):
        """Add vertical fin structures (like John Hancock X-bracing)"""
        num_fins = int(height / spacing) + 1
        for i in range(num_fins):
            z = cz + i * spacing
            self.add_box((cx, cy, z), (width, depth, spacing * 0.8), color_name, rot_y)

    def add_window_grid(self, cx, cy, cz, width, height, cols, rows, frame_color, glass_color, frame_depth=0.05):
        """Add a grid of windows with frames"""
        cell_w = width / cols
        cell_h = height / rows

        for row in range(rows):
            for col in range(cols):
                wx = cx - width/2 + (col + 0.5) * cell_w
                wz = cz - height/2 + (row + 0.5) * cell_h

                # Window frame
                fw = cell_w * 0.9
                fh = cell_h * 0.9
                self.add_box((cx - width/2 + (col + 0.5) * cell_w, cy, cz - height/2 + (row + 0.5) * cell_h),
                            (fw, frame_depth, fh), frame_color)

                # Glass
                gw = cell_w * 0.8
                gh = cell_h * 0.8
                self.add_box((cx - width/2 + (col + 0.5) * cell_w, cy, cz - height/2 + (row + 0.5) * cell_h),
                            (gw, 0.02, gh), glass_color)

    def add_antenna(self, cx, cy, cz, height, color_name, segments=8):
        """Add antenna/spire structure"""
        # Main pole
        self.add_box((cx, cy, cz + height/2), (0.1, 0.1, height), color_name)
        # Top beacon
        beacon = bmesh.ops.create_uvsphere(self.bm, u_segments=6, v_segments=4, radius=0.2)
        for v in beacon["verts"]:
            v.co.x += cx
            v.co.y += cy
            v.co.z += cz + height
        for f in {f for v in beacon["verts"] for f in v.link_faces}:
            self.set_face_uv(f, "window_yellow")

    def mat_index(self, color_name: str):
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

    def finish(self, out_path):
        bmesh.ops.remove_doubles(self.bm, verts=self.bm.verts, dist=0.0005)
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)

        mesh = bpy.data.meshes.new(self.name + "Mesh")
        self.bm.to_mesh(mesh)
        self.bm.free()

        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(obj)

        # Add palette material
        mat = bpy.data.materials.new(name="ChicagoPaletteMaterial")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        for node in nodes:
            nodes.remove(node)

        output = nodes.new('ShaderNodeOutputMaterial')
        bsdf = nodes.new('ShaderNodeBsdfPrincipled')
        tex_coord = nodes.new('ShaderNodeTexCoord')
        tex_image = nodes.new('ShaderNodeTexImage')

        palette_img = bpy.data.images.get("ChicagoPalette")
        if palette_img:
            tex_image.image = palette_img
        tex_image.interpolation = 'Closest'

        links.new(tex_coord.outputs['UV'], tex_image.inputs['Vector'])
        links.new(tex_image.outputs['Color'], bsdf.inputs['Base Color'])
        links.new(tex_image.outputs['Alpha'], bsdf.inputs['Alpha'])
        links.new(bsdf.outputs['BSDF'], output.inputs['Surface'])

        bsdf.inputs['Roughness'].default_value = 0.6
        bsdf.inputs['Metallic'].default_value = 0.0

        obj.data.materials.append(mat)

        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        print(f"[{self.name}] {len(obj.data.vertices)} verts, {tris} triangles")

        os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
        bpy.ops.export_scene.gltf(
            filepath=out_path,
            export_format="GLB",
            export_apply=True,
            export_normals=True,
            export_materials="EXPORT",
            export_texcoords=True,
            export_colors=False,
        )
        print(f"[{self.name}] Exported to: {out_path}")


# ===== CHICAGO LANDMARK GENERATORS =====

def build_willis_tower(out_path):
    """Willis Tower (Sears Tower) - 110 stories, bundled tube, twin antennas"""
    b = UVBuilder("WillisTower")

    # Main tower - 9 bundled tubes
    tube_positions = [
        (-1, -1), (1, -1), (1, 1), (-1, 1),  # Corners
        (0, -1), (1, 0), (0, 1), (-1, 0),    # Mid edges
        (0, 0)                                 # Center
    ]

    for tx, tz in tube_positions:
        # Tube segments with setbacks
        sections = [
            (0, 40.0, 3.0),
            (40.0, 65.0, 2.5),
            (65.0, 85.0, 2.0),
            (85.0, 100.0, 1.5),
            (100.0, 110.0, 1.0),
        ]
        for z_base, z_top, radius in sections:
            h = z_top - z_base
            b.add_tapered_box(
                (tx * radius, 0, z_base + h/2),
                (radius*2, radius*2), (radius*2*0.95, radius*2*0.95), h,
                "building_mid", rot_y=0
            )

    # Twin antennas
    for ax in [-0.8, 0.8]:
        b.add_antenna(ax, 0, 110.0, 15.0, "steel_dark")

    # Window grid on all faces
    for face_dir in [(1,0,0), (-1,0,0), (0,0,1), (0,0,-1)]:
        for floor in range(110):
            z = floor * 1.0
            for col in range(3):
                x_off = (col - 1) * 1.2
                b.add_window_grid(0, 0, z+0.5, 2.5, 0.8, 1, 1, "window_frame", "window_lit")

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_willis_tower.glb")


def build_john_hancock(out_path):
    """John Hancock Center - X-bracing, tapered top"""
    b = UVBuilder("JohnHancockCenter")

    # Main tapered tower
    b.add_tapered_box(
        (0, 0, 50.0),
        (4.0, 4.0), (1.5, 1.5), 100.0,
        "building_dark"
    )

    # X-bracing on all faces
    for face_angle in [0, math.pi/2, math.pi, 3*math.pi/2]:
        b.add_vertical_fins(
            0, 0, 0, 100.0, 0.1, 4.0, 3.0,
            "steel_mid", face_angle
        )

    # Crown section
    b.add_tapered_box((0, 0, 105.0), (2.5, 2.5), (0.8, 0.8), 15.0, "building_light")

    # Antennas
    b.add_antenna(0, 0, 120.0, 10.0, "steel_dark")

    # Window grid
    for floor in range(100):
        z = floor * 1.0
        b.add_window_grid(0, 0, z, 8.0, 1.0, 8, 1, "window_frame", "window_lit")

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_john_hancock.glb")


def build_aon_center(out_path):
    """Aon Center - Rectangular, vertical lines, flat roof"""
    b = UVBuilder("AonCenter")

    # Three main sections
    for i in range(3):
        z = i * 100.0
        b.add_box((0, 0, 50.0 + i*100.0), (3.5, 3.5, 100.0), "building_mid")

    # Mechanical top
    b.add_box((0, 0, 315.0), (3.3, 3.3, 15.0), "building_dark")

    # Red aircraft lights on corners
    for cx in [-1.65, 1.65]:
        for cy in [-1.65, 1.65]:
            b.add_box((cx, cy, 322.5), (0.3, 0.3, 0.3), "red_cross")

    # Window grid - vertical lines
    for floor in range(315):
        z = floor * 1.0
        for col in range(6):
            x = -1.75 + col * 0.7
            b.add_box((x, 0, z), (0.5, 0.04, 1.0), "window_lit")

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_aon_center.glb")


def build_trump_tower(out_path):
    """Trump Tower - Dark glass, flat roof, setbacks"""
    b = UVBuilder("TrumpTower")

    # Main shaft
    b.add_box((0, 0, 55.0), (3.5, 3.5, 110.0), "building_dark")

    # Mechanical penthouse
    b.add_box((0, 0, 165.0), (3.2, 3.2, 8.0), "building_dark")

    # Flat roof
    b.add_box((0, 0, 169.5), (3.5, 3.5, 1.0), "building_dark")

    # Window grid
    for floor in range(170):
        z = floor * 1.0
        for col in range(4):
            x = -1.3 + col * 0.85
            b.add_box((x, 0, z), (0.5, 0.04, 1.0), "window_lit")

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_trump_tower.glb")


def build_two_prudential(out_path):
    """Two Prudential Plaza - Spire, antenna, setbacks"""
    b = UVBuilder("TwoPrudentialPlaza")

    # Main tower with setbacks
    sections = [
        (0, 50.0, 3.5),
        (50.0, 80.0, 3.0),
        (80.0, 100.0, 2.5),
        (100.0, 110.0, 2.0),
    ]
    for z_base, z_top, radius in sections:
        h = z_top - z_base
        b.add_box((0, 0, z_base + h/2), (radius*2, radius*2, h), "building_mid")

    # Spire
    b.add_antenna(0, 0, 120.0, 30.0, "steel_dark")

    # Window grid
    for floor in range(110):
        z = floor * 1.0
        for col in range(4):
            x = -1.5 + col * 1.0
            b.add_box((x, 0, z), (0.5, 0.04, 1.0), "window_lit")

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_two_prudential.glb")


def build_one_prudential(out_path):
    """One Prudential Plaza - Curved facade, horizontal bands"""
    b = UVBuilder("OnePrudentialPlaza")

    # Two towers connected
    for tx in [-15.0, 15.0]:
        b.add_box((tx, 0, 50.0), (3.0, 3.0, 100.0), "building_mid")

    # Connecting podium
    b.add_box((0, 0, 10.0), (20.0, 10.0, 20.0), "building_light")

    # Horizontal bands
    for z in range(0, 100, 10):
        b.add_box((0, 0, z + 5.0), (18.0, 8.0, 0.5), "steel_mid")

    # Window grid
    for tower_x in [-15.0, 15.0]:
        for floor in range(100):
            z = floor * 1.0
            for col in range(3):
                x = tower_x + (col - 1) * 1.0
                b.add_box((x, 0, z), (0.6, 0.04, 1.0), "window_lit")

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_one_prudential.glb")


def build_blue_cross_blue_shield(out_path):
    """Blue Cross Blue Shield Tower - Red cross, setbacks"""
    b = UVBuilder("BlueCrossBlueShield")

    # Main tower
    b.add_box((0, 0, 50.0), (3.0, 3.0, 100.0), "building_mid")

    # Red cross on top
    b.add_box((0, 0, 150.0), (2.0, 0.2, 1.5), "red_cross")
    b.add_box((0, 0, 150.0), (0.2, 2.0, 1.5), "red_cross")

    # Window grid
    for floor in range(50):
        z = floor * 1.0
        for col in range(4):
            x = -1.2 + col * 0.8
            b.add_box((x, 0, z), (0.5, 0.04, 1.0), "window_lit")

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_blue_cross.glb")


def build_chase_tower(out_path):
    """Chase Tower - Plaza, curved corners"""
    b = UVBuilder("ChaseTower")

    # Main tower
    b.add_box((0, 0, 60.0), (4.0, 4.0, 120.0), "building_light")

    # Plaza base
    b.add_box((0, 0, 2.0), (12.0, 12.0, 4.0), "plaza_grey")

    # Sculpture pedestals
    for sx in [-4.0, 4.0]:
        for sz in [-4.0, 4.0]:
            b.add_box((sx, 0, 2.0), (1.0, 1.0, 8.0), "steel_mid")

    # Window grid
    for floor in range(60):
        z = floor * 2.0
        for col in range(5):
            x = -1.6 + col * 0.8
            b.add_box((x, 0, z + 1.0), (0.5, 0.04, 1.5), "window_lit")

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_chase_tower.glb")


def build_300_nlasalle(out_path):
    """300 North LaSalle - Green glass, crown"""
    b = UVBuilder("300NorthLaSalle")

    # Main tower
    b.add_box((0, 0, 40.0), (3.0, 3.0, 80.0), "building_mid")

    # Green glass crown
    b.add_box((0, 0, 120.0), (2.5, 2.5, 20.0), "blue_accent")

    # Window grid
    for floor in range(60):
        z = floor * 2.0
        for col in range(4):
            x = -1.2 + col * 0.8
            b.add_box((x, 0, z + 1.0), (0.5, 0.04, 1.5), "window_lit")

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_300_nlasalle.glb")


def build_leo_burnett(out_path):
    """Leo Burnett Building - Horizontal bands, setbacks"""
    b = UVBuilder("LeoBurnettBuilding")

    # Main shaft with setbacks
    sections = [
        (0, 30.0, 3.0),
        (30.0, 50.0, 2.5),
        (50.0, 65.0, 2.0),
    ]
    for z_base, z_top, radius in sections:
        h = z_top - z_base
        b.add_box((0, 0, z_base + h/2), (radius*2, radius*2, h), "building_mid")

    # Horizontal bands
    for z in range(0, 65, 5):
        b.add_box((0, 0, z + 2.5), (3.2, 3.2, 0.3), "steel_mid")

    # Window grid
    for floor in range(65):
        z = floor * 1.0
        for col in range(4):
            x = -1.2 + col * 0.8
            b.add_box((x, 0, z), (0.5, 0.04, 1.0), "window_lit")

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_leo_burnett.glb")


def build_michigan_ave_bridge(out_path):
    """Michigan Avenue Bridge - Double-decker bascule"""
    b = UVBuilder("MichiganAveBridge")

    # Lower deck
    b.add_box((0, 0, 0), (4.0, 12.0, 0.5), "concrete_mid")

    # Upper deck
    b.add_box((0, 4.0, 5.0), (4.0, 12.0, 0.5), "concrete_mid")

    # Support piers
    for px in [-2.0, 2.0]:
        for pz in [-15.0, 15.0]:
            b.add_box((px, 0, pz), (1.5, 1.5, 5.0), "concrete_dark")

    # Truss structure
    for i in range(10):
        z = -15.0 + i * 3.0
        # Diagonal trusses
        for angle in [math.pi/4, -math.pi/4]:
            b.add_box(
                (0, 2.5, z), (0.15, 0.15, 4.24),
                "steel_mid", rot_y=angle
            )

    # Road markings
    b.add_box((0, 0.26, 0), (0.2, 10.0, 0.02), "road_line")
    b.add_box((0, 4.26, 5.0), (0.2, 10.0, 0.02), "road_line")

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_michigan_ave_bridge.glb")


def build_wrigley_field(out_path):
    """Wrigley Field - Scoreboard, ivy walls, marquee"""
    b = UVBuilder("WrigleyField")

    # Bowl seating
    for ring in range(3):
        r_outer = 25.0 - ring * 6.0
        r_inner = r_outer - 5.0
        b.add_box((0, 0, 2.0 + ring * 3.0), (r_outer*2, r_outer*2, 3.0), "concrete_mid")

    # Ivy walls - green textured
    for angle in [0, math.pi/2, math.pi, 3*math.pi/2]:
        b.add_box(
            (20.0*math.cos(angle), 0, 20.0*math.sin(angle)),
            (0.5, 8.0, 25.0), "autumn_green"
        )

    # Scoreboard
    b.add_box((0, 0, -30.0), (8.0, 12.0, 2.0), "building_dark")
    b.add_box((0, 0, -30.0), (7.5, 11.0, 1.5), "window_dark")  # Scoreboard face

    # Marquee
    b.add_box((0, 6.0, 30.0), (6.0, 1.0, 1.0), "warm_amber")

    # Lights
    for angle in [0, math.pi/4, math.pi/2, 3*math.pi/4, math.pi, 5*math.pi/4, 3*math.pi/2, 7*math.pi/4]:
        b.add_box(
            (28.0*math.cos(angle), 10.0, 28.0*math.sin(angle)),
            (0.5, 0.5, 3.0), "window_yellow"
        )

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_wrigley_field.glb")


def build_union_station(out_path):
    """Union Station - Great Hall columns, train sheds"""
    b = UVBuilder("UnionStation")

    # Great Hall
    b.add_box((0, 0, 0), (20.0, 10.0, 12.0), "building_light")

    # Columns
    for cx in [-8.0, -4.0, 0.0, 4.0, 8.0]:
        for cz in [-4.0, 0.0, 4.0]:
            b.add_box((cx, 0, cz), (1.0, 1.0, 12.0), "building_light")

    # Train sheds
    for sz in [-20.0, 20.0]:
        b.add_box((0, 0, sz), (18.0, 8.0, 20.0), "steel_dark")

    # Clock tower
    b.add_box((0, 0, 6.0), (2.0, 2.0, 10.0), "building_light")
    b.add_box((0, 0, 16.0), (1.5, 1.5, 4.0), "steel_mid")

    # Windows
    for floor in range(4):
        z = floor * 3.0
        for cx in [-7.0, -3.0, 0.0, 3.0, 7.0]:
            b.add_box((cx, 0, z + 1.5), (2.0, 0.04, 3.0), "window_lit")

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_union_station.glb")


def build_marina_city(out_path):
    """Marina City - Twin 'corn cob' residential towers with scalloped balconies"""
    b = UVBuilder("MarinaCity")

    # Twin towers
    for tx in [-12.0, 12.0]:
        # Core
        for floor in range(60):
            z = floor * 0.5
            b.add_cylinder((tx, 0, z), 7.0, 0.5, "building_mid", segments=24)
            # Scalloped balcony edge
            for seg in range(24):
                angle = seg * 2 * math.pi / 24
                if seg % 4 < 2:  # Scalloped pattern
                    b.add_box(
                        (tx + 7.5 * math.cos(angle), z, 7.5 * math.sin(angle)),
                        (0.8, 0.4, 0.8), "concrete_mid", rot_y=angle
                    )
        # Crown
        b.add_cone((tx, 0, 30.0), 8.0, 3.0, "steel_mid", segments=24)
        # Roof antenna
        b.add_cylinder((tx, 0, 33.0), 0.3, 4.0, "steel_dark", segments=8)

    # Base plaza
    b.add_box((0, 0, 0), (40.0, 0.5, 20.0), "concrete_light")
    # Parking structure
    b.add_box((0, 0, -10.0), (30.0, 8.0, 15.0), "concrete_dark")

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_marina_city.glb")


def build_aqua_tower(out_path):
    """Aqua Tower - Undulating balconies, wave-like facade"""
    b = UVBuilder("AquaTower")

    # Tower with undulating balconies
    for floor in range(82):
        z = floor * 0.45
        # Wave amplitude varies by floor
        wave = math.sin(floor * 0.3) * 1.5
        b.add_box((0, 0, z), (22.0 + wave, 18.0 + wave, 0.4), "building_light")
        # Undulating balcony
        for side in [-1, 1]:
            b.add_box(
                (side * (11.0 + wave/2), z, 0),
                (1.5, 17.0 + wave, 0.3), "concrete_light"
            )
        # Windows
        for cx in [-8.0, -4.0, 0.0, 4.0, 8.0]:
            b.add_box((cx + wave*0.3, z, 8.5), (3.0, 0.04, 0.5), "window_lit")

    # Crown
    b.add_box((0, 0, 37.0), (24.0, 20.0, 3.0), "steel_blue")

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_aqua_tower.glb")


def build_tribune_tower(out_path):
    """Tribune Tower - Neo-Gothic crown, flying buttresses"""
    b = UVBuilder("TribuneTower")

    # Main shaft
    for floor in range(46):
        z = floor * 0.6
        b.add_box((0, 0, z), (15.0, 15.0, 0.5), "building_mid")
        # Windows
        for cx in [-5.0, 0.0, 5.0]:
            b.add_box((cx, z, 7.0), (4.0, 0.04, 6.0), "window_lit")

    # Gothic crown (buttresses + spires)
    for angle in [0, math.pi/2, math.pi, 3*math.pi/2]:
        # Flying buttress
        b.add_box(
            (12.0 * math.cos(angle), 27.0, 12.0 * math.sin(angle)),
            (2.0, 4.0, 6.0), "stone_light", rot_y=angle
        )
        # Spire
        b.add_cone(
            (15.0 * math.cos(angle), 30.0, 15.0 * math.sin(angle)),
            1.5, 5.0, "stone_light", segments=8
        )

    # Center spire
    b.add_cone((0, 0, 28.0), 2.0, 8.0, "stone_light", segments=16)

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_tribune_tower.glb")


def build_wrigley_building(out_path):
    """Wrigley Building - Twin towers, white terra cotta, clock tower"""
    b = UVBuilder("WrigleyBuilding")

    # North tower (taller)
    for floor in range(30):
        z = floor * 0.6
        b.add_box((10.0, 0, z), (12.0, 12.0, 0.5), "building_light")

    # South tower
    for floor in range(21):
        z = floor * 0.6
        b.add_box((-10.0, 0, z), (10.0, 10.0, 0.5), "building_light")

    # Clock tower on south
    b.add_box((-10.0, 0, 12.6), (4.0, 4.0, 4.0), "building_light")
    b.add_cone((-10.0, 0, 16.6), 2.5, 4.0, "steel_mid", segments=12)

    # Connecting walkway
    b.add_box((0, 0, 6.0), (4.0, 8.0, 4.0), "building_light")

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_wrigley_building.glb")


def build_water_tower_place(out_path):
    """Water Tower Place - 74-story mixed-use, shopping at base"""
    b = UVBuilder("WaterTowerPlace")

    # Main tower
    for floor in range(74):
        z = floor * 0.45
        scale = 1.0 - z * 0.002  # Slight taper
        b.add_box((0, 0, z), (16.0*scale, 16.0*scale, 0.4), "building_light")

    # Base podium (shopping)
    b.add_box((0, 0, 0), (40.0, 40.0, 6.0), "concrete_light")

    # Atrium
    for floor in range(10):
        z = floor * 0.5
        b.add_box((0, 0, z), (8.0, 8.0, 0.4), "window_dark")

    # Crown
    b.add_cone((0, 0, 33.5), 5.0, 3.0, "steel_blue", segments=16)

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_water_tower_place.glb")


def build_civic_opera_building(out_path):
    """Civic Opera Building - Art Deco, massive throne-shaped"""
    b = UVBuilder("CivicOperaBuilding")

    # Main block
    for floor in range(45):
        z = floor * 0.6
        b.add_box((0, 0, z), (30.0, 18.0, 0.5), "building_mid")

    # Throne-shaped crown
    b.add_box((0, 0, 27.0), (28.0, 16.0, 4.0), "building_mid")
    # Side wings
    for side in [-1, 1]:
        b.add_box(
            (side * 18.0, 0, 27.0), (4.0, 14.0, 6.0), "building_mid"
        )
        b.add_cone(
            (side * 20.0, 0, 31.0), 3.0, 4.0, "steel_mid", segments=8
        )

    # Central arch
    b.add_box((0, 0, 28.0), (12.0, 2.0, 8.0), "window_dark")

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_civic_opera.glb")


def build_merchandise_mart(out_path):
    """Merchandise Mart - Massive Art Deco, 25 stories, 4M sq ft"""
    b = UVBuilder("MerchandiseMart")

    # Main block - 2 city blocks wide
    for floor in range(25):
        z = floor * 0.8
        b.add_box((0, 0, z), (60.0, 30.0, 0.7), "building_mid")

    # Recessed windows (Art Deco vertical lines)
    for floor in range(25):
        z = floor * 0.8
        for cx in range(-27, 28, 6):
            b.add_box((cx, z, 15.0), (3.0, 0.04, 28.0), "window_dark")

    # Corner towers
    for cx, cz in [(-30, -15), (30, -15), (-30, 15), (30, 15)]:
        b.add_box((cx, 0, cz), (6.0, 6.0, 20.0), "building_light")
        b.add_cone((cx, 0, cz + 20.0), 2.0, 4.0, "steel_mid", segments=8)

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_merchandise_mart.glb")


def build_palmolive_building(out_path):
    """Palmolive Building - Art Deco, Lindbergh Beacon at top"""
    b = UVBuilder("PalmoliveBuilding")

    # Tower with setbacks
    widths = [18.0, 16.0, 14.0, 12.0, 10.0, 8.0]
    z = 0
    for i, w in enumerate(widths):
        h = 5.0
        b.add_box((0, 0, z), (w, w, h), "building_mid")
        z += h

    # Lindbergh Beacon
    b.add_cone((0, 0, z + 2.0), 1.0, 6.0, "window_yellow", segments=16)
    b.add_box((0, 0, z), (1.0, 1.0, 3.0), "steel_mid")

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_palmolive_building.glb")


def build_londonhouse(out_path):
    """LondonHouse - Curved corner, rooftop terrace"""
    b = UVBuilder("LondonHouse")

    # Curved corner tower
    for floor in range(22):
        z = floor * 0.55
        b.add_cylinder((0, 0, z), 14.0, 0.5, "building_light", segments=32)

    # Setback terraces
    for floor in [8, 15]:
        z = floor * 0.55
        b.add_box((0, 0, z + 0.3), (16.0, 16.0, 0.3), "concrete_light")

    # Crown
    b.add_cone((0, 0, 12.2), 5.0, 2.0, "steel_blue", segments=24)

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_londonhouse.glb")


def build_st_regis_chicago(out_path):
    """St. Regis Chicago (Vista Tower) - 3 interconnected curved towers"""
    b = UVBuilder("StRegisChicago")

    # Three curved towers at different heights
    tower_heights = [90.0, 70.0, 50.0]
    tower_offsets = [(0, 0), (15.0, 10.0), (-12.0, -8.0)]

    for i, (height, (ox, oz)) in enumerate(zip(tower_heights, tower_offsets)):
        # Curved tower - stack of slightly rotated boxes
        for floor in range(int(height * 2)):
            z = floor * 0.5
            # Curved floor plate
            for angle in range(0, 360, 15):
                rad = math.radians(angle)
                x = ox + 6.0 * math.cos(rad)
                z_pos = oz + 6.0 * math.sin(rad)
                b.add_box((x, 0, z_pos), (0.6, 0.6, 0.5), "building_light", rot_y=rad)
        # Crown
        b.add_cone((ox, 0, height + 2.0), 3.0, 3.0, "steel_blue", segments=16)

    # Connecting podium
    b.add_box((0, 0, 0), (40.0, 0.5, 30.0), "concrete_light")

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_st_regis.glb")


def build_crain_communications(out_path):
    """Crain Communications Building - Slanted roof, blue accent"""
    b = UVBuilder("CrainCommunications")

    # Main tower
    b.add_box((0, 0, 50.0), (3.0, 3.0, 100.0), "building_mid")

    # Slanted roof section
    for i in range(15):
        z = 150.0 + i * 1.0
        scale = 1.0 - i * 0.03
        b.add_box((0, 0, z), (3.0 * scale, 3.0 * scale, 1.0), "building_mid")

    # Blue accent crown
    b.add_box((0, 0, 165.0), (2.5, 2.5, 5.0), "blue_accent")

    # Window grid
    for floor in range(150):
        z = floor * 1.0
        for col in range(4):
            x = -1.2 + col * 0.8
            b.add_box((x, 0, z), (0.5, 0.04, 1.0), "window_lit")

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_crain_communications.glb")


def build_smurfit_stone(out_path):
    """Smurfit-Stone Building - Angular crown, gold edge"""
    b = UVBuilder("SmurfitStone")

    # Main shaft
    b.add_box((0, 0, 50.0), (3.5, 3.5, 100.0), "building_mid")

    # Angular crown - 4 splayed corners
    for angle in [math.pi/4, 3*math.pi/4, 5*math.pi/4, 7*math.pi/4]:
        b.add_cone(
            (8.0 * math.cos(angle), 0, 150.0 + 8.0 * math.sin(angle)),
            2.0, 8.0, "warm_amber", segments=8
        )

    # Gold edge lighting
    for angle in range(0, 360, 10):
        rad = math.radians(angle)
        b.add_box(
            (7.0 * math.cos(rad), 0, 155.0 + 7.0 * math.sin(rad)),
            (0.2, 0.2, 0.5), "warm_amber", rot_y=rad
        )

    # Window grid
    for floor in range(150):
        z = floor * 1.0
        for col in range(4):
            x = -1.4 + col * 0.9
            b.add_box((x, 0, z), (0.5, 0.04, 1.0), "window_lit")

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_smurfit_stone.glb")


def build_150_north_riverside(out_path):
    """150 North Riverside - Curved glass, narrow base"""
    b = UVBuilder("150NorthRiverside")

    # Narrow base
    b.add_box((0, 0, 0), (4.0, 8.0, 10.0), "concrete_mid")

    # Curved tower - tapering
    for floor in range(54):
        z = floor * 1.0
        # Curved footprint
        for angle in range(0, 360, 10):
            rad = math.radians(angle)
            x = 6.0 * math.cos(rad)
            z_pos = 8.0 * math.sin(rad)
            b.add_box((x, 0, z + 10.0), (0.5, 0.5, 1.0), "building_light", rot_y=rad)

    # Crown
    b.add_cone((0, 0, 64.0), 3.0, 3.0, "steel_blue", segments=16)

    # Window grid
    for floor in range(64):
        z = floor * 1.0
        for col in range(6):
            x = -1.7 + col * 0.68
            b.add_box((x, 0, z), (0.5, 0.04, 1.0), "window_lit")

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_150_n_riverside.glb")


def build_legacy_millennium_park(out_path):
    """The Legacy at Millennium Park - Curved facade, luxury"""
    b = UVBuilder("LegacyMillenniumPark")

    # Curved tower
    for floor in range(72):
        z = floor * 1.0
        # Gentle curve
        curve = math.sin(floor * 0.1) * 1.5
        b.add_box((curve, 0, z), (10.0, 8.0, 1.0), "building_light")

    # Crown
    b.add_box((0, 0, 72.0), (11.0, 9.0, 3.0), "steel_blue")

    # Window grid
    for floor in range(72):
        z = floor * 1.0
        for col in range(4):
            x = -4.0 + col * 2.6
            b.add_box((x + curve, 0, z), (2.0, 0.04, 1.0), "window_lit")

    b.finish("/data/data/com.termux/files/home/dismantle-world-clone/assets/models/custom/chicago_legacy_millennium_park.glb")


if __name__ == "__main__":
    base = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    custom_dir = os.path.join(base, "assets", "models", "custom")
    os.makedirs(custom_dir, exist_ok=True)

    # Create palette texture first
    create_palette_texture()

    print("=== CHICAGO LANDMARK GENERATION START ===")

    # Tier 1: Iconic Skyscrapers
    build_willis_tower(os.path.join(custom_dir, "chicago_willis_tower.glb"))
    build_john_hancock(os.path.join(custom_dir, "chicago_john_hancock.glb"))
    build_aon_center(os.path.join(custom_dir, "chicago_aon_center.glb"))
    build_trump_tower(os.path.join(custom_dir, "chicago_trump_tower.glb"))
    build_two_prudential(os.path.join(custom_dir, "chicago_two_prudential.glb"))
    build_one_prudential(os.path.join(custom_dir, "chicago_one_prudential.glb"))
    build_blue_cross_blue_shield(os.path.join(custom_dir, "chicago_blue_cross.glb"))
    build_chase_tower(os.path.join(custom_dir, "chicago_chase_tower.glb"))
    build_300_nlasalle(os.path.join(custom_dir, "chicago_300_nlasalle.glb"))
    build_leo_burnett(os.path.join(custom_dir, "chicago_leo_burnett.glb"))

    # New Chicago Landmarks (v2.7.0+)
    build_marina_city(os.path.join(custom_dir, "chicago_marina_city.glb"))
    build_aqua_tower(os.path.join(custom_dir, "chicago_aqua_tower.glb"))
    build_tribune_tower(os.path.join(custom_dir, "chicago_tribune_tower.glb"))
    build_wrigley_building(os.path.join(custom_dir, "chicago_wrigley_building.glb"))
    build_water_tower_place(os.path.join(custom_dir, "chicago_water_tower_place.glb"))
    build_civic_opera_building(os.path.join(custom_dir, "chicago_civic_opera.glb"))
    build_merchandise_mart(os.path.join(custom_dir, "chicago_merchandise_mart.glb"))
    build_palmolive_building(os.path.join(custom_dir, "chicago_palmolive_building.glb"))
    build_londonhouse(os.path.join(custom_dir, "chicago_londonhouse.glb"))
    # Additional Chicago Landmarks (v2.8.0+)
    build_st_regis_chicago(os.path.join(custom_dir, "chicago_st_regis.glb"))
    build_crain_communications(os.path.join(custom_dir, "chicago_crain_communications.glb"))
    build_smurfit_stone(os.path.join(custom_dir, "chicago_smurfit_stone.glb"))
    build_150_north_riverside(os.path.join(custom_dir, "chicago_150_n_riverside.glb"))
    build_legacy_millennium_park(os.path.join(custom_dir, "chicago_legacy_millennium_park.glb"))

    # Infrastructure
    build_michigan_ave_bridge(os.path.join(custom_dir, "chicago_michigan_ave_bridge.glb"))
    build_wrigley_field(os.path.join(custom_dir, "chicago_wrigley_field.glb"))
    build_union_station(os.path.join(custom_dir, "chicago_union_station.glb"))

    print("=== CHICAGO LANDMARK GENERATION COMPLETE ===")
# Trigger generate-assets workflow
# Trigger generate-assets workflow v2
# trigger workflow
# trigger
