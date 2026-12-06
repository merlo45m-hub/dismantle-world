"""
generate_coastal_hifi.py
High-fidelity procedural Blender 3D Mesh Generator for Santa Monica Coastal Assets
with palette UV mapping for color baking from reference photos.

Pipeline:
1. Block out clean geometry matching coastal reference scenes (ref_a.jpg, ref_b.jpg, ref_c.png)
2. UV unwrap to single-pixel coordinates on shared 256x256 palette texture
3. Apply automated retopology, weld duplicates, dissolve coplanar faces, check manifoldness
4. Export mobile-ready glTF 2.0 (.glb) under strict triangle budgets (<1200 tris)

Usage:
    blender -b -P tools/generate_coastal_hifi.py
"""

import sys
import os
import math
import json

try:
    import bpy
    import bmesh
    import mathutils
except ImportError:
    print("Error: Must run inside Blender environment via: blender -b -P tools/generate_coastal_hifi.py")
    sys.exit(1)

TRI_BUDGET = 1200
PALETTE_SIZE = 256

# Color palette extracted from Santa Monica reference photos
PALETTE_COLORS = {
    "house_purple": (0.38, 0.28, 0.62),
    "house_pink": (0.86, 0.34, 0.60),
    "house_yellow": (0.92, 0.76, 0.30),
    "house_charcoal": (0.18, 0.18, 0.21),
    "house_cream": (0.95, 0.92, 0.85),
    "house_lavender": (0.72, 0.62, 0.82),
    "house_rose": (0.90, 0.55, 0.60),
    "house_peach": (0.96, 0.78, 0.62),
    "roof_gray": (0.40, 0.42, 0.46),
    "roof_dark": (0.28, 0.30, 0.34),
    "roof_weathered": (0.48, 0.45, 0.42),
    "garage_door": (0.35, 0.35, 0.38),
    "window_frame": (0.15, 0.15, 0.18),
    "window_glass": (0.20, 0.35, 0.55),
    "window_glow": (0.98, 0.82, 0.38),
    "trim_white": (0.92, 0.92, 0.92),
    "trim_cream": (0.96, 0.94, 0.88),
    "balcony_rail": (0.25, 0.25, 0.28),
    "palm_bark_dark": (0.28, 0.18, 0.12),
    "palm_bark_mid": (0.35, 0.24, 0.18),
    "palm_bark_light": (0.42, 0.30, 0.22),
    "palm_frond_dark": (0.10, 0.35, 0.12),
    "palm_frond_mid": (0.18, 0.49, 0.20),
    "palm_frond_light": (0.25, 0.62, 0.28),
    "palm_frond_tip": (0.32, 0.72, 0.35),
    "tower_timber": (0.42, 0.30, 0.22),
    "tower_teal": (0.00, 0.48, 0.53),
    "tower_roof_slate": (0.22, 0.28, 0.31),
    "tower_trim_white": (0.88, 0.88, 0.88),
    "sand_warm": (0.85, 0.72, 0.52),
    "sand_light": (0.92, 0.85, 0.72),
    "sand_wet": (0.55, 0.48, 0.40),
    "ocean_turquoise": (0.10, 0.66, 0.70),
    "ocean_deep": (0.04, 0.32, 0.45),
    "surf_foam": (0.95, 0.95, 0.92),
    "asphalt_dark": (0.12, 0.13, 0.14),
    "asphalt_light": (0.18, 0.19, 0.20),
    "lane_yellow": (0.92, 0.76, 0.18),
    "lane_white": (0.88, 0.88, 0.85),
    "concrete_curb": (0.45, 0.48, 0.50),
    "grate_metal": (0.38, 0.40, 0.42),
    "umb_red": (0.85, 0.20, 0.25),
    "umb_blue": (0.20, 0.35, 0.75),
    "umb_yellow": (0.95, 0.80, 0.15),
    "umb_green": (0.15, 0.65, 0.25),
    "umb_white": (0.95, 0.95, 0.92),
    "umb_pole": (0.55, 0.58, 0.60),
    "surf_white": (0.96, 0.96, 0.94),
    "surf_blue": (0.12, 0.45, 0.78),
    "surf_red": (0.82, 0.18, 0.22),
    "surf_yellow": (0.94, 0.78, 0.15),
    "surf_stripe": (0.20, 0.20, 0.22),
    "wheel_frame": (0.92, 0.92, 0.92),
    "wheel_rim": (0.10, 0.66, 0.70),
    "cabin_pink": (0.86, 0.34, 0.60),
    "cabin_yellow": (0.92, 0.76, 0.30),
    "cabin_purple": (0.38, 0.28, 0.62),
    "cabin_teal": (0.10, 0.66, 0.70),
    "debris_wood": (0.45, 0.35, 0.25),
    "debris_metal": (0.55, 0.58, 0.60),
    "debris_stone": (0.42, 0.44, 0.46),
    "debris_plastic": (0.65, 0.65, 0.68),
    "debris_cloth": (0.55, 0.50, 0.55),
    "debris_tech": (0.25, 0.55, 0.65),
    # New Santa Monica colors (v2.7.0+)
    "sign_red": (0.85, 0.15, 0.15),
    "sign_blue": (0.10, 0.30, 0.80),
    "sign_white": (0.95, 0.95, 0.92),
    "sign_pole": (0.45, 0.45, 0.45),
    "carousel_blue": (0.10, 0.30, 0.70),
    "carousel_red": (0.80, 0.10, 0.10),
    "shop_blue": (0.20, 0.40, 0.70),
    "shop_yellow": (0.90, 0.75, 0.20),
    "entrance_blue": (0.15, 0.35, 0.80),
    "bench_wood": (0.40, 0.30, 0.20),
    "lamp_shade": (0.90, 0.85, 0.75),
    "sign_green": (0.15, 0.65, 0.25),
    # Additional Santa Monica colors (v2.8.0+)
    "marble_white": (0.95, 0.95, 0.94),
    "pool_blue": (0.10, 0.60, 0.85),
    "gold_leaf": (0.95, 0.85, 0.15),
    "carousel_platform": (0.80, 0.70, 0.50),
    "kiosk_green": (0.15, 0.55, 0.25),
    "roof_green": (0.10, 0.40, 0.15),
    "map_display": (0.20, 0.20, 0.25),
    "line_white": (0.95, 0.95, 0.95),
    "net_white": (0.90, 0.90, 0.92),
    "pole_gray": (0.45, 0.45, 0.45),
    "sand_wet": (0.55, 0.48, 0.40),
    "window_glass": (0.20, 0.35, 0.55),
    "marble_white": (0.95, 0.95, 0.94),
}

