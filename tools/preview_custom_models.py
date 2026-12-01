"""
preview_custom_models.py
Renders a contact sheet of assets/models/custom/*.glb for visual review.

Usage:
    blender -b -P tools/preview_custom_models.py -- <output.png>
"""

import math
import os
import sys

import bpy

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CUSTOM = os.path.join(BASE, "assets", "models", "custom")
LAYOUT = [
    ("beach_house_pink.glb", (-9, 0, 0)), ("beach_house_yellow.glb", (-4.5, 0, 0)),
    ("beach_house_dark.glb", (0, 0, 0)), ("beach_house_purple.glb", (4.5, 0, 0)),
    ("palm_tree.glb", (-7, -6, 0)), ("lifeguard_tower.glb", (-2, -6, 0)),
    ("umbrella_striped_red.glb", (2, -6, 0)), ("umbrella_striped_blue.glb", (4.5, -6, 0)),
    ("surfboard_upright_orange.glb", (6.5, -6, 0)), ("surfboard_upright_blue.glb", (7.5, -6, 0)),
]


def main():
    out = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "/tmp/preview.png"
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for fname, loc in LAYOUT:
        bpy.ops.import_scene.gltf(filepath=os.path.join(CUSTOM, fname))
        for obj in bpy.context.selected_objects:
            if obj.parent is None:
                obj.location = loc
    scene = bpy.context.scene
    world = bpy.data.worlds.new("W")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.7, 0.85, 1)
    scene.world = world
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy = 4.0
    sun.rotation_euler = (math.radians(50), 0, math.radians(30))
    scene.collection.objects.link(sun)
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    cam.location = (-1.0, 21.0, 14.0)
    cam.rotation_euler = (math.radians(63), 0, math.radians(180))
    cam.data.lens = 28
    scene.collection.objects.link(cam)
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "MATCAP"
    scene.display.shading.color_type = "MATERIAL"
    scene.render.resolution_x, scene.render.resolution_y = 1400, 800
    scene.render.filepath = out
    bpy.ops.render.render(write_still=True)
    print("RENDERED", out)


main()
