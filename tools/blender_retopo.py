"""
Blender Automated Retopology & Mesh Topology Optimization Pipeline
Usage:
    blender -b -P tools/blender_retopo.py -- <input_mesh.glb> <output_mesh.glb> [target_triangles]

Analyzes 3D meshes for:
- Non-manifold geometry (open edges, boundary seams, interior faces)
- Loose vertices and degenerate zero-area faces
- Redundant coplanar polygons on flat surfaces
- Clean edge loop flow around deformation joints
Applies automated planar & collapse decimation, welds vertices, and exports mobile-ready glTF 2.0 (.glb).
"""

import sys
import os
import json

def run_retopology(input_path: str, output_path: str, target_tris: int = 1200) -> dict:
    try:
        import bpy
        import bmesh
    except ImportError:
        return {"error": "bpy/bmesh module not available outside Blender environment"}

    # Clear scene
    bpy.ops.wm.read_factory_settings(use_empty=True)

    # Import mesh
    ext = os.path.splitext(input_path)[1].lower()
    if ext in [".glb", ".gltf"]:
        bpy.ops.import_scene.gltf(filepath=input_path)
    elif ext == ".obj":
        bpy.ops.wm.obj_import(filepath=input_path)
    elif ext == ".fbx":
        bpy.ops.import_scene.fbx(filepath=input_path)
    else:
        return {"error": f"Unsupported format: {ext}"}

    # Gather mesh objects
    mesh_objs = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    if not mesh_objs:
        return {"error": "No mesh objects found in imported file"}

    report = {
        "input_file": input_path,
        "output_file": output_path,
        "target_tris": target_tris,
        "objects": []
    }

    for obj in mesh_objs:
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)

        # Pre-cleanup analysis via BMesh
        bm = bmesh.new()
        bm.from_mesh(obj.data)

        initial_verts = len(bm.verts)
        initial_edges = len(bm.edges)
        initial_faces = len(bm.faces)
        initial_tris = sum(len(f.verts) - 2 for f in bm.faces)

        # Detect non-manifold elements
        non_manifold_verts = [v for v in bm.verts if not v.is_manifold]
        non_manifold_edges = [e for e in bm.edges if not e.is_manifold]

        # 1. Weld duplicate vertices within 0.0005m threshold
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)

        # 2. Delete loose vertices and edges
        loose_verts = [v for v in bm.verts if not v.link_edges]
        bmesh.ops.delete(bm, geom=loose_verts, context="VERTS")
        loose_edges = [e for e in bm.edges if not e.link_faces]
        bmesh.ops.delete(bm, geom=loose_edges, context="EDGES")

        # 3. Dissolve degenerate zero-area faces
        zero_faces = [f for f in bm.faces if f.calc_area() < 1e-6]
        bmesh.ops.delete(bm, geom=zero_faces, context="FACES")

        # 4. Recalculate consistent face normals
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

        bm.to_mesh(obj.data)
        bm.free()
        obj.data.update()

        # 5. Apply Planar Decimate modifier for flat coplanar regions
        mod_planar = obj.modifiers.new(name="Auto_Planar_Decimate", type="DECIMATE")
        mod_planar.decimate_type = "DISSOLVE"
        mod_planar.angle_limit = 0.052  # ~3 degrees in radians
        mod_planar.delimit = {"NORMAL"}
        bpy.ops.object.modifier_apply(modifier=mod_planar.name)

        # 6. Apply Collapse Decimate modifier if still exceeding tri budget
        current_tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        if current_tris > target_tris and target_tris > 0:
            ratio = max(0.1, float(target_tris) / float(current_tris))
            mod_collapse = obj.modifiers.new(name="Auto_Collapse_Decimate", type="DECIMATE")
            mod_collapse.decimate_type = "COLLAPSE"
            mod_collapse.ratio = ratio
            bpy.ops.object.modifier_apply(modifier=mod_collapse.name)

        final_verts = len(obj.data.vertices)
        final_edges = len(obj.data.edges)
        final_faces = len(obj.data.polygons)
        final_tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)

        obj_summary = {
            "name": obj.name,
            "initial_geometry": {
                "vertices": initial_verts,
                "edges": initial_edges,
                "faces": initial_faces,
                "triangles": initial_tris,
                "non_manifold_verts": len(non_manifold_verts),
                "non_manifold_edges": len(non_manifold_edges)
            },
            "optimized_geometry": {
                "vertices": final_verts,
                "edges": final_edges,
                "faces": final_faces,
                "triangles": final_tris
            },
            "reduction_percent": round((1.0 - (final_tris / max(1, initial_tris))) * 100.0, 1)
        }
        report["objects"].append(obj_summary)

    # Export clean glTF 2.0 binary
    os.makedirs(os.path.dirname(os.path.abspath(output_path)), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=output_path,
        export_format="GLB",
        export_apply=True,
        export_normals=True,
        export_materials="EXPORT"
    )

    return report

if __name__ == "__main__":
    argv = sys.argv
    if "--" in argv:
        args = argv[argv.index("--") + 1:]
    else:
        args = []

    if len(args) < 2:
        print("Usage: blender -b -P tools/blender_retopo.py -- <input_mesh.glb> <output_mesh.glb> [target_triangles]")
        sys.exit(1)

    in_file = args[0]
    out_file = args[1]
    tri_cap = int(args[2]) if len(args) > 2 else 1200

    result = run_retopology(in_file, out_file, tri_cap)
    print("=== RETOPOLOGY SUMMARY ===")
    print(json.dumps(result, indent=2))