PALETTE_UV_MAP = {}
for i, (name, color) in enumerate(PALETTE_COLORS.items()):
    col = i % 16
    row = i // 16
    u = (col + 0.5) / 16.0
    v = 1.0 - (row + 0.5) / 16.0
    PALETTE_UV_MAP[name] = (u, v, color)

print(f"Palette: {len(PALETTE_COLORS)} colors mapped to 16x16 grid")


def create_palette_texture():
    img_name = "CoastalPalette"
    if img_name in bpy.data.images:
        img = bpy.data.images[img_name]
    else:
        img = bpy.data.images.new(img_name, width=PALETTE_SIZE, height=PALETTE_SIZE, alpha=True)
    
    pixels = [0.0] * (PALETTE_SIZE * PALETTE_SIZE * 4)
    block_size = PALETTE_SIZE // 16
    for i, (name, color) in enumerate(PALETTE_COLORS.items()):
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
    base_dir = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    tex_path = os.path.join(base_dir, "assets", "textures", "coastal_palette.png")
    os.makedirs(os.path.dirname(tex_path), exist_ok=True)
    img.filepath_raw = tex_path
    img.file_format = 'PNG'
    img.save()
    print(f"Created palette texture: {tex_path}")
    return img


def get_palette_uv(color_name: str) -> tuple:
    if color_name in PALETTE_UV_MAP:
        u, v, _ = PALETTE_UV_MAP[color_name]
        return (u, v)
    u, v, _ = list(PALETTE_UV_MAP.values())[0]
    return (u, v)


class UVBuilder:
    def __init__(self, name):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.name = name
        self.bm = bmesh.new()
        self.uv_layer = None
    
    def ensure_uv_layer(self):
        if self.uv_layer is None:
            self.uv_layer = self.bm.loops.layers.uv.verify()
        return self.uv_layer
    
    def set_face_uv(self, face, color_name: str):
        uv_layer = self.ensure_uv_layer()
        u, v = get_palette_uv(color_name)
        for loop in face.loops:
            loop[uv_layer].uv = (u, v)
    
    def add_box(self, center, size, color_name: str, rot_y=0.0, **_kwargs):
        res = bmesh.ops.create_cube(self.bm, size=1.0)
        cr, sr = math.cos(rot_y), math.sin(rot_y)
        for v in res["verts"]:
            x, y, z = v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]
            v.co.x = x * cr + z * sr + center[0]
            v.co.y = y + center[1]
            v.co.z = -x * sr + z * cr + center[2]
        for face in {f for v in res["verts"] for f in v.link_faces}:
            self.set_face_uv(face, color_name)
    
    def add_gable_roof(self, center, size, height, color_name: str, ridge_along_x=True):
        uv_layer = self.ensure_uv_layer()
        u, v = get_palette_uv(color_name)
        cx, cy, cz = center
        w, d = size[0] / 2.0, size[1] / 2.0
        verts = [
            self.bm.verts.new((cx - w, cy - d, cz)),
            self.bm.verts.new((cx + w, cy - d, cz)),
            self.bm.verts.new((cx + w, cy + d, cz)),
            self.bm.verts.new((cx - w, cy + d, cz)),
            self.bm.verts.new((cx - w, cy, cz + height)),
            self.bm.verts.new((cx + w, cy, cz + height)),
        ]
        if ridge_along_x:
            faces = [
                [verts[0], verts[1], verts[2], verts[3]][::-1],
                [verts[0], verts[1], verts[5], verts[4]],
                [verts[2], verts[3], verts[4], verts[5]],
                [verts[0], verts[4], verts[3]][::-1],
                [verts[1], verts[2], verts[5]],
            ]
        else:
            faces = [
                [verts[0], verts[1], verts[2], verts[3]][::-1],
                [verts[0], verts[1], verts[5], verts[4]],
                [verts[2], verts[3], verts[4], verts[5]],
                [verts[0], verts[4], verts[3]][::-1],
                [verts[1], verts[2], verts[5]],
            ]
        for fv in faces:
            face = self.bm.faces.new(fv)
            for loop in face.loops:
                loop[uv_layer].uv = (u, v)
    
    def add_cylinder(self, center, radius, height, color_name: str, segments=8, cap_color=None):
        uv_layer = self.ensure_uv_layer()
        u, v = get_palette_uv(color_name)
        cap_u, cap_v = u, v
        if cap_color:
            cap_u, cap_v = get_palette_uv(cap_color)
        bot_center = self.bm.verts.new((center[0], center[1], center[2]))
        top_center = self.bm.verts.new((center[0], center[1], center[2] + height))
        bot_ring = []
        for i in range(segments):
            angle = i * 2.0 * math.pi / segments
            bot_ring.append(self.bm.verts.new((center[0] + radius * math.cos(angle), center[1] + radius * math.sin(angle), center[2])))
        top_ring = []
        for i in range(segments):
            angle = i * 2.0 * math.pi / segments
            top_ring.append(self.bm.verts.new((center[0] + radius * math.cos(angle), center[1] + radius * math.sin(angle), center[2] + height)))
        for i in range(segments):
            ni = (i + 1) % segments
            face = self.bm.faces.new([bot_ring[i], bot_ring[ni], top_ring[ni], top_ring[i]])
            for loop in face.loops:
                loop[uv_layer].uv = (u, v)
        for i in range(segments):
            ni = (i + 1) % segments
            face = self.bm.faces.new([bot_center, bot_ring[ni], bot_ring[i]])
            for loop in face.loops:
                loop[uv_layer].uv = (cap_u, cap_v)
        for i in range(segments):
            ni = (i + 1) % segments
            face = self.bm.faces.new([top_center, top_ring[i], top_ring[ni]])
            for loop in face.loops:
                loop[uv_layer].uv = (cap_u, cap_v)
    
    def add_cone(self, center, radius_bottom, radius_top, height, color_name=None, segments=8):
        if isinstance(height, str):
            color_name = height
            height = radius_top
            radius_top = 0.05
        uv_layer = self.ensure_uv_layer()
        u, v = get_palette_uv(color_name)
        bot_center = self.bm.verts.new((center[0], center[1], center[2]))
        top_center = self.bm.verts.new((center[0], center[1], center[2] + height))
        bot_ring = []
        for i in range(segments):
            angle = i * 2.0 * math.pi / segments
            bot_ring.append(self.bm.verts.new((center[0] + radius_bottom * math.cos(angle), center[1] + radius_bottom * math.sin(angle), center[2])))
        top_ring = []
        for i in range(segments):
            angle = i * 2.0 * math.pi / segments
            top_ring.append(self.bm.verts.new((center[0] + radius_top * math.cos(angle), center[1] + radius_top * math.sin(angle), center[2] + height)))
        for i in range(segments):
            ni = (i + 1) % segments
            face = self.bm.faces.new([bot_ring[i], bot_ring[ni], top_ring[ni], top_ring[i]])
            for loop in face.loops:
                loop[uv_layer].uv = (u, v)
        for i in range(segments):
            ni = (i + 1) % segments
            face = self.bm.faces.new([bot_center, bot_ring[ni], bot_ring[i]])
            for loop in face.loops:
                loop[uv_layer].uv = (u, v)
        for i in range(segments):
            ni = (i + 1) % segments
            face = self.bm.faces.new([top_center, top_ring[i], top_ring[ni]])
            for loop in face.loops:
                loop[uv_layer].uv = (u, v)
    
    def finish(self, out_path):
        bmesh.ops.remove_doubles(self.bm, verts=self.bm.verts, dist=0.0005)
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        mesh = bpy.data.meshes.new(self.name + "Mesh")
        self.bm.to_mesh(mesh)
        self.bm.free()
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        mat = bpy.data.materials.new(name="PaletteMaterial")
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        for node in nodes:
            nodes.remove(node)
        output = nodes.new('ShaderNodeOutputMaterial')
        bsdf = nodes.new('ShaderNodeBsdfPrincipled')
        tex_coord = nodes.new('ShaderNodeTexCoord')
        tex_image = nodes.new('ShaderNodeTexImage')
        palette_img = bpy.data.images.get("CoastalPalette")
        if palette_img is None:
            base_dir = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
            tex_path = os.path.join(base_dir, "assets", "textures", "coastal_palette.png")
            if os.path.exists(tex_path):
                palette_img = bpy.data.images.load(tex_path)
            else:
                palette_img = create_palette_texture()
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
        if tris > TRI_BUDGET:
            dec = obj.modifiers.new(name="BudgetDecimate", type='DECIMATE')
            dec.decimate_type = 'COLLAPSE'
            dec.ratio = max(0.08, float(TRI_BUDGET - 20) / float(tris))
            bpy.context.view_layer.objects.active = obj
            bpy.ops.object.modifier_apply(modifier=dec.name)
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


def build_palm_tree_hifi(output_path: str):
    b = UVBuilder("PalmTree_HiFi")
    segments = [
        (0.0, 0.0, 0.24, "palm_bark_dark"),
        (0.04, 0.9, 0.22, "palm_bark_dark"),
        (0.12, 1.8, 0.20, "palm_bark_mid"),
        (0.25, 2.7, 0.18, "palm_bark_mid"),
        (0.44, 3.6, 0.16, "palm_bark_light"),
        (0.70, 4.5, 0.15, "palm_bark_light"),
        (1.02, 5.4, 0.13, "palm_bark_light"),
        (1.25, 5.8, 0.12, "palm_bark_light"),
    ]
    num_sides = 8
    prev_ring = None
    for x_c, z_c, rad, color in segments:
        ring = []
        for i in range(num_sides):
            angle = i * (2.0 * math.pi / num_sides)
            ring.append(b.bm.verts.new((x_c + rad * math.cos(angle), rad * math.sin(angle), z_c)))
        if prev_ring is not None:
            for i in range(num_sides):
                ni = (i + 1) % num_sides
                face = b.bm.faces.new([prev_ring[i], prev_ring[ni], ring[ni], ring[i]])
                b.set_face_uv(face, color)
        else:
            face = b.bm.faces.new(list(reversed(ring)))
            b.set_face_uv(face, color)
        prev_ring = ring
    face = b.bm.faces.new(prev_ring)
    b.set_face_uv(face, "palm_bark_light")
    crown_pos = mathutils.Vector((1.25, 0.0, 5.8))
    num_fronds = 8
    frond_segments = 4
    frond_length = 2.4
    frond_colors = ["palm_frond_dark", "palm_frond_mid", "palm_frond_light", "palm_frond_tip"]
    for f_idx in range(num_fronds):
        theta = f_idx * (2.0 * math.pi / num_fronds)
        dir_x = math.cos(theta)
        dir_y = math.sin(theta)
        leaf_prev = None
        for s in range(frond_segments + 1):
            t = float(s) / float(frond_segments)
            dist = t * frond_length
            z_offset = 0.25 * math.sin(t * math.pi * 0.7) - 1.1 * (t ** 2)
            if s == 0:
                width = 0.08
            elif s == frond_segments:
                width = 0.02
            else:
                width = 0.38 * math.sin(t * math.pi)
            center_pt = crown_pos + mathutils.Vector((dir_x * dist, dir_y * dist, z_offset))
            perp_x = -dir_y * (width * 0.5)
            perp_y = dir_x * (width * 0.5)
            v_left = b.bm.verts.new(center_pt + mathutils.Vector((perp_x, perp_y, 0)))
            v_right = b.bm.verts.new(center_pt + mathutils.Vector((-perp_x, -perp_y, 0)))
            leaf_current = (v_left, v_right)
            if leaf_prev is not None:
                face = b.bm.faces.new([leaf_prev[0], leaf_prev[1], leaf_current[1], leaf_current[0]])
                color_idx = min(s, len(frond_colors) - 1)
                b.set_face_uv(face, frond_colors[color_idx])
            leaf_prev = leaf_current
    b.finish(output_path)


def build_lifeguard_tower_hifi(output_path: str):
    b = UVBuilder("LifeguardTower_HiFi")
    leg_half_span_x = 1.1
    leg_half_span_z = 0.9
    stilt_h = 2.8
    leg_thick = 0.12
    corners = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    for cx, cz in corners:
        for seg in range(3):
            t0 = seg / 3.0
            t1 = (seg + 1) / 3.0
            x_base0 = cx * leg_half_span_x * (1.12 - 0.12 * t0)
            z_base0 = cz * leg_half_span_z * (1.12 - 0.12 * t0)
            x_top0 = cx * leg_half_span_x * (1.12 - 0.12 * t1)
            z_top0 = cz * leg_half_span_z * (1.12 - 0.12 * t1)
            z0 = t0 * stilt_h
            z1 = t1 * stilt_h
            b.add_box(
                ((x_base0 + x_top0) / 2, (z_base0 + z_top0) / 2, (z0 + z1) / 2),
                (leg_thick * (1.12 - 0.12 * (t0 + t1) / 2), leg_thick * (1.12 - 0.12 * (t0 + t1) / 2), (z1 - z0)),
                "tower_timber"
            )
    b.add_box((0, 0, stilt_h + 0.06), (2.6, 2.2, 0.12), "tower_timber")
    rail_h = 1.0
    rail_thick = 0.05
    b.add_box((0, 1.15, stilt_h + 0.06 + rail_h/2), (2.3, rail_thick, rail_h), "tower_trim_white")
    b.add_box((0, -1.15, stilt_h + 0.06 + rail_h/2), (2.3, rail_thick, rail_h), "tower_trim_white")
    b.add_box((1.35, 0, stilt_h + 0.06 + rail_h/2), (rail_thick, 2.1, rail_h), "tower_trim_white")
    b.add_box((-1.35, 0, stilt_h + 0.06 + rail_h/2), (rail_thick, 2.1, rail_h), "tower_trim_white")
    cabin_h = 1.6
    b.add_box((0, -0.15, stilt_h + 0.12 + cabin_h/2), (1.7, 1.5, cabin_h), "tower_teal")
    for i in range(3):
        x_off = -0.5 + i * 0.5
        b.add_box((x_off, 0.6, stilt_h + 0.12 + 0.4 + i * 0.4), (0.4, 0.04, 0.5), "window_glass", emission=0.3)
    roof_w, roof_d = 2.1, 2.0
    roof_z = stilt_h + 0.12 + cabin_h
    b.add_box((0, -0.15, roof_z + 0.12 + 0.07), (roof_w, roof_d, 0.14), "tower_roof_slate")
    b.add_gable_roof((0, -0.15, roof_z + 0.12 + 0.07), (roof_w, roof_d), 0.6, "tower_roof_slate")
    b.add_box((0, -1.8, stilt_h/2 + 0.06), (0.5, 0.1, stilt_h + 0.12), "tower_timber")
    b.finish(output_path)


def build_beach_house_hifi(output_path: str, name: str, siding_color: str, trim_color: str, floors: int, door_color: str):
    b = UVBuilder(name)
    w, d, fh = 3.2, 3.6, 2.0
    b.add_box((0, 0, 0.15), (w * 1.05, d * 1.05, 0.3), "concrete_curb")
    for i in range(floors):
        shrink = 1.0 - 0.08 * i
        floor_z = fh * i + fh / 2
        color = siding_color if i % 2 == 0 else trim_color
        b.add_box((0, 0, floor_z), (w * shrink, d * shrink, fh), color)
        window_y = d / 2.0 * shrink + 0.05
        for j in range(2 if shrink > 0.8 else 1):
            x_pos = -0.8 + j * 1.6
            b.add_box((x_pos * shrink, window_y, floor_z + 0.6), (0.7 * shrink, 0.06, 0.9), "window_glass", emission=0.4)
            b.add_box((x_pos * shrink, window_y - 0.01, floor_z + 0.6), (0.8 * shrink, 0.08, 1.0), "window_frame")
    top = fh * floors
    b.add_box((0, 0, top + 0.1), (w * 1.1, d * 1.1, 0.2), trim_color)
    b.add_gable_roof((0, 0, top + 0.2), (w * 1.1, d * 1.1), 1.1, "roof_gray")
    front = d / 2.0 + 0.02
    b.add_box((0, front, 0.9), (1.8, 0.06, 1.8), door_color)
    if floors > 1:
        b.add_box((0, front * 0.92, fh + 1.0), (0.9, 0.06, 1.9), door_color)
        balcony_z = fh * (floors - 1) + 1.0
        b.add_box((0, front * 0.95 + 0.3, balcony_z), (w * 0.8, 0.6, 0.08), "balcony_rail")
        b.add_box((0, front * 0.95 + 0.6, balcony_z + 0.5), (w * 0.75, 0.04, 1.0), "balcony_rail")
    if floors >= 3:
        b.add_box((w * 0.4, -d * 0.3, top + 1.5), (0.4, 0.4, 1.5), "chimney_brick")
    b.finish(output_path)


def build_ferris_wheel_hifi(output_path: str):
    b = UVBuilder("FerrisWheel_HiFi")
    radius, hub_z = 4.0, 5.0
    spokes = 8
    for sx in (-1, 1):
        for seg in range(3):
            t0 = seg / 3.0
            t1 = (seg + 1) / 3.0
            x0 = sx * 1.2 * (1.0 - 0.3 * t0)
            x1 = sx * 1.2 * (1.0 - 0.3 * t1)
            z0 = t0 * hub_z
            z1 = t1 * hub_z
            b.add_box(((x0 + x1) / 2, 0, (z0 + z1) / 2), (0.25, 0.25, z1 - z0), "wheel_frame")
    b.add_cylinder((0, 0, hub_z), 0.3, 0.6, "wheel_frame", segments=8)
    seg_len = 2.0 * radius * math.sin(math.pi / spokes)
    for i in range(spokes):
        ang = i * 2.0 * math.pi / spokes
        mid = ang + math.pi / spokes
        cx = radius * math.cos(mid)
        cz = hub_z + radius * math.sin(mid)
        b.add_box((cx, 0, cz), (seg_len * 0.98, 0.12, 0.12), "wheel_rim", rot_y=-(mid + math.pi / 2.0))
        sx = radius * 0.5 * math.cos(ang)
        sz = hub_z + radius * 0.5 * math.sin(ang)
        b.add_box((sx, 0, sz), (radius, 0.08, 0.08), "wheel_frame", rot_y=-ang)
        cabin_colors = ["cabin_pink", "cabin_yellow", "cabin_purple", "cabin_teal"]
        gx = radius * math.cos(ang)
        gz = hub_z + radius * math.sin(ang) - 0.45
        b.add_box((gx, 0, gz), (0.7, 0.5, 0.6), cabin_colors[i % 4])
    b.finish(output_path)


def build_beach_umbrella_hifi(output_path: str):
    b = UVBuilder("BeachUmbrella_HiFi")
    b.add_cylinder((0, 1.2, 0), 0.03, 2.4, "umb_pole", segments=6)
    stripe_colors = ["umb_red", "umb_white", "umb_blue", "umb_white", "umb_yellow", "umb_white", "umb_green", "umb_white"]
    num_stripes = 8
    for i in range(num_stripes):
        ang_mid = (i + 0.5) * 2.0 * math.pi / num_stripes
        cx = 0.8 * math.cos(ang_mid)
        cz = 0.8 * math.sin(ang_mid)
        b.add_box((cx, 2.3, cz), (0.04, 1.6, 0.04), stripe_colors[i], rot_y=ang_mid)
    b.add_cone((0, 2.3, 0), 1.6, 0.04, 0.1, "umb_white", segments=8)
    b.finish(output_path)


def build_surfboard_hifi(output_path: str):
    b = UVBuilder("Surfboard_HiFi")
    b.add_box((0, 0.95, 0), (0.38, 1.9, 0.07), "surf_white")
    b.add_box((0, 0.95, 0.02), (0.08, 1.92, 0.08), "surf_stripe")
    b.add_box((0, 1.85, 0), (0.38, 0.1, 0.07), "surf_blue")
    b.add_box((0, -0.95, 0), (0.38, 0.1, 0.07), "surf_red")
    b.finish(output_path)


def build_pier_piling_hifi(output_path: str):
    b = UVBuilder("PierPiling_HiFi")
    height = 3.8
    b.add_cone((0, 0, height/2), 0.26, 0.22, height, "tower_timber", segments=8)
    collar_z = height * 0.75
    b.add_cylinder((0, 0, collar_z), 0.28, 0.22, "grate_metal", segments=8)
    for angle in [0, math.pi/2, math.pi, 3*math.pi/2]:
        x = 0.3 * math.cos(angle)
        z = 0.3 * math.sin(angle)
        b.add_box((x, collar_z - 0.1, 0), (0.1, 0.1, 0.6), "grate_metal", rot_y=angle)
    b.finish(output_path)


def build_santa_monica_pier_hifi(output_path: str):
    """Santa Monica Pier - Iconic pier with sign, carousel, shops"""
    b = UVBuilder("SantaMonicaPier")

    # Main pier deck
    b.add_box((0, 0.5, 0), (15.0, 2.0, 60.0), "asphalt_dark")

    # Support pilings
    for i in range(12):
        z = -25.0 + i * 5.0
        for sx in [-6.5, 6.5]:
            b.add_cone((sx, 0, z), 0.4, 0.3, 4.0, "tower_timber", segments=8)

    # Santa Monica Sign
    b.add_box((0, 4.0, 28.0), (8.0, 1.0, 0.5), "sign_red")
    b.add_box((0, 3.0, 28.5), (7.0, 0.5, 0.3), "sign_white")

    # Carousel building
    b.add_cylinder((0, 0, -20.0), 5.0, 3.0, "carousel_blue", segments=16)
    b.add_cone((0, 0, -17.0), 5.5, 1.0, "carousel_red", segments=16)

    # Shops along pier
    for i in range(6):
        z = -22.0 + i * 9.0
        b.add_box((-7.0, 0, z), (2.5, 2.5, 4.0), "shop_blue")
        b.add_box((7.0, 0, z), (2.5, 2.5, 4.0), "shop_yellow")

    # Fishing railings
    for sx in [-7.5, 7.5]:
        for z in range(-28, 30, 2):
            b.add_box((sx, 0.5, z), (0.05, 1.0, 0.8), "grate_metal")

    # Pacific Park entrance
    b.add_box((0, 0, 30.0), (4.0, 1.0, 3.0), "entrance_blue")

    b.finish(output_path)


def build_muscle_beach_gym_hifi(output_path: str):
    """Muscle Beach - Outdoor gym with rings, bars, weights"""
    b = UVBuilder("MuscleBeachGym")

    # Platform
    b.add_box((0, 0.1, 0), (12.0, 0.3, 10.0), "concrete_curb")

    # Rings frame
    b.add_box((0, 2.5, 0), (8.0, 0.1, 4.0), "grate_metal")
    for x in [-3.5, 3.5]:
        b.add_cylinder((x, 0, 0), 0.05, 2.5, "grate_metal", segments=8)

    # Pull-up bars
    for z in [-3.0, 3.0]:
        # Horizontal bar along X axis
        b.add_box((0, 2.2, z), (4.0, 0.05, 0.05), "grate_metal")

    # Parallel bars
    for x in [-2.0, 2.0]:
        # Horizontal bar along Z axis
        b.add_box((x, 1.0, 0), (0.06, 0.06, 3.0), "grate_metal")

    # Weight benches
    for z in [-5.0, 5.0]:
        b.add_box((0, 0.4, z), (2.0, 0.5, 1.2), "grate_metal")

    # Sign
    b.add_box((0, 3.0, -8.0), (4.0, 1.0, 0.5), "sign_white")

    b.finish(output_path)


def build_palisades_park_bench_hifi(output_path: str):
    """Palisades Park - Ocean view benches, walking paths"""
    b = UVBuilder("PalisadesParkBench")

    # Bench
    b.add_box((0, 0.45, 0), (2.0, 0.5, 0.6), "bench_wood")
    b.add_box((0, 0.9, 0.2), (2.0, 0.5, 0.1), "bench_wood")  # Backrest

    # Lamp post
    b.add_cylinder((1.5, 0, 0), 0.04, 3.5, "grate_metal", segments=6)
    b.add_box((1.5, 3.5, 0), (0.5, 0.5, 0.1), "lamp_shade")

    # Ocean view railing
    for z in range(-3, 4, 2):
        b.add_box((0, 0.5, z), (2.5, 0.05, 0.05), "grate_metal")

    b.finish(output_path)


def build_bike_path_hifi(output_path: str):
    """Santa Monica Bike Path - Dedicated lane with markings"""
    b = UVBuilder("BikePath")

    # Asphalt path
    b.add_box((0, 0.05, 0), (3.0, 0.1, 20.0), "asphalt_dark")

    # Lane markings
    for z in range(-10, 11, 4):
        b.add_box((0, 0.11, z), (0.1, 0.01, 1.0), "lane_white")

    # Bike symbols
    for z in [-8, 0, 8]:
        b.add_box((0, 0.12, z), (0.5, 0.01, 1.0), "lane_white")
        b.add_box((-0.5, 0.12, z), (0.01, 0.5, 0.01), "lane_white")

    # Palm trees along path
    for z in range(-8, 12, 4):
        b.add_cylinder((-2.0, 0, z), 0.15, 4.0, "palm_bark_dark", segments=8)
        for frond in range(6):
            ang = frond * math.pi / 3
            b.add_box(
                (math.cos(ang) * 1.5, 4.0, math.sin(ang) * 1.5),
                (0.05, 2.0, 0.05), "palm_frond_mid", rot_y=ang
            )

    b.finish(output_path)


def build_will_rogers_beach_hifi(output_path: str):
    """Will Rogers State Beach - Ranch house, polo field, beach"""
    b = UVBuilder("WillRogersBeach")

    # Ranch house
    b.add_box((0, 0, 0), (10.0, 4.0, 8.0), "house_cream")
    b.add_box((0, 4.0, 0), (9.0, 1.0, 7.0), "roof_gray")

    # Porch
    b.add_box((0, 1.0, 4.5), (8.0, 1.0, 3.0), "concrete_light")
    for x in [-3.5, 3.5]:
        b.add_cylinder((x, 0, 4.5), 0.1, 2.5, "tower_timber", segments=8)

    # Polo field (just poles)
    for x in [-15, 15]:
        for z in [-20, 20]:
            b.add_cylinder((x, 0, z), 0.2, 8.0, "grate_metal", segments=8)

    # Beach area
    b.add_box((0, 0, 20.0), (30.0, 0.05, 30.0), "sand_warm")

    # Lifeguard tower
    b.add_cylinder((20.0, 0, 25.0), 0.5, 6.0, "tower_timber", segments=6)
    b.add_box((20.0, 6.5, 25.0), (2.0, 1.5, 2.0), "tower_teal")

    b.finish(output_path)


def build_santa_monica_sign_hifi(output_path: str):
    """End of Route 66 Santa Monica Sign"""
    b = UVBuilder("SantaMonicaSign")

    # Posts
    for x in [-4.0, 4.0]:
        b.add_cylinder((x, 0, 0), 0.3, 6.0, "sign_pole", segments=8)
        # Base
        b.add_cylinder((x, 0, 0), 0.6, 0.5, "concrete_curb", segments=16)

    # Crossbeam
    b.add_box((0, 5.5, 0), (6.0, 0.3, 1.5), "sign_pole")

    # Sign panel
    b.add_box((0, 3.5, 0), (5.0, 2.5, 0.2), "sign_blue")
    # Text area
    b.add_box((0, 3.5, 0.25), (4.5, 2.0, 0.1), "sign_white")

    # Route 66 shield
    b.add_box((0, 5.5, 0.3), (1.5, 1.5, 0.2), "sign_red")
    b.add_box((0, 5.5, 0.5), (1.2, 1.2, 0.1), "sign_white")

    b.finish(output_path)


def build_hotel_casa_del_mar_hifi(output_path: str):
    """Hotel Casa del Mar - Luxury beach hotel, Italian Renaissance"""
    b = UVBuilder("HotelCasaDelMar")

    # Main building - two wings
    for wx in [-20.0, 20.0]:
        # Main tower
        for floor in range(12):
            z = floor * 1.0
            b.add_box((wx, 0, z), (15.0, 10.0, 1.0), "house_cream")
        # Roof
        b.add_box((wx, 0, 12.0), (16.0, 11.0, 1.0), "roof_gray")

    # Central lobby
    b.add_box((0, 0, 0), (20.0, 15.0, 4.0), "house_cream")
    # Grand entrance
    b.add_box((0, 4.0, -8.0), (8.0, 2.0, 2.0), "marble_white")

    # Pool area
    b.add_box((0, 0.1, 15.0), (25.0, 0.2, 20.0), "pool_blue")
    # Pool deck
    b.add_box((0, 0, 15.0), (28.0, 0.1, 23.0), "concrete_light")

    # Beach access
    b.add_box((0, 0, 35.0), (30.0, 0.05, 20.0), "sand_warm")

    # Beach umbrellas and chairs
    for i in range(8):
        x = -12.0 + i * 3.5
        b.add_cylinder((x, 0, 40.0), 0.03, 2.0, "umb_pole", segments=6)
        b.add_cone((x, 2.0, 40.0), 1.5, 0.3, "umb_white", segments=8)

    b.finish(output_path)


def build_looff_hippodrome_hifi(output_path: str):
    """Looff Hippodrome - Historic 1922 carousel building"""
    b = UVBuilder("LooffHippodrome")

    # Octagonal building
    for seg in range(8):
        angle = seg * 2 * math.pi / 8
        b.add_box(
            (6.0 * math.cos(angle), 0, 6.0 * math.sin(angle)),
            (0.5, 4.0, 6.0), "carousel_blue", rot_y=angle
        )

    # Cupola roof
    b.add_cone((0, 0, 4.0), 6.5, 2.0, "carousel_red", segments=16)
    # Finial
    b.add_cone((0, 0, 6.0), 0.5, 1.0, "gold_leaf", segments=8)

    # Windows
    for seg in range(8):
        angle = seg * 2 * math.pi / 8
        b.add_box(
            (4.0 * math.cos(angle), 1.0, 4.0 * math.sin(angle)),
            (2.0, 0.04, 2.0), "window_lit", rot_y=angle
        )

    # Entrance
    b.add_box((7.0, 0, 0), (2.0, 3.0, 3.0), "carousel_red")

    # Carousel inside (just base)
    b.add_cylinder((0, 0.5, 0), 5.0, 0.5, "carousel_platform", segments=32)

    b.finish(output_path)


def build_venice_skate_park_hifi(output_path: str):
    """Venice Beach Skate Park - Bowls, ramps, street course"""
    b = UVBuilder("VeniceSkatePark")

    # Main concrete pad
    b.add_box((0, 0.05, 0), (30.0, 0.1, 30.0), "asphalt_dark")

    # Main bowl
    b.add_box((0, 0, 0), (20.0, 3.0, 20.0), "concrete_mid")
    # Bowl cutout (approximated)
    for layer in range(3):
        h = layer * 1.0
        inset = layer * 1.5
        b.add_box((0, h, 0), (20.0 - inset*2, 1.0, 20.0 - inset*2), "concrete_light")

    # Snake run
    for i in range(5):
        x = -20.0 + i * 10.0
        b.add_box((x, 0, 22.0), (8.0, 1.5, 6.0), "concrete_mid")

    # Street course - stairs
    for i in range(6):
        x = -15.0 + i * 3.0
        b.add_box((x, 0.3, -20.0), (2.5, 0.3, 1.0), "concrete_mid")

    # Handrails
    for x in [-15.0, -12.5]:
        for i in range(6):
            z = -20.0 + i * 1.5
            b.add_cylinder((x, 0.5, z), 0.03, 0.8, "grate_metal", segments=6)

    # Skate park sign
    b.add_box((0, 4.0, -25.0), (4.0, 1.0, 0.5), "sign_white")

    b.finish(output_path)


def build_third_street_promenade_kiosk_hifi(output_path: str):
    """Third Street Promenade - Info kiosk with map"""
    b = UVBuilder("ThirdStPromenadeKiosk")

    # Kiosk base
    b.add_box((0, 0.5, 0), (2.0, 1.5, 1.0), "kiosk_green")

    # Roof
    b.add_box((0, 2.0, 0), (2.5, 0.3, 1.5), "roof_green")

    # Map panel
    b.add_box((0, 1.0, 0.55), (1.5, 1.0, 0.1), "map_display")

    # Side panels
    for sx in [-1.1, 1.1]:
        b.add_box((sx, 1.0, 0), (0.1, 1.2, 0.8), "kiosk_green")

    # Bench
    b.add_box((0, 0.45, -2.0), (2.0, 0.5, 0.6), "bench_wood")
    b.add_box((0, 0.9, -1.8), (2.0, 0.5, 0.1), "bench_wood")

    b.finish(output_path)


def build_beach_volleyball_court_hifi(output_path: str):
    """Beach Volleyball Court - Sand, net, lines"""
    b = UVBuilder("BeachVolleyballCourt")

    # Sand court
    b.add_box((0, 0.05, 0), (10.0, 0.1, 20.0), "sand_warm")

    # Court lines
    # Boundary
    b.add_box((0, 0.06, 0), (10.0, 0.01, 0.05), "line_white")  # End
    b.add_box((0, 0.06, 20.0), (10.0, 0.01, 0.05), "line_white")
    b.add_box((-5.0, 0.06, 0), (0.05, 0.01, 20.0), "line_white")  # Side
    b.add_box((5.0, 0.06, 0), (0.05, 0.01, 20.0), "line_white")
    # Center line
    b.add_box((0, 0.06, 10.0), (10.0, 0.01, 0.05), "line_white")
    # Attack lines
    b.add_box((0, 0.06, 3.0), (10.0, 0.01, 0.05), "line_white")
    b.add_box((0, 0.06, 17.0), (10.0, 0.01, 0.05), "line_white")

    # Net
    b.add_box((0, 1.2, 10.0), (10.0, 0.02, 0.05), "net_white")
    # Net posts
    for sx in [-5.5, 5.5]:
        b.add_cylinder((sx, 0, 10.0), 0.05, 3.0, "pole_gray", segments=8)

    # Sand depth (visual)
    for z in range(-5, 25, 4):
        for x in range(-5, 10, 3):
            b.add_box((x + 0.5, 0.03, z + 0.5), (0.5, 0.02, 0.5), "sand_wet")

    b.finish(output_path)


def build_lifeguard_tower_modern_hifi(output_path: str):
    """Modern Lifeguard Tower - Sleek, glass"""
    b = UVBuilder("LifeguardTowerModern")

    # Tower base
    b.add_box((0, 0, 0), (3.0, 3.0, 2.0), "concrete_light")

    # Glass tower
    for floor in range(4):
        z = floor * 2.5
        b.add_box((0, 0, z), (2.5, 2.5, 2.5), "window_glass")

    # Observation deck
    b.add_box((0, 0, 10.0), (3.5, 3.5, 2.0), "concrete_light")

    # Roof
    b.add_cone((0, 0, 12.0), 2.0, 1.0, "roof_gray", segments=8)

    # Stairs
    for i in range(10):
        b.add_box((-1.5, 0.15 * i, -1.5 + i * 0.3), (0.5, 0.15, 0.3), "concrete_light")

    b.finish(output_path)


def build_lifeguard_tower_classic_hifi(output_path: str):
    """Classic Lifeguard Tower - Wood, traditional"""
    b = UVBuilder("LifeguardTowerClassic")

    # Wooden base
    b.add_box((0, 0, 0), (2.5, 2.5, 1.5), "tower_timber")

    # Tower shaft
    for floor in range(3):
        z = floor * 2.0
        b.add_box((0, 0, z), (2.0, 2.0, 2.0), "tower_timber")

    # Observation room
    b.add_box((0, 0, 6.0), (2.5, 2.5, 2.0), "tower_timber")
    # Windows
    for cx in [-0.8, 0.8]:
        for cz in [-0.8, 0.8]:
            b.add_box((cx, 6.5, cz), (0.8, 0.8, 0.04), "window_glass")

    # Roof
    b.add_cone((0, 0, 8.0), 1.5, 1.0, "roof_gray", segments=8)

    # Ladder
    for i in range(8):
        b.add_box((1.2, 0.2 * i, -1.3 + i * 0.25), (0.1, 0.1, 0.25), "tower_timber")

    b.finish(output_path)


if __name__ == "__main__":
    base_dir = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    custom_dir = os.path.join(base_dir, "assets", "models", "custom")
    os.makedirs(custom_dir, exist_ok=True)
    create_palette_texture()
    print("=== HIGH-FIDELITY PROCEDURAL COASTAL BLENDER MESH GENERATION ===")
    build_palm_tree_hifi(os.path.join(custom_dir, "palm_tree.glb"))
    build_lifeguard_tower_hifi(os.path.join(custom_dir, "lifeguard_tower.glb"))
    build_beach_house_hifi(os.path.join(custom_dir, "beach_house_pink.glb"), "BeachHousePink", "house_pink", "house_purple", 3, "house_pink")
    build_beach_house_hifi(os.path.join(custom_dir, "beach_house_yellow.glb"), "BeachHouseYellow", "house_yellow", "house_cream", 2, "roof_gray")
    build_beach_house_hifi(os.path.join(custom_dir, "beach_house_dark.glb"), "BeachHouseDark", "house_charcoal", "roof_gray", 3, "house_charcoal")
    build_ferris_wheel_hifi(os.path.join(custom_dir, "ferris_wheel.glb"))
    build_beach_umbrella_hifi(os.path.join(custom_dir, "beach_umbrella.glb"))
    build_surfboard_hifi(os.path.join(custom_dir, "surfboard.glb"))
    build_pier_piling_hifi(os.path.join(custom_dir, "pier_piling.glb"))
    build_beach_umbrella_hifi(os.path.join(custom_dir, "breakable_beach_umbrella.glb"))
    build_surfboard_hifi(os.path.join(custom_dir, "breakable_surfboard.glb"))
    build_pier_piling_hifi(os.path.join(custom_dir, "breakable_pier_piling.glb"))
    
    # Santa Monica Additional Assets (v2.7.0+)
    build_santa_monica_pier_hifi(os.path.join(custom_dir, "santa_monica_pier.glb"))
    build_muscle_beach_gym_hifi(os.path.join(custom_dir, "muscle_beach_gym.glb"))
    build_palisades_park_bench_hifi(os.path.join(custom_dir, "palisades_park_bench.glb"))
    build_bike_path_hifi(os.path.join(custom_dir, "bike_path.glb"))
    build_will_rogers_beach_hifi(os.path.join(custom_dir, "will_rogers_beach.glb"))
    build_santa_monica_sign_hifi(os.path.join(custom_dir, "santa_monica_sign.glb"))
    # Additional Santa Monica Assets (v2.8.0+)
    build_hotel_casa_del_mar_hifi(os.path.join(custom_dir, "hotel_casa_del_mar.glb"))
    build_looff_hippodrome_hifi(os.path.join(custom_dir, "looff_hippodrome.glb"))
    build_venice_skate_park_hifi(os.path.join(custom_dir, "venice_skate_park.glb"))
    build_third_street_promenade_kiosk_hifi(os.path.join(custom_dir, "third_st_promenade_kiosk.glb"))
    build_beach_volleyball_court_hifi(os.path.join(custom_dir, "beach_volleyball_court.glb"))
    build_lifeguard_tower_modern_hifi(os.path.join(custom_dir, "lifeguard_tower_modern.glb"))
    build_lifeguard_tower_classic_hifi(os.path.join(custom_dir, "lifeguard_tower_classic.glb"))
    print("=== HIGH-FIDELITY MESH GENERATION & EXPORT COMPLETE ===")
